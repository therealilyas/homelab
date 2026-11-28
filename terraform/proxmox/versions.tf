terraform {
  required_version = ">= 1.9.0"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.107.0, < 1.0.0"
    }
  }

  # Phase 0: local state (gitignored).
  # Phase 1: migrate to a remote S3-compatible backend (Cloudflare R2, free tier)
  # with state locking. See docs/adr/0002 (coming).
}
