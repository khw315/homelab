#!/usr/bin/env bash

# ==============================================================================
# Docker Mailserver Automated Backup Script with GPG AES-256, Cloudflare R2 & Telegram
# ==============================================================================
# Backups:
#   1. Logical MariaDB dump (roundcubemail) + Mail Data, State, Configs, SSL, & Env
#   2. Client-side GPG AES-256 encryption (.tar.gz.gpg)
#   3. Off-site Cloud Upload (Cloudflare R2 S3 bucket, TLS verified)
# Features:
#   - Secrets loaded from .env (zero hardcoded credentials)
#   - Automatic retention / cleanup of old local & R2 cloud backups (keeps 3)
#   - Telegram status notification with file size & R2 upload status
#   - Containerized AWS CLI (zero host dependencies required)
# ==============================================================================

set -euo pipefail
umask 077

# Directory locations
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
BACKUP_ROOT="${SCRIPT_DIR}/backups/mailserver"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"
LOG_FILE="${BACKUP_ROOT}/backup_${TIMESTAMP}.log"
DB_DUMP_DIR="$(mktemp -d)"
MAX_BACKUPS=3

cleanup_tmp() {
    rm -rf "${DB_DUMP_DIR}"
}
trap cleanup_tmp EXIT

# Ensure backup directory exists
mkdir -p "${BACKUP_ROOT}"

# Redirect output to both console and logfile
exec > >(tee -a "${LOG_FILE}") 2>&1

echo "============================================================"
echo " Starting Docker Mailserver Backup: $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================================"

# Load secrets & settings from .env
if [[ ! -f "${ENV_FILE}" ]]; then
    echo "[!] Error: ${ENV_FILE} tidak ditemukan!"
    exit 1
fi
set -a
# shellcheck source=/dev/null
source "${ENV_FILE}"
set +a

TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN:-}"
TELEGRAM_CHAT_ID="${TELEGRAM_CHAT_ID:-}"
R2_BUCKET="${R2_BUCKET:-}"
R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID:-}"
R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY:-}"
R2_ENDPOINT="${R2_ENDPOINT:-}"
R2_REGION="${R2_REGION:-auto}"
R2_PREFIX="${R2_PREFIX:-backups/mailserver}"

# Ensure R2_ENDPOINT has proper http/https scheme
if [ -n "${R2_ENDPOINT}" ]; then
    if [[ "${R2_ENDPOINT}" =~ ^// ]]; then
        R2_ENDPOINT="https:${R2_ENDPOINT}"
    elif [[ ! "${R2_ENDPOINT}" =~ ^https?:// ]]; then
        R2_ENDPOINT="https://${R2_ENDPOINT}"
    fi
fi

# Helper function to send Telegram notification
send_telegram() {
    local message="$1"
    if [ -n "${TELEGRAM_BOT_TOKEN}" ] && [ -n "${TELEGRAM_CHAT_ID}" ]; then
        curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
            -d chat_id="${TELEGRAM_CHAT_ID}" \
            -d parse_mode="Markdown" \
            -d text="${message}" > /dev/null 2>&1 || true
    fi
}

on_error() {
    local exit_code=$?
    echo "[!] Error occurred during backup on line $1. Exit code: ${exit_code}"
    send_telegram "❌ *Docker Mailserver Backup Failed!*%0A*Host:* \`$(hostname 2>/dev/null || echo 'server')\`%0A*Time:* \`$(date '+%Y-%m-%d %H:%M:%S')\`%0A*Error code:* \`${exit_code}\`"
    cleanup_tmp
    exit "${exit_code}"
}
trap 'on_error $LINENO' ERR

# ------------------------------------------------------------------------------
# 1. Dump MariaDB (Roundcube), Compress & Encrypt (GPG AES-256)
# ------------------------------------------------------------------------------
echo "[1/3] Dumping MariaDB (roundcubemail), compressing & encrypting (GPG AES-256)..."
TMP_TARBALL="${DB_DUMP_DIR}/mailserver_backup_${TIMESTAMP}.tar.gz"
FINAL_ARCHIVE_NAME="mailserver_backup_${TIMESTAMP}.tar.gz.gpg"
FINAL_ARCHIVE="${BACKUP_ROOT}/${FINAL_ARCHIVE_NAME}"

if [ ! -d "${SCRIPT_DIR}/docker-data" ]; then
    echo "[!] docker-data directory not found in: ${SCRIPT_DIR}"
    exit 1
fi

DB_DUMP_FILE="${DB_DUMP_DIR}/roundcubemail_${TIMESTAMP}.sql"
docker exec roundcube-db mariadb-dump \
    --single-transaction \
    --quick \
    --routines \
    --triggers \
    -u root \
    -p"${ROUNDCUBE_DB_ROOT_PASSWORD:?ROUNDCUBE_DB_ROOT_PASSWORD required}" \
    roundcubemail > "${DB_DUMP_FILE}"
echo "      MariaDB dump created: $(du -sh "${DB_DUMP_FILE}" | cut -f1)"

TAR_ITEMS=(
    docker-data
    mailserver.env
    compose.yaml
    .env
    mailctl.sh
)
[ -d "${SCRIPT_DIR}/ssl" ] && TAR_ITEMS+=(ssl)
[ -d "${SCRIPT_DIR}/.lego" ] && TAR_ITEMS+=(.lego)
[ -d "${SCRIPT_DIR}/unbound" ] && TAR_ITEMS+=(unbound)
[ -d "${SCRIPT_DIR}/mta-sts" ] && TAR_ITEMS+=(mta-sts)
[ -d "${SCRIPT_DIR}/roundcube-plugins" ] && TAR_ITEMS+=(roundcube-plugins)
[ -f "${SCRIPT_DIR}/renew-mail-certs.sh" ] && TAR_ITEMS+=(renew-mail-certs.sh)
[ -d "${SCRIPT_DIR}/mailctl" ] && TAR_ITEMS+=(mailctl)

tar --warning=no-file-ignored \
    --exclude="docker-data/dms/mail-state/spool-postfix/private/*" \
    --exclude="docker-data/dms/mail-state/spool-postfix/public/*" \
    --exclude="docker-data/roundcube-db" \
    --exclude="docker-data/roundcube-db/*" \
    --exclude="*.sock" \
    -czf "${TMP_TARBALL}" \
    -C "${SCRIPT_DIR}" "${TAR_ITEMS[@]}" \
    -C "${DB_DUMP_DIR}" "$(basename "${DB_DUMP_FILE}")"

mkdir -m 700 -p "${DB_DUMP_DIR}/gnupg"
gpg --homedir "${DB_DUMP_DIR}/gnupg" \
    --batch --yes --symmetric \
    --cipher-algo AES256 \
    --s2k-mode 3 \
    --s2k-digest-algo SHA512 \
    --s2k-count 65011712 \
    --passphrase-fd 3 \
    --output "${FINAL_ARCHIVE}" \
    "${TMP_TARBALL}" 3<<<"${BACKUP_ENCRYPTION_KEY:?BACKUP_ENCRYPTION_KEY required}"

rm -f "${TMP_TARBALL}"
chmod 600 "${FINAL_ARCHIVE}"
TOTAL_SIZE=$(du -sh "${FINAL_ARCHIVE}" | cut -f1)
echo "      Encrypted archive created: ${FINAL_ARCHIVE_NAME} (${TOTAL_SIZE})"

# ------------------------------------------------------------------------------
# 2. Upload to Cloudflare R2 (Using Containerized AWS CLI, TLS Verified)
# ------------------------------------------------------------------------------
R2_STATUS="Not Configured"
if [ -n "${R2_BUCKET}" ] && [ -n "${R2_ACCESS_KEY_ID}" ] && [ -n "${R2_SECRET_ACCESS_KEY}" ] && [ -n "${R2_ENDPOINT}" ]; then
    echo "[2/3] Uploading encrypted backup to Cloudflare R2 (s3://${R2_BUCKET}/${R2_PREFIX})..."

    docker run --rm \
        -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
        -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
        -e AWS_DEFAULT_REGION="${R2_REGION}" \
        -v "${BACKUP_ROOT}:/aws_backup:ro" \
        amazon/aws-cli \
        --endpoint-url "${R2_ENDPOINT}" \
        s3 cp "/aws_backup/${FINAL_ARCHIVE_NAME}" "s3://${R2_BUCKET}/${R2_PREFIX}/${FINAL_ARCHIVE_NAME}"

    echo "      Successfully uploaded to s3://${R2_BUCKET}/${R2_PREFIX}/${FINAL_ARCHIVE_NAME}"
    R2_STATUS="Uploaded to R2 (s3://${R2_BUCKET}/${R2_PREFIX}/${FINAL_ARCHIVE_NAME})"
else
    echo "[2/3] Cloudflare R2 credentials incomplete. Skipping cloud upload."
fi

# ------------------------------------------------------------------------------
# 3. Cleanup Old Backups (Retention Policy: Keep latest MAX_BACKUPS copies)
# ------------------------------------------------------------------------------
echo "[3/3] Applying retention policy (keeping latest ${MAX_BACKUPS} backup copies)..."

# 3a. Local cleanup (matches both legacy .tar.gz and encrypted .tar.gz.gpg)
(cd "${BACKUP_ROOT}" && ls -1t mailserver_backup_*.tar.gz* 2>/dev/null | tail -n +$((MAX_BACKUPS + 1)) | while IFS= read -r file; do
    if [ -f "${file}" ]; then
        echo "      Deleting old local backup: ${file}"
        rm -f "${file}"
    fi
done)

(cd "${BACKUP_ROOT}" && ls -1t backup_*.log 2>/dev/null | tail -n +$((MAX_BACKUPS + 1)) | while IFS= read -r file; do
    [ -f "${file}" ] && rm -f "${file}"
done)

# 3b. Cloudflare R2 cleanup
if [ -n "${R2_BUCKET}" ] && [ -n "${R2_ACCESS_KEY_ID}" ] && [ -n "${R2_SECRET_ACCESS_KEY}" ] && [ -n "${R2_ENDPOINT}" ]; then
    echo "      Checking Cloudflare R2 backups retention..."
    R2_BACKUPS=$(docker run --rm \
        -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
        -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
        -e AWS_DEFAULT_REGION="${R2_REGION}" \
        amazon/aws-cli \
        --endpoint-url "${R2_ENDPOINT}" \
        s3 ls "s3://${R2_BUCKET}/${R2_PREFIX}/" 2>/dev/null | grep "mailserver_backup_" | awk '{print $4}' | sort -r || true)

    COUNT=0
    for BACKUP_ITEM in ${R2_BACKUPS}; do
        COUNT=$((COUNT + 1))
        if [ "${COUNT}" -gt "${MAX_BACKUPS}" ]; then
            echo "      Deleting old cloud backup: s3://${R2_BUCKET}/${R2_PREFIX}/${BACKUP_ITEM}"
            docker run --rm \
                -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
                -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
                -e AWS_DEFAULT_REGION="${R2_REGION}" \
                amazon/aws-cli \
                --endpoint-url "${R2_ENDPOINT}" \
                s3 rm "s3://${R2_BUCKET}/${R2_PREFIX}/${BACKUP_ITEM}" >/dev/null 2>&1 || true
        fi
    done
fi

echo "============================================================"
echo " Docker Mailserver Backup Completed Successfully!"
echo " Output File : ${FINAL_ARCHIVE}"
echo " Total Size  : ${TOTAL_SIZE}"
echo " Cloud Status: ${R2_STATUS}"
echo " Timestamp   : $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================================"

# Send success notification via Telegram
send_telegram "✅ *Docker Mailserver Backup Success (Encrypted)!*%0A*Host:* \`$(hostname 2>/dev/null || echo 'server')\`%0A*File:* \`${FINAL_ARCHIVE_NAME}\`%0A*Size:* \`${TOTAL_SIZE}\`%0A*Cloud:* \`${R2_STATUS}\`%0A*Time:* \`$(date '+%Y-%m-%d %H:%M:%S')\`"

exit 0
