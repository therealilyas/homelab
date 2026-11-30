# Postmortems

Blameless write-ups of real incidents in this lab. Format: impact, timeline, root cause,
what went well, what went wrong, action items (with the commit that closed them).

| Date | Incident | Severity |
|---|---|---|
| 2026-11-30 | [kube-apiserver OOM after installing External Secrets](2026-11-30-api-oom.md) | SEV2: control plane unavailable ~20 min |
| 2026-11-30 | [Locked out of OpenBao after revoking the root token](2026-11-30-openbao-lockout.md) | SEV3: no admin writes to the vault (resolved) |
| 2026-11-30 | [Pods failing on rollout: service links and non-numeric users](2026-11-30-pod-config.md) | SEV4: two new apps not starting |
