#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"

if [[ ! -f "${ENV_FILE}" ]]; then
    echo "[-] Error: ${ENV_FILE} tidak ditemukan!" >&2
    exit 1
fi

set -a
# shellcheck source=/dev/null
source "${ENV_FILE}"
set +a

cd "${SCRIPT_DIR}"

# Jalankan lego v5 run (otomatis get/renew jika sisa masa berlaku <= 30 hari)
CF_DNS_API_TOKEN="${CF_DNS_API_TOKEN:?CF_DNS_API_TOKEN required}" \
    lego run \
        --accept-tos \
        --email "admin@example.org" \
        --dns cloudflare \
        --domains mail.example.org \
        --path "${SCRIPT_DIR}/.lego" \
        --renew-days 30 \
        --reuse-key \
        --no-random-sleep

# Reload sertifikat di dalam container tanpa downtime
docker compose -f "${SCRIPT_DIR}/compose.yaml" exec -T mailserver postfix reload
docker compose -f "${SCRIPT_DIR}/compose.yaml" exec -T mailserver dovecot reload
