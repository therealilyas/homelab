# ADR-0007: Family services run as "production" next to the lab

**Status:** accepted · 2026-11-30

## Context
The homelab should also serve the family 24/7: passwords, audiobooks, notes. The same
cluster is used to learn and break things, and the host has 16 GB RAM and no UPS yet.

## Decision
- Family apps live in their own namespace `family`, deployed by Argo CD like everything
  else, with pinned image versions (no `latest`), resource limits and probes.
- First wave (fits in 16 GB): **Vaultwarden** (passwords), **Audiobookshelf**
  (audiobooks, podcasts), **Memos** (notes). Immich and Jellyfin wait for 32 GB RAM.
- Secrets (Vaultwarden admin token) come from OpenBao through External Secrets.
- Vaultwarden sign-ups are closed; the admin invites family members.
- Data lives on local-path volumes on the NVMe for now; a dedicated disk comes later.
- The home internet stays on the ISP router. OPNsense will only guard the isolated lab
  network (cyber range), so a homelab outage never takes the family offline.

## Consequences
- Until Velero backups exist, volumes are lost if a worker is rebuilt. Do not make
  Vaultwarden the only copy of important passwords yet (export regularly).
- Family members on phones need trusted HTTPS. Next step: Tailscale Kubernetes operator
  (real `*.ts.net` certificates) instead of installing the homelab CA on every device.
