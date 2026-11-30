# 🏠 Homelab v2: a production-style platform on one mini PC

![validate](https://github.com/therealilyas/homelab/actions/workflows/validate.yaml/badge.svg) ![demo-shop](https://github.com/therealilyas/homelab/actions/workflows/demo-shop.yaml/badge.svg)

Everything is code. The whole Kubernetes platform is rebuilt from zero with `make rebuild`.

| Layer | Stack |
|---|---|
| Hypervisor | Proxmox VE 9 (Ryzen 5 PRO 3400GE, 16 GB) |
| Control node | devbox VM: Terraform, kubectl, talosctl, helm, argocd, code-server |
| Kubernetes | Talos Linux v1.14, 1 control plane + 2 workers, API behind a VIP |
| Network | Cilium (eBPF, kube-proxy replacement, L2 LoadBalancer, Ingress) |
| GitOps | Argo CD, App of Apps |
| TLS | cert-manager + private CA |
| Observability | kube-prometheus-stack (Prometheus, Grafana, Alertmanager), Uptime Kuma |
| Secrets | OpenBao (Vault API) + External Secrets Operator |
| Family apps | Vaultwarden, Audiobookshelf, Memos |
| Policy | Built-in ValidatingAdmissionPolicy (pinned images, memory limits) |
| Alerting | Alertmanager → Telegram; platform alerts for memory, Argo CD, certs, ESO, family apps |
| Backup/DR | etcd snapshots (daily), Proxmox vzdump (daily), runbook with RTO/RPO |
| Supply chain | Renovate, infra CI (kubeconform, tflint, shellcheck, gitleaks), everything pinned |
| Storage | local-path-provisioner |
| Dashboard | Homepage |
| CI/CD | GitHub Actions (test, Trivy, cosign, SBOM) → GHCR → Argo CD |
| Demo app | Go microservices with SLOs and burn-rate alerts |

## Architecture

![Architecture](docs/images/architecture.svg)
```mermaid
flowchart LR
  dev[Laptop / phone] -- Tailscale --> devbox
  gh[(GitHub repo)] -- Actions: test, Trivy, cosign, SBOM --> ghcr[(GHCR)]
  gh -- validate: kubeconform, tflint, gitleaks --> gh
  renovate[Renovate] -- PRs --> gh
  subgraph proxmox[Proxmox VE host]
    devbox[devbox VM<br/>Terraform, kubectl, backups]
    subgraph k8s[Talos Kubernetes: 1 CP + 2 workers]
      argo[Argo CD] --> apps[Platform + apps]
      apps --- obs[Prometheus, Grafana, Alertmanager]
      apps --- sec[OpenBao + ESO]
      apps --- fam[Family: Vaultwarden, Audiobookshelf, Memos]
    end
  end
  devbox -- terraform / talosctl --> k8s
  argo -- pulls --> gh
  k8s -- pulls signed images --> ghcr
  obs -- alerts --> tg[Telegram]
```

## Quick start (from the devbox)
```bash
make rebuild   # terraform plan+apply → kubeconfig → Cilium → Argo CD → GitOps takes over
make status
make vault-init   # first time only; after reboots: make vault-unseal
make backup       # etcd snapshot now; make backup-timer installs the daily timer
```

## Endpoints
| Service | URL |
|---|---|
| Homepage | https://home.192.168.1.220.nip.io |
| Argo CD | https://argocd.192.168.1.220.nip.io |
| Grafana | https://grafana.192.168.1.220.nip.io |
| Uptime Kuma | https://status.192.168.1.220.nip.io |
| Demo shop | https://shop.192.168.1.220.nip.io |
| OpenBao | https://vault.192.168.1.220.nip.io |
| Passwords (Vaultwarden) | https://pw.192.168.1.220.nip.io |
| Audiobooks | https://books.192.168.1.220.nip.io |
| Notes (Memos) | https://notes.192.168.1.220.nip.io |

## Roadmap
- [x] Infra CI, Renovate, all charts and images pinned, admission policies
- [x] Backups: daily etcd snapshot + vzdump, DR runbook (RPO 24 h, RTO ~1 h)
- [x] Alertmanager → Telegram, platform alert rules, Grafana dashboard as code, postmortems
- [ ] Off-site backup copy (2 TB disk, Azure Blob)
- [x] v2 reset, devbox control node, Talos + Cilium + Argo CD
- [x] cert-manager, monitoring, Homepage, Uptime Kuma, local-path storage
- [ ] AdGuard DNS (`*.home.lab`), Authelia SSO, Tailscale remote access
- [x] Demo shop: GitHub Actions CI (Trivy, cosign, SBOM) → GitOps CD, SLOs + runbook
- [ ] Staging → prod promotion (after RAM upgrade)
- [x] OpenBao + External Secrets (Grafana admin from the vault)
- [ ] Kyverno (`verifyImages` for cosign signatures)
- [x] Family services: Vaultwarden, Audiobookshelf, Memos (secrets from OpenBao)
- [ ] Tailscale operator for family devices (real HTTPS), Paperless-ngx
- [ ] OPNsense guarding an isolated lab network (vmbr1) + cyber range (Kali, Wazuh, targets)
- [ ] Immich, Jellyfin (after RAM upgrade), UPS
- [ ] Azure hybrid (remote state, Key Vault, off-site backup), Velero to USB
- [ ] 3 control planes after RAM upgrade to 32 GB

## Screenshots

| Proxmox host (Terraform-managed VMs) | Cluster state (all Argo CD apps Synced/Healthy) |
|---|---|
| **Argo CD: 15 apps Synced/Healthy (App of Apps)** | **Argo CD: family apps resource tree** |
| ![Argo CD apps](docs/images/argocd-apps.jpg) | ![Argo CD tree](docs/images/argocd-family-tree.jpg) |
| ![Proxmox](docs/images/proxmox.jpg) | ![Cluster status](docs/images/cluster-status.jpg) |
| **Supply chain: test → Trivy/SBOM → cosign → deploy** | **Infra CI: kubeconform, tflint, shellcheck, gitleaks** |
| ![demo-shop CI](docs/images/ci-demo-shop.jpg) | ![validate CI](docs/images/ci-validate.jpg) |
| **Renovate Dependency Dashboard** | **Homepage portal** |
| ![Renovate](docs/images/renovate-dashboard.jpg) | ![Homepage](docs/images/homepage.jpg) |
| **Prometheus: node memory (16 GB host, 3 nodes)** | **Prometheus: SLO + platform alert rules** |
| ![Node memory](docs/images/prometheus-node-memory.jpg) | ![Alert rules](docs/images/prometheus-alert-rules.jpg) |

## Incidents
Real failures from building this lab, written up blameless-style in [docs/postmortems](docs/postmortems/): a kube-apiserver OOM, a vault lockout, and two pod configuration traps.

Decisions are recorded in [docs/adr](docs/adr/).
