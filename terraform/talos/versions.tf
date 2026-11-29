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

# Auth via env (PROXMOX_VE_ENDPOINT / PROXMOX_VE_API_TOKEN), loaded by the Makefile
# from ~/.config/homelab/proxmox.env on the devbox. No secrets in Git.
provider "proxmox" {
  insecure = true # TODO: trusted cert on Proxmox (ACME)
}

provider "talos" {}
