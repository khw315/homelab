#!/usr/bin/env bash

# ==============================================================================
# Mailserver Lightweight Health Watchdog with State-Deduplicated Telegram Alerts
# ==============================================================================
# Checks (100% read-only):
#   1. All 6 mailserver stack containers are `healthy`
#   2. Root disk usage < 85%
#   3. TLS certificate (mail.example.org) remaining validity > 21 days
#   4. Postfix mail queue < 20 messages
# Sends Telegram alerts ONLY on state transitions (OK -> FAIL or FAIL -> OK).
# ==============================================================================

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
CERT_FILE="${SCRIPT_DIR}/.lego/certificates/mail.example.org.crt"
STATE_FILE="/tmp/mailserver-watchdog.state"

DISK_THRESHOLD=85
CERT_MIN_DAYS=21
QUEUE_MAX=20
CONTAINERS=(mailserver roundcube roundcube-db roundcube-valkey mailserver-unbound mailserver-mta-sts)

PRINT_STATUS=false
[[ "${1:-}" == "--status" ]] && PRINT_STATUS=true

if [[ -f "${ENV_FILE}" ]]; then
    set -a
    # shellcheck source=/dev/null
    source "${ENV_FILE}"
    set +a
fi

TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"

send_telegram() {
    local message="$1"
    if [[ -n "${TELEGRAM_BOT_TOKEN}" && -n "${TELEGRAM_CHAT_ID}" ]]; then
        curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
            -d chat_id="${TELEGRAM_CHAT_ID}" \
            -d parse_mode="Markdown" \
            -d text="${message}" > /dev/null 2>&1 || true
    fi
}

ISSUES=()

# 1. Container health check
UNHEALTHY=()
for c in "${CONTAINERS[@]}"; do
    st="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$c" 2>/dev/null || echo "missing")"
    if [[ "$st" != "healthy" ]]; then
        UNHEALTHY+=("${c}=${st}")
    fi
done
if [[ ${#UNHEALTHY[@]} -gt 0 ]]; then
    ISSUES+=("Containers unhealthy: ${UNHEALTHY[*]}")
fi

# 2. Root disk usage check
DISK_PCT="$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')"
if [[ "${DISK_PCT}" -ge "${DISK_THRESHOLD}" ]]; then
    ISSUES+=("Disk usage high: ${DISK_PCT}% (>= ${DISK_THRESHOLD}%)")
fi

# 3. TLS certificate expiry check
CERT_DAYS=-1
if [[ -f "${CERT_FILE}" ]]; then
    END_DATE="$(openssl x509 -enddate -noout -in "${CERT_FILE}" 2>/dev/null | cut -d= -f2 || true)"
    if [[ -n "${END_DATE}" ]]; then
        END_EPOCH="$(date -d "${END_DATE}" +%s)"
        NOW_EPOCH="$(date +%s)"
        CERT_DAYS="$(( (END_EPOCH - NOW_EPOCH) / 86400 ))"
    fi
fi
if [[ "${CERT_DAYS}" -le "${CERT_MIN_DAYS}" ]]; then
    ISSUES+=("TLS cert mail.example.org expires in ${CERT_DAYS}d (<= ${CERT_MIN_DAYS}d)")
fi

# 4. Postfix queue length check
QUEUE_LEN="$(docker exec mailserver sh -c 'postqueue -j 2>/dev/null | wc -l' 2>/dev/null || echo "-1")"
if [[ "${QUEUE_LEN}" -lt 0 || "${QUEUE_LEN}" -ge "${QUEUE_MAX}" ]]; then
    ISSUES+=("Postfix queue abnormal: ${QUEUE_LEN} (>= ${QUEUE_MAX})")
fi

PREV_STATE="OK"
[[ -f "${STATE_FILE}" ]] && PREV_STATE="$(cat "${STATE_FILE}" 2>/dev/null || echo "OK")"

HOST_NAME="$(hostname 2>/dev/null || echo 'server')"
TS="$(date '+%Y-%m-%d %H:%M:%S')"

if [[ ${#ISSUES[@]} -gt 0 ]]; then
    SUMMARY="$(printf '%s; ' "${ISSUES[@]}")"
    SUMMARY="${SUMMARY%; }"
    if [[ "${PRINT_STATUS}" == true ]]; then
        echo "[${TS}] [ALERT] ${SUMMARY}"
    fi
    if [[ "${PREV_STATE}" != "FAIL:${SUMMARY}" ]]; then
        printf 'FAIL:%s\n' "${SUMMARY}" > "${STATE_FILE}"
        send_telegram "🚨 *Mailserver Watchdog ALERT*%0A*Host:* \`${HOST_NAME}\`%0A*Time:* \`${TS}\`%0A*Issues:* ${SUMMARY}"
    fi
    exit 1
else
    if [[ "${PRINT_STATUS}" == true ]]; then
        echo "[${TS}] [OK] 6/6 containers healthy | disk=${DISK_PCT}% | cert=${CERT_DAYS}d | queue=${QUEUE_LEN}"
    fi
    if [[ "${PREV_STATE}" != "OK" ]]; then
        echo "OK" > "${STATE_FILE}"
        send_telegram "✅ *Mailserver Watchdog RECOVERED*%0A*Host:* \`${HOST_NAME}\`%0A*Time:* \`${TS}\`%0A*Status:* 6/6 healthy, disk ${DISK_PCT}%, cert ${CERT_DAYS}d, queue ${QUEUE_LEN}"
    fi
    exit 0
fi
