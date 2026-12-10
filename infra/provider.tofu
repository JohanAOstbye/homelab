terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.63.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.17"
    }
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.125"
    }
    sops = {
      source  = "carlpett/sops"
      version = "~> 1.2"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
}

provider "proxmox" {
  endpoint  = "https://10.0.0.10:8006/"
  api_token = var.proxmox_api_token
  insecure  = true # self-signed Proxmox certificate
}
