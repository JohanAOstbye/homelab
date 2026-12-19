# Home Assistant OS as a VM on the Proxmox host. HAOS updates itself after creation,
# so haos_version is only the install image.
locals {
  proxmox_node = "pve-hp-01"
  haos_version = "18.4" # 18.5 has no OVA assets
  haos_image   = "${path.root}/.cache/haos_ova-${local.haos_version}.qcow2"
}

# Proxmox cannot decompress .xz, so fetch and unpack locally before upload.
resource "terraform_data" "haos_image" {
  input = local.haos_version

  provisioner "local-exec" {
    command = "mkdir -p .cache && curl -fsSL https://github.com/home-assistant/operating-system/releases/download/${local.haos_version}/haos_ova-${local.haos_version}.qcow2.xz | xz -d > ${local.haos_image}"
  }
}

resource "proxmox_virtual_environment_file" "haos_image" {
  content_type = "import"
  datastore_id = "local"
  node_name    = local.proxmox_node

  source_file {
    path = local.haos_image
  }

  depends_on = [terraform_data.haos_image]

  # Only the first install reads the image; a missing local .cache file must never replace it.
  lifecycle {
    ignore_changes = [source_file]
  }
}

resource "proxmox_virtual_environment_vm" "homeassistant" {
  name      = "homeassistant"
  node_name = local.proxmox_node
  tags      = ["homeassistant"]
  on_boot   = true
  machine   = "q35"
  bios      = "ovmf"

  operating_system {
    type = "l26"
  }

  agent {
    enabled = true # HAOS ships the QEMU guest agent
  }

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 4096
  }

  efi_disk {
    datastore_id      = "local-lvm"
    type              = "4m"
    pre_enrolled_keys = false
  }

  disk {
    datastore_id = "local-lvm"
    interface    = "virtio0"
    import_from  = proxmox_virtual_environment_file.haos_image.id
    size         = 64
    iothread     = true
    discard      = "on"
  }

  network_device {
    bridge      = "vmbr0"
    model       = "virtio"
    mac_address = "BC:24:11:48:41:01" # fixed, so the router DHCP reservation stays valid
  }

  # import_from only seeds the disk at creation; a change must never re-import and wipe HA.
  lifecycle {
    ignore_changes = [disk[0].import_from]
  }
}
