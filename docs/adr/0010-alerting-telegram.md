# ADR-0010: Alerts to Telegram, routing in Git, secrets out of Git

**Status:** accepted · 2026-11-30

## Decision
- Alertmanager (kube-prometheus-stack) sends to a private Telegram bot: grouped by
  alertname/namespace, 12 h repeat, resolved notices on, critical inhibits warning,
  Watchdog/InfoInhibitor silenced.
- Routing lives in Git (`ops/alertmanager/alertmanager.yaml.tmpl`). The bot token and
  chat id are injected by `scripts/alertmanager-telegram.sh` into the Secret
  `monitoring/alertmanager-homelab`; the chart uses it via `useExistingSecret`.

## Why not ESO now
OpenBao has no admin login until the break-glass recovery is done. Target state:
token + chat id in OpenBao, an ExternalSecret with a template renders the same file.

## Consequences
- Changing routing = edit the template, re-run the script (documented in the runbook).
- Telegram is a single channel; fine for a homelab, no on-call rotation needed.
