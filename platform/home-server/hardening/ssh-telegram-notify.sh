#!/usr/bin/env bash
# Hanya kirim notifikasi saat sesi SSH dibuka
[ "${PAM_TYPE:-}" = "open_session" ] || exit 0
[ -r /etc/ssh/telegram-notify.env ] || exit 0
# shellcheck source=/dev/null
. /etc/ssh/telegram-notify.env

HOST="$(hostname -f 2>/dev/null || hostname)"
DATE="$(date "+%Y-%m-%d %H:%M:%S %Z")"
USER_NAME="${PAM_USER:-unknown}"
RHOST="${PAM_RHOST:-unknown}"
SERVICE="${PAM_SERVICE:-sshd}"

# Skip notifikasi Telegram untuk IP WireGuard node yang di-whitelist
for ip in ${WHITELIST_IPS:-}; do
  if [ "${RHOST}" = "${ip}" ]; then
    logger -t ssh-telegram-notify "Suppressed alert for whitelisted RHOST=${RHOST} user=${USER_NAME}" 2>/dev/null || true
    exit 0
  fi
done

TEXT="🔐 *SSH Login Detected*
• *Host:* \`${HOST}\`
• *User:* \`${USER_NAME}\`
• *Source IP:* \`${RHOST}\`
• *Service:* \`${SERVICE}\`
• *Time:* \`${DATE}\`"

# Jalankan di background dengan timeout singkat agar tidak pernah menghambat login SSH
(
  curl -sS --max-time 5 -X POST \
    "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    -d "chat_id=${TELEGRAM_CHAT_ID}" \
    -d "parse_mode=Markdown" \
    --data-urlencode "text=${TEXT}" \
    >/dev/null 2>&1
) &
exit 0
