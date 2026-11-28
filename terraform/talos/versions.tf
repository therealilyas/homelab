terraform {
  required_version = ">= 1.9.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.124.0, < 1.0.0"
    }
    talos = {
      source  = "siderolabs/talos"
      version = ">= 0.12.0, < 1.0.0"
    }
  }
}

# Same env-based auth as terraform/proxmox (direnv .envrc at repo root).
provider "proxmox" {
  insecure = true
}

provider "talos" {}
