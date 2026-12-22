#!/usr/bin/env bash
set -euo pipefail

LAPI_URL="http://10.60.0.2:8085/health"
STATE_DIR="/var/lib/crowdsec-lapi-healthcheck"
STATE_FILE="${STATE_DIR}/state"
FAIL_FILE="${STATE_DIR}/fail_count"
ENV_FILE="/etc/crowdsec/lapi-healthcheck.env"
FAIL_THRESHOLD=2

install -d -m 0700 -o root -g root "${STATE_DIR}"
PREV_STATE="up"
[ -f "${STATE_FILE}" ] && PREV_STATE="$(cat "${STATE_FILE}")"
FAIL_COUNT=0
[ -f "${FAIL_FILE}" ] && FAIL_COUNT="$(cat "${FAIL_FILE}")"

send_tg() {
  local msg="$1"
  [ -r "${ENV_FILE}" ] || return 0
  # shellcheck source=/dev/null
  . "${ENV_FILE}"
  [ -n "${TELEGRAM_SEND_URL:-}" ] && [ -n "${TELEGRAM_CHAT_ID:-}" ] || return 0
  curl -sS --max-time 8 -X POST "${TELEGRAM_SEND_URL}" \
    -d "chat_id=${TELEGRAM_CHAT_ID}" \
    -d "parse_mode=HTML" \
    --data-urlencode "text=${msg}" \
    >/dev/null 2>&1 || true
}

if curl -sf --max-time 5 "${LAPI_URL}" >/dev/null 2>&1; then
  echo "0" > "${FAIL_FILE}"
  if [ "${PREV_STATE}" = "down" ]; then
    echo "up" > "${STATE_FILE}"
    logger -t crowdsec-lapi-healthcheck "RECOVERED: Central LAPI (${LAPI_URL}) is healthy again"
    send_tg "✅ <b>CrowdSec Central LAPI Recovered</b>
• <b>Endpoint:</b> <code>${LAPI_URL}</code>
• <b>Reporter:</b> <code>$(hostname -s)</code>"
  else
    echo "up" > "${STATE_FILE}"
    logger -t crowdsec-lapi-healthcheck "OK: Central LAPI healthy"
  fi
else
  FAIL_COUNT=$((FAIL_COUNT + 1))
  echo "${FAIL_COUNT}" > "${FAIL_FILE}"
  logger -t crowdsec-lapi-healthcheck "FAIL (${FAIL_COUNT}/${FAIL_THRESHOLD}): Central LAPI (${LAPI_URL}) unreachable"
  if [ "${FAIL_COUNT}" -ge "${FAIL_THRESHOLD}" ] && [ "${PREV_STATE}" != "down" ]; then
    echo "down" > "${STATE_FILE}"
    send_tg "🚨 <b>CrowdSec Central LAPI Unreachable</b>
• <b>Endpoint:</b> <code>${LAPI_URL}</code>
• <b>Reporter:</b> <code>$(hostname -s)</code>
• <b>Note:</b> Existing nftables bans remain enforced."
  fi
fi
