# ADR-0003: GitOps with Argo CD (App of Apps)

- **Status:** Accepted
- **Date:** 2026-11-28

## Context
Installing cluster software with `helm install` from a laptop is not reproducible or reviewable,
and nothing corrects drift.

## Decision
- **Argo CD** reconciles the cluster against `gitops/` in this repo. Only Argo CD itself and the
  `root` Application are applied by hand (bootstrap). Everything else is an `Application` under `gitops/apps/`.
- `automated` sync with `prune` and `selfHeal`: manual changes in the cluster are reverted.
- Ordering by sync waves plus retries: LB pool (-1) → cert-manager (0) → issuers (1) → monitoring (2) → apps (3).
- **Cilium** provides LoadBalancer IPs (LB IPAM + L2 announcements, pool `192.168.1.220-229`) and the
  Ingress controller. No MetalLB, no ingress-nginx.
- **TLS** from a private CA managed by cert-manager (`homelab-ca`). Hostnames use `nip.io` (no DNS server needed).

## Consequences
- Git is the source of truth; every change is a commit and can be reverted.
- Tech debt: chart versions use ranges; pin them and add Renovate. Cilium is still installed by Helm CLI;
  adopt it into Argo CD. Monitoring has no persistent storage yet (no CSI driver). Grafana uses the chart's default admin password.
- Browsers will warn about the private CA until `homelab-root-ca` is trusted on the client.
