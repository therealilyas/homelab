# 🏠 Homelab: Production-grade platform on a $0 budget

A single mini PC running infrastructure the way real platform teams do:
**everything as code, GitOps, observability, zero open ports and tested disaster recovery.**

## Hardware
| Component | Spec |
|---|---|
| CPU | AMD Ryzen 5 PRO 3400GE (4C/8T) |
| RAM | 16 GB (~14 GB usable) |
| Hypervisor | Proxmox VE 9 |

## Principles
1. **No ClickOps.** If it's not in Git, it doesn't exist.
2. **Least privilege.** Automation uses scoped API tokens, never root.
3. **The hypervisor only runs the hypervisor.**
4. **Backups aren't real until a restore has been tested.**
5. **Every decision is documented** as an [ADR](docs/adr/).

## Roadmap
- [x] **Phase 0: Audit and foundation.** Host cleanup, least-privilege API token
- [ ] **Phase 1: IaC.** Terraform + cloud-init golden templates, remote state
- [ ] **Phase 2: Kubernetes.** Talos Linux (3 nodes) + Cilium
- [ ] **Phase 3: GitOps.** Argo CD, SOPS, cert-manager, Gateway API
- [ ] **Phase 4: Observability.** Prometheus, Grafana, Loki, Alertmanager
- [ ] **Phase 5: CI/CD.** GitHub Actions, GHCR, Trivy
- [ ] **Phase 6: Security.** Cloudflare Tunnel, Tailscale, Kyverno
- [ ] **Phase 7: SRE.** Backups to R2, DR drills, SLOs, postmortems

## Repository layout
```
terraform/proxmox/   Proxmox resources (templates, VMs)
docs/adr/            Architecture Decision Records
```

## Usage
```bash
cp .envrc.example .envrc   # add the API token secret
direnv allow
cd terraform/proxmox
terraform init && terraform plan
```
