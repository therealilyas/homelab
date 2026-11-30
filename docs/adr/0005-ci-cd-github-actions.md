# ADR-0005: CI on GitHub Actions, CD by Argo CD (pull-based GitOps)

- **Status:** Accepted
- **Date:** 2026-11-30

## Context
The 16 GB host has no room for a self-hosted Git server plus CI runners (~1.5 GB+).

## Decision
- **CI = GitHub Actions** (free hosted runners): `go vet`, `go test -race`, multi-stage distroless build,
  SBOM + provenance attestations, **Trivy** (fails on CRITICAL), **cosign keyless** signing (Sigstore OIDC),
  images in **GHCR**.
- **CD = Argo CD.** CI never gets cluster credentials. It only commits the new image tag to
  `gitops/manifests/demo-shop/kustomization.yaml`; Argo CD pulls and deploys. Rollback = `git revert`.
- Workloads are hardened by default: non-root, read-only root FS, all capabilities dropped,
  seccomp RuntimeDefault, resource limits, probes, PodDisruptionBudget, topology spread.
- SLOs live next to the app as a `PrometheusRule` (availability 99.5%, p95 < 300 ms, burn-rate alerts).

## Consequences
- No inbound access to the lab is needed for deployments (pull model).
- A single environment for now; staging + PR-based promotion after the RAM upgrade.
- Follow-up: verify cosign signatures at admission (Kyverno `verifyImages`).
