# ADR-0008: Built-in ValidatingAdmissionPolicy now, Kyverno after the RAM upgrade

**Status:** accepted · 2026-11-30

## Context
We want guardrails at admission time: pinned images, memory limits, and later cosign
signature verification. Kyverno 1.20 brings four controllers and many large CRDs. After
ESO's CRDs pushed kube-apiserver to 1.5 GiB and took the API down (control plane had
161 MiB free), the host has ~1.9 GB headroom left.

## Decision
- Use Kubernetes' built-in **ValidatingAdmissionPolicy** (CEL): zero extra pods/CRDs.
- `workload-baseline`: images must be pinned (tag or digest, no `:latest`) and every
  container must set `resources.limits.memory`.
- **Deny** in `demo-shop` and `family`; **Warn + Audit** elsewhere (platform charts
  still use some floating tags, e.g. Homepage).
- Kyverno `verifyImages` (cosign keyless, GitHub OIDC identity of the demo-shop
  workflow) after the upgrade to 32 GB.

## Consequences
- No signature verification yet; CI still signs every image, so enabling it later is
  a policy change only.
- CEL policies are versioned in Git and synced by Argo CD like everything else.
