module "halvnais" {
  source = "git::git@github.com:JohanAOstbye/halvnais.git//opentofu?ref=main"

  name = "homelab"

  dns = {
    zone     = "ostbye.dev"
    provider = "cloudflare"
    cloudflare = {
      account_id = "f80f78aaaa6aa38108bb65b2269c5f53"
    }
  }

  secret_management = {
    provider = "openbao"
  }

  auth = {
    provider = "keycloak"
  }

  # IP plan (DHCP pool is .64-.137): .10-.12 Proxmox hosts (.10 pve-hp-01, .11 pve-bl-01), .20 VIP, .21-.29 Talos VMs,
  # .31-.39 bare-metal Talos, .40 Home Assistant
  nodes = {
    provider           = "proxmox"
    kubernetes_version = "1.37.4"
    talos_version      = "v1.14.7"
    cni                = "cilium"
    # Platform on control-plane nodes, apps only on workers (halvnais.io/pool labels + worker taint).
    split_workloads = true
    # containerd pulls through the zot cache (config.registryCache), falls back to the upstream.
    registry_mirrors = { for r in ["docker.io", "ghcr.io", "quay.io", "registry.k8s.io", "code.forgejo.org"] :
      r => "http://10.0.0.53:5000/v2/${r}"
    }
    proxmox = {
      endpoint = "https://10.0.0.10:8006/"
    }
    network = {
      cidr    = "10.0.0.0/24"
      gateway = "10.0.0.138"
      vip     = "10.0.0.20"
    }
    pools = {
      hp-cp = {
        role           = "hybrid"
        location       = "pve-hp-01"
        prefer_workers = true
        cpu            = 4
        memory         = 8192
        disk_size      = 150
        machines       = { cp-0 = { ip = "10.0.0.21" } }
      }
      bl-cp = {
        role      = "hybrid"
        location  = "pve-bl-01"
        cpu       = 6
        memory    = 8192
        disk_size = 200
        machines  = { cp-1 = { ip = "10.0.0.23" } }
      }
      hp-worker = {
        role      = "worker"
        location  = "pve-hp-01"
        cpu       = 4
        memory    = 30720
        disk_size = 150
        machines = {
          wk-0 = { ip = "10.0.0.22" }
          # Longhorn scheduling is off on wk-2 until both worker disks move to the NVMe storage:
          # local-lvm (349 GiB) cannot hold three 150 GiB disks plus Home Assistant.
          wk-2 = { ip = "10.0.0.25" }
        }
      }
      bl-worker = {
        role      = "worker"
        location  = "pve-bl-01"
        cpu       = 8
        memory    = 9216
        disk_size = 200
        machines  = { wk-1 = { ip = "10.0.0.24" } }
      }
      # Boot from the Talos v1.14.7 metal ISO, then add the machine with its disk and MAC:
      #   beelink = { ip = "10.0.0.31", install_disk = "/dev/nvme0n1", mac = "..." }
      #   dell    = { ip = "10.0.0.32", install_disk = "...",          mac = "..." }
      metal-cp = {
        role     = "hybrid"
        platform = "metal"
        machines = {
          cp-2 = { ip = "10.0.0.32", install_disk = "/dev/sda", mac = "14:b3:1f:1a:58:e2" } # Dell OptiPlex 3050
        }
      }
      #   xps = { ip = "10.0.0.33", install_disk = "/dev/nvme0n1", mac = "<USB-C adapter MAC>" }
      metal-worker = {
        role     = "worker"
        platform = "metal"
        machines = {}
      }
    }
  }

  network_cidr = "10.64.0.0/15"

  hcloud_token                  = var.hcloud_token
  twingate_api_token            = var.twingate_api_token
  cloudflare_api_token          = var.cloudflare_api_token
  proxmox_api_token             = var.proxmox_api_token
  tailscale_oauth_client_id     = var.tailscale_oauth_client_id
  tailscale_oauth_client_secret = var.tailscale_oauth_client_secret

  vpn_access = {
    provider = "tailscale"
    tailscale = {
      tags   = ["tag:halvnais"]
      routes = "10.0.0.0/8"
    }
  }
}

# Human-entered secrets (infra/secrets.sops.yaml). They land in the openbao-seed Secret; the OpenBao pod
# loads them on every start, so they win over values written by hand in OpenBao.
data "sops_file" "secrets" {
  source_file = "${path.module}/secrets.sops.yaml"
}

module "halvnais-cluster" {
  source = "git::git@github.com:JohanAOstbye/halvnais.git//opentofu/cluster?ref=main"

  cluster_config = merge(module.halvnais.cluster_config, {
    platform_secrets = merge(module.halvnais.cluster_config.platform_secrets, data.sops_file.secrets.data)
  })
}
