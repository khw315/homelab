#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
LEGO_PATH="${SCRIPT_DIR}/.lego"
CERT_FILE="${LEGO_PATH}/certificates/dns.example.com.crt"

if [[ ! -f "${ENV_FILE}" ]]; then
    echo "[-] Error: ${ENV_FILE} tidak ditemukan!" >&2
    exit 1
fi

set -a
# shellcheck source=/dev/null
source "${ENV_FILE}"
set +a

cd "${SCRIPT_DIR}"

BEFORE_HASH=""
if [[ -f "${CERT_FILE}" ]]; then
    BEFORE_HASH="$(sha256sum "${CERT_FILE}" | awk '{print $1}')"
fi

echo "[*] $(date -Is) Memeriksa/renew sertifikat dns.example.com & *.dns.example.com via lego..."

# Jalankan lego run (otomatis issue atau renew jika sisa masa berlaku <= 30 hari)
CF_DNS_API_TOKEN="${CF_DNS_API_TOKEN:?CF_DNS_API_TOKEN required}" \
    lego run \
        --accept-tos \
        --email "admin@example.org" \
        --dns cloudflare \
        --domains "dns.example.com" \
        --domains "*.dns.example.com" \
        --path "${LEGO_PATH}" \
        --renew-days 30 \
        --reuse-key \
        --no-random-sleep

AFTER_HASH=""
if [[ -f "${CERT_FILE}" ]]; then
    AFTER_HASH="$(sha256sum "${CERT_FILE}" | awk '{print $1}')"
fi

if [[ -n "${AFTER_HASH}" && "${BEFORE_HASH}" != "${AFTER_HASH}" ]]; then
    echo "[+] Sertifikat diperbarui. Me-restart container adguardhome..."
    docker compose -f "${SCRIPT_DIR}/docker-compose.yml" restart adguardhome
    echo "[+] Selesai restart adguardhome."
else
    echo "[=] Sertifikat masih berlaku (>30 hari), tidak perlu restart adguardhome."
fi
