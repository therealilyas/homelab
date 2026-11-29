# ADR-0004: v2 rebuild from zero

- **Status:** Accepted
- **Date:** 2026-11-29

## Context
v1 grew organically on a 16 GB host: 3 control-plane nodes plus monitoring ran out of memory,
Terraform ran from a laptop, and the cluster could not be rebuilt by anyone but its author.

## Decision
- Proxmox was reset (all VMs, SDN, images removed). Only the scoped `terraform@pve` user and role remain.
- **devbox** (VM 100, `192.168.1.190`) is the control node: Terraform, kubectl, talosctl, helm, argocd,
  code-server. It is the only hand-made VM (bootstrap); everything else is code.
  Its API token (`terraform@pve!devbox`) lives only on the devbox (`~/.config/homelab/proxmox.env`, mode 600).
- **Topology for 16 GB:** 1 control plane (2.5 GB) + 2 workers (3.5 GB). The API keeps a VIP so the
  endpoint does not change when scaling to 3 control planes after a RAM upgrade (one variable change).
- **Storage:** local-path-provisioner on workers (Talos kubelet bind mount). Replaced by a replicated CSI later.
- **Hostnames:** `*.192.168.1.220.nip.io` until AdGuard DNS provides `*.home.lab`.
- Cilium and Argo CD are installed once by `make bootstrap`; from then on Git is the source of truth.

## Consequences
- `make rebuild` recreates the cluster from nothing.
- Single control plane = no control-plane HA until the RAM upgrade (accepted, documented).
- Backups to the USB disk are pending a filesystem check of that disk.
