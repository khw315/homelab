#!/usr/bin/env bash

# ==============================================================================
# Docker Mailserver Backup Integrity Verification (Read-Only, Zero-Plaintext)
# ==============================================================================
# Verifies the latest GPG AES-256 encrypted backup (.tar.gz.gpg) by streaming
# decryption directly into `tar -tzf -` in memory (no plaintext written to disk)
# and checking that critical mailserver & MariaDB dump entries are present.
# ==============================================================================

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
BACKUP_ROOT="${SCRIPT_DIR}/backups/mailserver"
LOG_FILE="${BACKUP_ROOT}/verify.log"
TMP_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

mkdir -p "${BACKUP_ROOT}"
touch "${LOG_FILE}"
chmod 600 "${LOG_FILE}"

# Load secrets & notification settings from .env (never print secret values)
if [[ ! -f "${ENV_FILE}" ]]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [!] Error: .env tidak ditemukan" | tee -a "${LOG_FILE}" >&2
    exit 1
fi
set -a
# shellcheck source=/dev/null
source "${ENV_FILE}"
set +a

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

fail_and_alert() {
    local reason="$1"
    local ts
    ts="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[${ts}] [FAIL] ${reason}" | tee -a "${LOG_FILE}" >&2
    send_telegram "🚨 *Mailserver Backup Verification FAILED!*%0A*Host:* \`$(hostname 2>/dev/null || echo 'server')\`%0A*Time:* \`${ts}\`%0A*Reason:* ${reason}"
    exit 1
}

LATEST_ARCHIVE="$(find "${BACKUP_ROOT}" -maxdepth 1 -type f -name 'mailserver_backup_*.tar.gz.gpg' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2-)"
if [[ -z "${LATEST_ARCHIVE}" || ! -f "${LATEST_ARCHIVE}" ]]; then
    fail_and_alert "Tidak ditemukan file backup .tar.gz.gpg di ${BACKUP_ROOT}"
fi

ARCHIVE_NAME="$(basename "${LATEST_ARCHIVE}")"
ARCHIVE_SIZE="$(du -sh "${LATEST_ARCHIVE}" | cut -f1)"
mkdir -m 700 -p "${TMP_DIR}/gnupg"
LIST_FILE="${TMP_DIR}/manifest.txt"

if ! gpg --homedir "${TMP_DIR}/gnupg" \
    --batch --yes --quiet \
    --pinentry-mode loopback \
    --passphrase-fd 3 \
    --decrypt "${LATEST_ARCHIVE}" 3<<<"${BACKUP_ENCRYPTION_KEY:?BACKUP_ENCRYPTION_KEY required}" \
    | tar -tzf - > "${LIST_FILE}" 2>/dev/null; then
    fail_and_alert "Gagal dekripsi atau arsip rusak: ${ARCHIVE_NAME}"
fi

ENTRY_COUNT="$(wc -l < "${LIST_FILE}")"
MISSING=()
grep -q '^docker-data/dms/config/' "${LIST_FILE}" || MISSING+=("docker-data/dms/config/")
grep -q '^compose.yaml$' "${LIST_FILE}" || MISSING+=("compose.yaml")
grep -qE '(^|/)roundcubemail_[0-9_]+\.sql$' "${LIST_FILE}" || MISSING+=("roundcubemail_*.sql")

if [[ ${#MISSING[@]} -gt 0 ]]; then
    fail_and_alert "Komponen penting hilang di ${ARCHIVE_NAME}: ${MISSING[*]}"
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] [OK] Verified ${ARCHIVE_NAME} (${ARCHIVE_SIZE}, ${ENTRY_COUNT} entries, zero plaintext on disk)" | tee -a "${LOG_FILE}"
