# ADR-0009: Backups and disaster recovery on a single host

**Status:** accepted · 2026-11-30

## Context
One mini PC, one NVMe, frequent power cuts, no UPS yet. Family data (passwords,
audiobooks, notes) now lives in the cluster. Everything else is rebuilt from Git.

## Decision
What is code is not backed up, it is **rebuilt**: `make rebuild` (Terraform → Talos →
Cilium → Argo CD → GitOps). Only state is backed up:

| State | How | Where | Retention |
|---|---|---|---|
| etcd (cluster objects) | `talosctl etcd snapshot`, systemd timer 02:30 on devbox | devbox `~/backups/etcd` | 14 days |
| PVC data (OpenBao Raft, Vaultwarden, Audiobookshelf, Memos, Uptime Kuma) | Proxmox `vzdump` of all VMs, snapshot mode, zstd, 03:00 | Proxmox `local` storage | 3 daily, 2 weekly |
| devbox (Terraform state, kubeconfig, OpenBao keys) | same vzdump job | Proxmox `local` | same |

Targets: **RPO 24 h, RTO ~1 h** (rebuild ~20 min + restore).

## Known gaps (accepted for now)
- Backups are on the same NVMe: protects against mistakes, not against disk loss.
  Next: copy to the 2 TB disk (after chkdsk) and off-site to Azure Blob (hybrid phase).
- OpenBao Raft snapshots need an admin token; covered by vzdump until admin recovery.
- Crash-consistent VM snapshots; app-level dumps (Vaultwarden SQLite) later with Velero.

## Consequences
- Restores are rehearsed in docs/runbooks/disaster-recovery.md and should be tested
  monthly (restore one VM to a new ID, read one etcd snapshot).
