# Security

This repository is public on purpose: it is a portfolio of how I run a platform.
It contains **no secrets** and nothing that grants access to the lab.

## What is (and isn't) in Git

| In Git | Never in Git |
|---|---|
| Terraform, Talos machine config templates, Helm values, manifests | `*.tfstate`, `*.tfvars`, `kubeconfig`, `talosconfig`, `.env`/`.envrc` (see `.gitignore`) |
| `ExternalSecret` objects that *reference* a path in OpenBao | The secret values themselves (they live only in OpenBao) |
| Templates with placeholders, e.g. `ops/alertmanager/*.tmpl` | Rendered configs with tokens (created by scripts, applied straight to the cluster) |

All hostnames are RFC 1918 addresses (`192.168.1.0/24` via `nip.io`); nothing is exposed
to the internet. Remote access is Tailscale only.

## Guardrails

- **gitleaks** runs in CI on every push and as a pre-commit hook. The full history is scanned clean.
- **Renovate** pins every chart, image and GitHub Action (Actions by commit digest).
- **Admission policy** rejects floating image tags and containers without memory limits.
- **Workloads** run as non-root, read-only root filesystem, all capabilities dropped, seccomp `RuntimeDefault`.
- **CI images** are scanned with Trivy, shipped with an SBOM and signed with cosign (keyless, Sigstore OIDC).
- **Least privilege**: the External Secrets Operator has a read-only OpenBao policy; humans use their own userpass login, the root token is revoked after setup.

## Reporting

Found something that looks sensitive? Please open a private
[security advisory](https://github.com/therealilyas/homelab/security/advisories/new)
or message me on [LinkedIn](https://www.linkedin.com/in/ilyas-sultanov) rather than a public issue.
