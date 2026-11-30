#!/usr/bin/env bash
# Wire Alertmanager to Telegram without putting the bot token in Git or in the terminal history.
# 1) asks for the bot token (hidden), 2) finds your chat id from the last message you sent the bot,
# 3) sends a test message, 4) renders ops/alertmanager/alertmanager.yaml.tmpl into the Secret
#    monitoring/alertmanager-homelab that kube-prometheus-stack uses (useExistingSecret).
set -euo pipefail
cd "$(dirname "$0")/.."

read -rsp "Telegram bot token (from @BotFather): " TOKEN; echo
TOKEN=$(printf %s "$TOKEN" | tr -d "[:space:]\"")
[[ "$TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]{20,}$ ]] || { echo "that does not look like a bot token (got ${#TOKEN} chars, expected 123456789:ABC...)" >&2; exit 1; }

api() { curl -fsS --config <(printf 'url = "https://api.telegram.org/bot%s/%s"\n' "$TOKEN" "$1") "${@:2}"; }

CHAT_ID=$(api getUpdates | jq -r '[.result[] | (.message // .channel_post) | select(.) | .chat.id] | last // empty')
[[ -n "$CHAT_ID" ]] || { echo "no messages found: send any message to your bot first, then re-run" >&2; exit 1; }

api sendMessage --data-urlencode "chat_id=$CHAT_ID" \
  --data-urlencode "text=✅ Homelab Alertmanager is connected. Alerts will arrive here." >/dev/null
echo "test message sent (check Telegram)"

cfg=$(<ops/alertmanager/alertmanager.yaml.tmpl)
cfg=${cfg//__TELEGRAM_BOT_TOKEN__/$TOKEN}
cfg=${cfg//__TELEGRAM_CHAT_ID__/$CHAT_ID}
kubectl -n monitoring create secret generic alertmanager-homelab \
  --from-file=alertmanager.yaml=<(printf '%s\n' "$cfg") \
  --dry-run=client -o yaml | kubectl apply -f - >/dev/null
unset TOKEN cfg
echo "secret monitoring/alertmanager-homelab updated"
