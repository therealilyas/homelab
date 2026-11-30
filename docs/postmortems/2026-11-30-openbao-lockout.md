# Postmortem: locked out of OpenBao after revoking the root token

**Date:** 2026-11-30 · **Severity:** SEV3 · **Status:** resolved (vault rebuilt, 14:20)

## Impact
No human or automation can write new secrets. Existing secrets keep syncing (ESO has a
read-only Kubernetes-auth role), so running apps are unaffected. Vaultwarden's admin token
could not be created; Vaultwarden runs without an admin panel for now.

## Root cause
The runbook order was "create a human login, then revoke root". The root token was
revoked first, so no admin identity existed. Recovering with `generate-root` failed with
`unsupported operation`: since OpenBao 2.5.3 the unauthenticated `sys/generate-root`
endpoints are disabled by default (CVE-2026-5807).

## What went well
Least privilege held: ESO could only read, so the lockout did not spread. Unseal keys were
safe in a mode-600 file, so recovery is possible.

## What went wrong
- The order of operations was documented in chat, not enforced by the tooling.
- The helper script printed success even when OpenBao returned errors (fixed).

## Action items
- [x] `openbao.sh` fails on API errors (commit `f83b107`).
- [x] `openbao.sh gen-root` break-glass flow added (unseal keys + OTP).
- [x] Resolution: the vault only held re-seedable secrets, so it was rebuilt from scratch (wipe PVC, init, re-seed, resync ESO, restart Grafana/Vaultwarden) instead of re-enabling unauthenticated generate-root. Alternative documented: temporarily set `disable_unauthed_generate_root_endpoints = false` on the
      listener, `gen-root`, `user ilyas`, revert the setting, `revoke-root`
      (runbook: docs/runbooks/openbao.md). Needs a human at the keyboard.
- [x] `revoke-root` refuses to run when no userpass admin exists.
- [ ] Auto-unseal + break-glass via Azure Key Vault (hybrid phase).
