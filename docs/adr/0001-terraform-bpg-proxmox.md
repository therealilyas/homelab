# ADR-0001: Manage Proxmox with Terraform (bpg/proxmox provider)

- **Status:** Accepted
- **Date:** 2026-11-28

## Context
The homelab runs on a single Proxmox VE 9 node (Ryzen 5 PRO 3400GE, 8 threads, ~14 GB RAM).
Previously, VMs and containers were created by hand in the web UI ("ClickOps").
An audit on Day 1 found orphaned backups, unused ISOs and services running directly on the
hypervisor. Nothing was reproducible and nothing was documented.

## Decision
- All Proxmox resources are defined in Terraform under `terraform/proxmox/`.
- Use the **bpg/proxmox** provider: actively maintained, supports PVE 9, cloud-init,
  file downloads and templates. (Telmate/proxmox was considered; it is less actively maintained.)
- Terraform authenticates with a dedicated **`terraform@pve`** user and **API token** bound to a
  least-privilege custom role (`TerraformProv`). `root@pam` is never used by automation.
- Secrets live only in environment variables (direnv `.envrc`, gitignored) and a password manager.
- Pre-commit runs `terraform fmt`, `validate`, `tflint` and `gitleaks` before every commit.

## Consequences
- The whole platform can be rebuilt from Git with `terraform apply`.
- Changes are reviewable as diffs and pull requests.
- Local state is a temporary risk (single copy, no locking). Follow-up: remote backend with locking (ADR-0002).
- `insecure = true` is accepted temporarily because of the self-signed certificate. Follow-up: ACME certificate.
