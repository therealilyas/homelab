# Postmortem: pods failing on rollout (service links, non-numeric users)

**Date:** 2026-11-30 · **Severity:** SEV4 · **Duration:** minutes, caught at deploy time

## 1. Demo shop: `CreateContainerConfigError`
`runAsNonRoot: true` with a distroless image whose `USER` is the name `nonroot`.
The kubelet cannot prove a non-numeric user is not root, so it refuses to start the pod.
**Fix:** pin `runAsUser/runAsGroup: 65532` (commit `f04c4f9`).

## 2. Memos: listening on port 0
The Service is named `memos`, so Kubernetes injected `MEMOS_PORT=tcp://10.x.x.x:80` into the
pod (Docker-link style service environment variables). Memos reads `MEMOS_PORT` as its
listen port and parsed it to 0. Probes failed with `connection refused`.
**Fix:** `enableServiceLinks: false` on all family apps and an explicit `MEMOS_PORT=5230`
(commit `06720cc`).

## Lessons
- Read the pod events and the app's own startup log before touching manifests.
- `enableServiceLinks: false` is a safe default for apps configured via env vars.
- Admission policy (ADR-0008) now also requires pinned images and memory limits, so this
  class of "works on my laptop" config is caught before rollout.
