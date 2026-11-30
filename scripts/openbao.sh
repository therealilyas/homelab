#!/usr/bin/env bash
# OpenBao day-1/day-2 helper. Talks to the API through a kubectl port-forward.
# Secrets never go to stdout: init output is kept in $INIT_FILE (mode 600).
#
#   scripts/openbao.sh init        # first time: init (Shamir 3/2) + unseal + configure + seed
#   scripts/openbao.sh unseal      # after every node/pod restart
#   scripts/openbao.sh status
#   scripts/openbao.sh user NAME   # create a human admin login (asks for the password)
#   scripts/openbao.sh revoke-root # revoke the root token once you have a human login
#   scripts/openbao.sh put-random PATH KEY [TOKEN_ENV]  # write a random secret if absent
set -euo pipefail

NS=openbao
POD=openbao-0
PORT=18200
ADDR="http://127.0.0.1:${PORT}"
INIT_FILE="${HOME}/.config/homelab/openbao-init.json"

command -v jq >/dev/null || { echo "jq is required (sudo apt-get install -y jq)"; exit 1; }

start_pf() {
  kubectl -n "$NS" wait --for=jsonpath='{.status.phase}'=Running "pod/$POD" --timeout=180s >/dev/null
  kubectl -n "$NS" port-forward "pod/$POD" "${PORT}:8200" >/dev/null 2>&1 &
  PF_PID=$!
  trap 'kill $PF_PID 2>/dev/null || true' EXIT
  for _ in $(seq 1 30); do curl -s "$ADDR/v1/sys/health" >/dev/null && return 0; sleep 1; done
  echo "port-forward to $POD failed"; exit 1
}

root_token() {
  local t; t=$(jq -r '.root_token // empty' "$INIT_FILE" 2>/dev/null || true)
  [[ -n "$t" ]] || { echo "No root token in $INIT_FILE (revoked?). Log in as a human admin instead." >&2; exit 1; }
  printf '%s' "$t"
}

# api METHOD PATH [JSON]  - authenticated call; token goes via a header file, not argv.
# Fails (exit 1) when OpenBao answers with {"errors": [...]}.
api() {
  local out; out=$(_api "$@")
  if jq -e '.errors | length > 0' <<<"$out" >/dev/null 2>&1; then
    echo "OpenBao error on $1 $2: $(jq -c .errors <<<"$out")" >&2; return 1
  fi
  printf '%s' "$out"
}
_api() {
  local method=$1 path=$2 data=${3:-}
  if [[ -n "$data" ]]; then
    curl -sS -X "$method" -H @<(printf 'X-Vault-Token: %s\n' "$TOKEN") \
      -H 'Content-Type: application/json' --data @<(printf '%s' "$data") "$ADDR/v1/$path"
  else
    curl -sS -X "$method" -H @<(printf 'X-Vault-Token: %s\n' "$TOKEN") "$ADDR/v1/$path"
  fi
}

status() { curl -s "$ADDR/v1/sys/seal-status" | jq '{initialized, sealed, t, n, progress, version}'; }

unseal() {
  if [[ $(curl -s "$ADDR/v1/sys/seal-status" | jq -r .sealed) == "false" ]]; then echo "already unsealed"; return; fi
  local threshold; threshold=$(jq -r '.unseal_threshold' "$INIT_FILE")
  for i in $(seq 0 $((threshold - 1))); do
    jq -c --argjson i "$i" '{key: .keys_base64[$i]}' "$INIT_FILE" \
      | curl -s -X PUT --data @- "$ADDR/v1/sys/unseal" | jq -c '{sealed, progress, errors}'
  done
  [[ $(curl -s "$ADDR/v1/sys/seal-status" | jq -r .sealed) == "false" ]] || { echo "still sealed"; exit 1; }
}

configure() {
  TOKEN=$(root_token)
  local mounts auths; mounts=$(api GET sys/mounts); auths=$(api GET sys/auth)
  jq -e '.data["kv/"]' <<<"$mounts" >/dev/null || api POST sys/mounts/kv '{"type":"kv","options":{"version":"2"}}'
  jq -e '.data["kubernetes/"]' <<<"$auths" >/dev/null || api POST sys/auth/kubernetes '{"type":"kubernetes"}'
  jq -e '.data["userpass/"]' <<<"$auths" >/dev/null || api POST sys/auth/userpass '{"type":"userpass"}'
  # OpenBao runs in-cluster, so it uses its own ServiceAccount + CA to call TokenReview.
  api POST auth/kubernetes/config '{"kubernetes_host":"https://kubernetes.default.svc"}'
  api PUT sys/policies/acl/eso "$(jq -n --arg p 'path "kv/data/*" { capabilities = ["read"] }
path "kv/metadata/*" { capabilities = ["read", "list"] }' '{policy: $p}')"
  api PUT sys/policies/acl/admin "$(jq -n --arg p 'path "*" { capabilities = ["create", "read", "update", "delete", "list", "sudo"] }' '{policy: $p}')"
  api POST auth/kubernetes/role/eso '{"bound_service_account_names":["external-secrets"],"bound_service_account_namespaces":["external-secrets"],"token_policies":["eso"],"token_ttl":"1h"}'
  echo "configured: kv v2, kubernetes auth (role eso), userpass, policies eso+admin"
}

seed() {
  TOKEN=$(root_token)
  if _api GET kv/data/monitoring/grafana | jq -e '.data.data' >/dev/null 2>&1; then echo "kv/monitoring/grafana exists"; return; fi
  api POST kv/data/monitoring/grafana "$(jq -n --arg p "$(openssl rand -base64 24)" '{data: {"admin-user": "admin", "admin-password": $p}}')" >/dev/null
  echo "seeded kv/monitoring/grafana with a random password"
}

case "${1:-status}" in
  init)
    start_pf
    if [[ $(curl -s "$ADDR/v1/sys/init" | jq -r .initialized) == "true" ]]; then
      echo "already initialized"
    else
      mkdir -p "$(dirname "$INIT_FILE")"; umask 077
      curl -s -X PUT --data '{"secret_shares":3,"secret_threshold":2}' "$ADDR/v1/sys/init" \
        | jq '. + {unseal_threshold: 2}' > "$INIT_FILE"
      chmod 600 "$INIT_FILE"
      echo "initialized; keys + root token saved to $INIT_FILE (600)"
    fi
    unseal; configure; seed; status ;;
  unseal) start_pf; unseal; status ;;
  status) start_pf; status ;;
  user)
    name=${2:?usage: user NAME}; start_pf; TOKEN=$(root_token)
    read -rsp "New OpenBao password for $name: " p1; echo
    read -rsp "Repeat: " p2; echo
    [[ "$p1" == "$p2" && ${#p1} -ge 12 ]] || { echo "passwords differ or shorter than 12 chars"; exit 1; }
    api POST "auth/userpass/users/$name" "$(jq -n --arg p "$p1" '{password: $p, token_policies: "admin", token_ttl: "8h"}')"
    echo "user $name created: log in at https://vault.192.168.1.220.nip.io (method: Username)" ;;
  revoke-root)
    start_pf; TOKEN=$(root_token)
    # Guard (postmortem 2026-11-30): never revoke root while no human admin login exists.
    if ! _api LIST auth/userpass/users | jq -e '.data.keys | length > 0' >/dev/null 2>&1; then
      echo "refusing: create a human admin first (scripts/openbao.sh user NAME)" >&2; exit 1
    fi
    api POST auth/token/revoke-self >/dev/null
    tmp=$(mktemp); jq 'del(.root_token)' "$INIT_FILE" > "$tmp" && mv "$tmp" "$INIT_FILE" && chmod 600 "$INIT_FILE"
    echo "root token revoked (regenerate with 'bao operator generate-root' + unseal keys if ever needed)" ;;
  put-random)
    # Admin token: root token if still present, otherwise BAO_TOKEN from the environment
    path=${2:?usage: put-random PATH KEY}; key=${3:?usage: put-random PATH KEY}; start_pf
    TOKEN=${BAO_TOKEN:-$(root_token)}
    if _api GET "kv/data/$path" | jq -e --arg k "$key" '.data.data[$k]' >/dev/null 2>&1; then echo "kv/$path:$key exists"; exit 0; fi
    current=$(_api GET "kv/data/$path" | jq -c '.data.data // {}' 2>/dev/null || echo '{}')
    api POST "kv/data/$path" "$(jq -n --argjson cur "$current" --arg k "$key" --arg v "$(openssl rand -base64 36)" '{data: ($cur + {($k): $v})}')" >/dev/null
    echo "wrote random kv/$path:$key" ;;
  *) sed -n '2,11p' "$0"; exit 1 ;;
esac
