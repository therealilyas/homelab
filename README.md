<div align="center">

# Homelab: a production-style platform on one mini PC

**Kubernetes on a single 16 GB machine, run the way I'd run it at work:**
provisioned with Terraform, changed only through Git, secrets in a vault, policies at admission,
SLOs that page my phone, and real users, because my family depends on it.

[![validate](https://github.com/therealilyas/homelab/actions/workflows/validate.yaml/badge.svg)](https://github.com/therealilyas/homelab/actions/workflows/validate.yaml)
[![demo-shop](https://github.com/therealilyas/homelab/actions/workflows/demo-shop.yaml/badge.svg)](https://github.com/therealilyas/homelab/actions/workflows/demo-shop.yaml)
![Talos](https://img.shields.io/badge/Talos-v1.14-FF7300)
![Kubernetes](https://img.shields.io/badge/Kubernetes-v1.37-326CE5?logo=kubernetes&logoColor=white)
![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD-EF7B4D?logo=argo&logoColor=white)
![Cilium](https://img.shields.io/badge/CNI-Cilium%20eBPF-F8C517)
![Secrets](https://img.shields.io/badge/secrets%20in%20git-0-2ea44f)

[Case study](https://ilyos.blog/projects/homelab) · [Decisions (ADRs)](docs/adr/) · [Postmortems](docs/postmortems/) · [Runbooks](docs/runbooks/) · [Security](SECURITY.md)

![Grafana: homelab overview](docs/images/grafana-overview.jpg)

</div>

## Why this exists

Most homelabs are a pile of containers that work until they don't. This one is built to practise the
parts of platform engineering that tutorials skip: **reproducibility, change control, secrets, policy,
SLOs, on-call, backups and writing it all down.**

The constraint is the point. One Ryzen mini PC with **16 GB of RAM** runs everything, so every component
has to earn its memory. That is the same trade-off a platform team makes with a cloud bill.

## At a glance

| | |
|---|---|
| **15** Argo CD apps | everything in the cluster is declared in this repo; nothing is applied by hand |
| **1 command** to rebuild | `make rebuild`: empty Proxmox → VMs → Talos → Cilium → Argo CD → GitOps takes over |
| **0** secrets in Git | values live in OpenBao; Kubernetes reads them through External Secrets (read-only policy) |
| **9** alert rules → Telegram | 2 SLO burn-rate alerts + 7 platform alerts (memory, Argo CD, certs, secret sync, family apps) |
| **RPO 24 h / RTO ~1 h** | daily etcd snapshots + Proxmox VM backups, with a written [DR runbook](docs/runbooks/disaster-recovery.md) |
| **10 / 5 / 3** | architecture decision records / runbooks / blameless postmortems |

## Architecture

![Architecture](docs/images/architecture.svg)

| Layer | What runs | Why this and not something else |
|---|---|---|
| Hypervisor | Proxmox VE 9 on a Ryzen 5 PRO 3400GE, 16 GB | free, API-driven, first-class Terraform provider |
| Provisioning | Terraform (`bpg/proxmox`, `siderolabs/talos`) | VMs, machine configs and bootstrap are code; resizing a node is a diff ([ADR-0001](docs/adr/0001-terraform-bpg-proxmox.md)) |
| OS + Kubernetes | Talos Linux v1.14: 1 control plane + 2 workers, VIP | immutable, no SSH, API-only; less RAM and less drift than Ubuntu + kubeadm ([ADR-0002](docs/adr/0002-talos-kubernetes.md)) |
| Network | Cilium (eBPF): kube-proxy replacement, L2 LoadBalancer, Ingress | one component instead of kube-proxy + MetalLB + ingress-nginx |
| Delivery | Argo CD App of Apps with sync waves | Git is the only way in: drift self-heals, rollback is `git revert` ([ADR-0003](docs/adr/0003-gitops-argocd.md)) |
| Secrets | OpenBao (Vault API, Raft, Shamir 3/2) + External Secrets Operator | secrets never enter Git, not even encrypted, so the repo can be public ([ADR-0006](docs/adr/0006-secrets-openbao-eso.md)) |
| Policy | built-in ValidatingAdmissionPolicy (CEL) | blocks `:latest` and missing memory limits with zero extra pods ([ADR-0008](docs/adr/0008-admission-policy.md)) |
| Observability | kube-prometheus-stack, Grafana dashboards as code, Uptime Kuma | SLOs with multi-window burn-rate alerts, Alertmanager → Telegram ([ADR-0010](docs/adr/0010-alerting-telegram.md)) |
| Supply chain | GitHub Actions: tests, Trivy, SBOM, cosign keyless → GHCR; Renovate | every image is scanned and signed; every chart, image and Action is pinned ([ADR-0005](docs/adr/0005-ci-cd-github-actions.md)) |
| Backup / DR | etcd snapshots (systemd timer), Proxmox vzdump | the restore path is written down; full rebuild from zero is exercised regularly ([ADR-0009](docs/adr/0009-backup-and-dr.md)) |
| Access | Tailscale subnet router | remote access without opening a single port to the internet |
| Users | Vaultwarden, Audiobookshelf, Memos for my family | real users turn "it works" into uptime, upgrades and backups ([ADR-0007](docs/adr/0007-family-services.md)) |

## How a change ships

```mermaid
flowchart LR
  subgraph platform[Platform change]
    pr[Pull request] --> v[CI: kustomize + kubeconform<br/>tflint · shellcheck · gitleaks]
    v --> m[merge to main] --> a[Argo CD sync<br/>waves, self-heal]
  end
  subgraph app[App change: demo-shop]
    push[push] --> t[go test] --> b[build + Trivy + SBOM] --> s[cosign sign<br/>keyless OIDC] --> g[(GHCR)]
    s --> tag[CI commits new image tag] --> a2[Argo CD deploys]
  end
  a --> k8s[(Talos cluster)]
  a2 --> k8s
  k8s --> p[Prometheus SLOs] --> tg[Telegram]
```

No `kubectl apply` from a laptop, no long-lived cluster credentials in CI: the cluster pulls from Git.

## Screenshots

<table>
<tr>
<td width="50%"><b>Argo CD: 15 apps, all Synced and Healthy</b><br><img src="docs/images/argocd-apps.jpg" alt="Argo CD applications"></td>
<td width="50%"><b>Family apps as Argo CD sees them</b><br><img src="docs/images/argocd-family-tree.jpg" alt="Argo CD resource tree"></td>
</tr>
<tr>
<td><b>Cluster resources per namespace vs requests and limits</b><br><img src="docs/images/grafana-k8s-compute.jpg" alt="Grafana compute resources"></td>
<td><b>Nodes, apps and secrets in one view</b><br><img src="docs/images/cluster-status.jpg" alt="kubectl status"></td>
</tr>
<tr>
<td><b>Supply chain: test → scan + SBOM → sign → deploy</b><br><img src="docs/images/ci-demo-shop.jpg" alt="demo-shop pipeline"></td>
<td><b>Infra CI on every push (no leaks detected)</b><br><img src="docs/images/ci-validate.jpg" alt="validate pipeline"></td>
</tr>
<tr>
<td><b>Node memory: the graph that decides what I install next</b><br><img src="docs/images/prometheus-node-memory.jpg" alt="Prometheus node memory"></td>
<td><b>SLO burn-rate and platform alert rules</b><br><img src="docs/images/prometheus-alert-rules.jpg" alt="Prometheus alert rules"></td>
</tr>
<tr>
<td><b>Proxmox: four Terraform-managed VMs</b><br><img src="docs/images/proxmox.jpg" alt="Proxmox"></td>
<td><b>Renovate keeps everything pinned and current</b><br><img src="docs/images/renovate-dashboard.jpg" alt="Renovate dashboard"></td>
</tr>
</table>

## Incidents, written up

Things broke while building this. Each one has a blameless postmortem with a timeline, root cause and
the commit that closed it.

| Incident | What changed afterwards |
|---|---|
| [kube-apiserver OOM after installing an operator](docs/postmortems/2026-11-30-api-oom.md): ESO's CRDs pushed the API server to 1.5 GiB on a 2.5 GB control plane | RAM rebalanced in Terraform, node memory-pressure alert, built-in admission policy instead of a heavier engine |
| [Locked out of my own vault](docs/postmortems/2026-11-30-openbao-lockout.md): root token revoked before a human admin existed | Rebuilt in minutes because everything else is in Git; the script now refuses to revoke root without an admin |
| [Pods failing on rollout](docs/postmortems/2026-11-30-pod-config.md): non-numeric `USER` in a distroless image; Kubernetes service links set `MEMOS_PORT=tcp://…` | numeric `runAsUser`; `enableServiceLinks: false` is now the default |

## Security

The repository is public on purpose and contains no secrets: [SECURITY.md](SECURITY.md) explains what is
and isn't in Git and the guardrails that keep it that way (gitleaks in CI and pre-commit, pinned
dependencies, admission policy, non-root workloads, signed images, least-privilege vault policies).
All endpoints are on a private LAN; nothing is exposed to the internet.

## Repository map

```text
terraform/talos/        Proxmox VMs + Talos machine configs + bootstrap
gitops/bootstrap/       Cilium and Argo CD values, the root App of Apps
gitops/apps/            one Argo CD Application per component (sync waves)
gitops/manifests/       Kustomize bases: demo-shop, family apps, policies, alerts, secret stores
apps/demo-shop/         Go microservices used to exercise CI/CD and SLOs
scripts/                openbao.sh (init/unseal/users), etcd-backup.sh, alertmanager-telegram.sh
ops/                    systemd units for backups, Alertmanager config template
docs/adr/               10 architecture decision records
docs/runbooks/          DR, OpenBao, family apps, demo-shop, platform alerts
docs/postmortems/       blameless incident write-ups
```

## Run it

From the devbox VM (Terraform, kubectl, talosctl, helm and argocd installed):

```bash
make rebuild       # terraform apply → kubeconfig → Cilium → Argo CD → GitOps takes over
make status        # nodes, Argo CD apps, external secrets
make vault-init    # first time only; after a reboot: make vault-unseal
make backup        # etcd snapshot now; make backup-timer installs the daily timer
```

## Roadmap

- [x] Talos + Cilium + Argo CD, rebuilt from zero with one command
- [x] CI/CD with Trivy, SBOM and cosign; Renovate; everything pinned
- [x] OpenBao + External Secrets; admission policy; non-root workloads
- [x] SLOs with burn-rate alerts, platform alerts, Telegram, Grafana as code
- [x] Backups, DR runbook, postmortems; family apps in production
- [ ] RAM upgrade to 32 GB → 3 control planes (HA etcd), Kyverno `verifyImages` for cosign signatures
- [ ] Off-site backups (Azure Blob) and Velero
- [ ] OPNsense-isolated cyber range (Kali, Wazuh, targets) for purple-team practice
- [ ] Authelia SSO, Tailscale operator for family devices, staging → prod promotion

---

Built and operated by **Ilyas Sultanov**, Observability & Monitoring Engineer.
[LinkedIn](https://www.linkedin.com/in/ilyas-sultanov) · [ilyos.blog](https://ilyos.blog) · [GitHub](https://github.com/therealilyas)
