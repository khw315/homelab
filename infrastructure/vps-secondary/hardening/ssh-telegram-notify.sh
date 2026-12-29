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

# Skip notifikasi Telegram untuk subnet lokal yang di-whitelist (CIDR)
if [ -n "${WHITELIST_CIDRS:-}" ] && command -v python3 >/dev/null 2>&1; then
  if python3 - "${RHOST}" "${WHITELIST_CIDRS}" << "PYEOF" 2>/dev/null
import ipaddress, sys
addr = ipaddress.ip_address(sys.argv[1])
nets = [ipaddress.ip_network(n, strict=False) for n in sys.argv[2].split()]
sys.exit(0 if any(addr in net for net in nets) else 1)
PYEOF
  then
    logger -t ssh-telegram-notify "Suppressed alert for whitelisted subnet RHOST=${RHOST} user=${USER_NAME}" 2>/dev/null || true
    exit 0
  fi
fi

# Jalankan lookup GeoIP + kirim Telegram di background agar tidak pernah menghambat login SSH
(
  LOCATION="Unknown"
  ISP=""

  if command -v python3 >/dev/null 2>&1; then
    GEO_INFO="$(python3 - "${RHOST}" << "PYGEO" 2>/dev/null
import ipaddress, json, sys, urllib.request

ip_str = sys.argv[1].strip()
try:
    addr = ipaddress.ip_address(ip_str)
    if addr.is_private or addr.is_loopback or addr.is_link_local or addr.is_reserved or addr.is_multicast:
        print("Internal / Private Network|")
        sys.exit(0)
except ValueError:
    print("Unknown|")
    sys.exit(0)

# Primary: ip-api.com (no API key needed)
try:
    url = f"http://ip-api.com/json/{ip_str}?fields=status,country,regionName,city,isp,as"
    with urllib.request.urlopen(url, timeout=3) as r:
        d = json.loads(r.read().decode("utf-8", "replace"))
    if d.get("status") == "success":
        parts = [p for p in (d.get("city"), d.get("regionName"), d.get("country")) if p]
        loc = ", ".join(parts) if parts else "Unknown"
        isp = d.get("isp") or ""
        asn = (d.get("as") or "").split(" ", 1)[0]
        if isp and asn and asn.startswith("AS"):
            isp_out = f"{isp} ({asn})"
        else:
            isp_out = isp or asn
        print(f"{loc}|{isp_out}")
        sys.exit(0)
except Exception:
    pass

# Fallback: ipinfo.io
try:
    url = f"https://ipinfo.io/{ip_str}/json"
    with urllib.request.urlopen(url, timeout=3) as r:
        d = json.loads(r.read().decode("utf-8", "replace"))
    parts = [p for p in (d.get("city"), d.get("region"), d.get("country")) if p]
    loc = ", ".join(parts) if parts else "Unknown"
    isp_out = d.get("org") or ""
    print(f"{loc}|{isp_out}")
    sys.exit(0)
except Exception:
    pass

print("Unknown (lookup failed)|")
PYGEO
)"
    if [ -n "${GEO_INFO}" ]; then
      LOCATION="${GEO_INFO%%|*}"
      ISP="${GEO_INFO#*|}"
    fi
  fi

  TEXT="🔐 *SSH Login Detected*
• *Host:* \`${HOST}\`
• *User:* \`${USER_NAME}\`
• *Source IP:* \`${RHOST}\`
• *Location:* \`${LOCATION}\`"
  if [ -n "${ISP}" ]; then
    TEXT="${TEXT}
• *ISP:* \`${ISP}\`"
  fi
  TEXT="${TEXT}
• *Service:* \`${SERVICE}\`
• *Time:* \`${DATE}\`"

  curl -sS --max-time 5 -X POST \
    "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    -d "chat_id=${TELEGRAM_CHAT_ID}" \
    -d "parse_mode=Markdown" \
    --data-urlencode "text=${TEXT}" \
    >/dev/null 2>&1
) &
exit 0
