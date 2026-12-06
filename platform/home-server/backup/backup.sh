#!/usr/bin/env bash

# ==============================================================================
# Unified Automated Backup Script for Docker Server Stack & OpenProject
# ==============================================================================
# Features:
#   1. Application Configurations & Compose files -> backups/configs/
#   2. PostgreSQL Database Cluster & Individual DBs -> backups/postgresql/
#   3. OpenProject Database, Assets (/var/openproject/assets), Configs -> backups/openproject/
#   4. Separate Archives & Dedicated Subdirectories for each component
#   5. Cloudflare R2 Uploads to respective S3 bucket paths
#   6. Automatic local & cloud retention cleanup (keeps latest 3 per component)
#   7. Consolidated Telegram status & failure notification
#   8. Containerized AWS CLI (zero host dependencies required)
#
# Usage:
#   ./backup.sh             # Backup all components (stored in separate directories)
#   ./backup.sh all         # Backup all components (stored in separate directories)
#   ./backup.sh configs     # Only Docker application configs
#   ./backup.sh postgresql  # Only PostgreSQL database cluster
#   ./backup.sh openproject # Only OpenProject database & assets
# ==============================================================================

set -euo pipefail

TARGET="${1:-all}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"
BACKUP_BASE_DIR="${SCRIPT_DIR}/backups"
MAX_BACKUPS="${MAX_BACKUPS:-3}"

# ------------------------------------------------------------------------------
# Hardcoded Credentials & Configuration
# ------------------------------------------------------------------------------
# Main PostgreSQL Credentials
POSTGRES_CONTAINER="postgresql"
POSTGRES_USER="postgres"
POSTGRES_PASSWORD=changeme

# OpenProject Database & Path Configuration
OPENPROJECT_DIR="${SCRIPT_DIR}/openproject"
OPENPROJECT_COMPOSE="${OPENPROJECT_DIR}/docker-compose.yml"
OPENPROJECT_DB_USER="postgres"
OPENPROJECT_DB_PASSWORD=changeme
OPENPROJECT_DB_NAME="openproject"
OPENPROJECT_HOST_NAME="jira.example.com"

# Telegram Notification Settings
TELEGRAM_BOT_TOKEN="${TELEGRAM_BOT_TOKEN}"
TELEGRAM_CHAT_ID=changeme

# Cloudflare R2 Object Storage Settings
R2_BUCKET="backup"
R2_ACCESS_KEY_ID=changeme
R2_SECRET_ACCESS_KEY="changeme"
R2_ENDPOINT="https://<CF_ACCOUNT_ID>.r2.cloudflarestorage.com"
R2_REGION="auto"

# Ensure R2_ENDPOINT has proper http/https scheme
if [ -n "${R2_ENDPOINT}" ]; then
    if [[ "${R2_ENDPOINT}" =~ ^// ]]; then
        R2_ENDPOINT="https:${R2_ENDPOINT}"
    elif [[ ! "${R2_ENDPOINT}" =~ ^https?:// ]]; then
        R2_ENDPOINT="https://${R2_ENDPOINT}"
    fi
fi

# Ensure base backup directory exists
mkdir -p "${BACKUP_BASE_DIR}"
MAIN_LOG="${BACKUP_BASE_DIR}/backup_${TIMESTAMP}.log"
exec > >(tee -a "${MAIN_LOG}") 2>&1

echo "============================================================"
echo " Starting Docker Backup [Target: ${TARGET}]"
echo " Timestamp  : $(date '+%Y-%m-%d %H:%M:%S')"
echo " Base Dir   : ${BACKUP_BASE_DIR}"
echo "============================================================"

# Helper function to send Telegram notification
send_telegram() {
    local message="$1"
    if [ -n "${TELEGRAM_BOT_TOKEN:-}" ] && [ -n "${TELEGRAM_CHAT_ID:-}" ]; then
        curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
            -d chat_id="${TELEGRAM_CHAT_ID}" \
            -d parse_mode="Markdown" \
            -d text="${message}" > /dev/null 2>&1 || true
    fi
}

on_error() {
    local exit_code=$?
    echo "[!] Error occurred during backup on line $1. Exit code: ${exit_code}"
    send_telegram "❌ *Backup Failed!*%0A*Target:* \`${TARGET}\`%0A*Host:* \`$(hostname 2>/dev/null || echo 'server')\`%0A*Time:* \`$(date '+%Y-%m-%d %H:%M:%S')\`%0A*Error code:* \`${exit_code}\`"
    exit "${exit_code}"
}
trap 'on_error $LINENO' ERR

SUMMARY_DETAILS=""

# Helper function for Cloudflare R2 upload and retention
upload_and_prune_r2() {
    local local_dir="$1"
    local archive_name="$2"
    local prefix="$3"

    if [ -n "${R2_BUCKET}" ] && [ -n "${R2_ACCESS_KEY_ID}" ] && [ -n "${R2_SECRET_ACCESS_KEY}" ] && [ -n "${R2_ENDPOINT}" ]; then
        echo "    Uploading to Cloudflare R2 (s3://${R2_BUCKET}/backups/${prefix}/${archive_name})..."
        docker run --rm \
            -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
            -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
            -e AWS_DEFAULT_REGION="${R2_REGION}" \
            -v "${local_dir}:/aws_backup" \
            amazon/aws-cli \
            --endpoint-url "${R2_ENDPOINT}" \
            s3 cp "/aws_backup/${archive_name}" "s3://${R2_BUCKET}/backups/${prefix}/${archive_name}"

        echo "    Checking Cloudflare R2 retention for s3://${R2_BUCKET}/backups/${prefix}/..."
        local r2_backups
        r2_backups=$(docker run --rm \
            -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
            -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
            -e AWS_DEFAULT_REGION="${R2_REGION}" \
            amazon/aws-cli \
            --endpoint-url "${R2_ENDPOINT}" \
            s3 ls "s3://${R2_BUCKET}/backups/${prefix}/" 2>/dev/null | grep "${prefix}_backup_" | awk '{print $4}' | sort -r || true)
        
        local count=0
        for item in ${r2_backups}; do
            count=$((count + 1))
            if [ "${count}" -gt "${MAX_BACKUPS}" ]; then
                echo "    Deleting old cloud backup: s3://${R2_BUCKET}/backups/${prefix}/${item}"
                docker run --rm \
                    -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
                    -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
                    -e AWS_DEFAULT_REGION="${R2_REGION}" \
                    amazon/aws-cli \
                    --endpoint-url "${R2_ENDPOINT}" \
                    s3 rm "s3://${R2_BUCKET}/backups/${prefix}/${item}" >/dev/null 2>&1 || true
            fi
        done
    fi
}

# Helper function for local retention pruning
prune_local() {
    local dir="$1"
    local prefix="$2"
    (cd "${dir}" && ls -1t "${prefix}"_backup_*.tar.gz 2>/dev/null | tail -n +$((MAX_BACKUPS + 1)) | while IFS= read -r file; do
        if [ -f "${file}" ]; then
            echo "    Deleting old local backup: ${file}"
            rm -f "${file}"
        fi
    done)
}

# ------------------------------------------------------------------------------
# 1. Backup Docker Configurations & Compose Files
# ------------------------------------------------------------------------------
run_backup_configs() {
    echo ""
    echo "============================================================"
    echo " [1] Backing up Docker Configurations"
    echo "============================================================"
    local dest_dir="${BACKUP_BASE_DIR}/configs"
    mkdir -p "${dest_dir}"
    local tmp_dir="${dest_dir}/tmp_${TIMESTAMP}"
    mkdir -p "${tmp_dir}"
    trap 'rm -rf "${tmp_dir}"' RETURN

    if [ -d "${SCRIPT_DIR}/configs" ]; then
        echo "    Copying configs/ directory..."
        tar --exclude="*.sock" -czf "${tmp_dir}/configs_dir.tar.gz" -C "${SCRIPT_DIR}" configs
    fi

    echo "    Collecting compose files & root .env..."
    local compose_files=()
    [ -f "${SCRIPT_DIR}/.env" ] && compose_files+=(".env")
    [ -f "${SCRIPT_DIR}/docker-compose.yml" ] && compose_files+=("docker-compose.yml")
    [ -f "${SCRIPT_DIR}/DMS.yaml" ] && compose_files+=("DMS.yaml")
    
    for f in "${SCRIPT_DIR}"/compose.*.yml; do
        [ -f "${f}" ] && compose_files+=("$(basename "${f}")")
    done

    if [ ${#compose_files[@]} -gt 0 ]; then
        tar -czf "${tmp_dir}/compose_manifests.tar.gz" -C "${SCRIPT_DIR}" "${compose_files[@]}"
    fi

    local archive_name="configs_backup_${TIMESTAMP}.tar.gz"
    local archive_path="${dest_dir}/${archive_name}"

    tar -czf "${archive_path}" -C "${tmp_dir}" .
    rm -rf "${tmp_dir}"

    local size
    size=$(du -sh "${archive_path}" | cut -f1)
    echo "    Created: ${archive_name} (${size})"

    upload_and_prune_r2 "${dest_dir}" "${archive_name}" "configs"
    prune_local "${dest_dir}" "configs"

    SUMMARY_DETAILS+="%0A• *Configs:* \`${archive_name}\` (${size})"
}

# ------------------------------------------------------------------------------
# 2. Backup PostgreSQL Databases (Full Cluster & Individual DBs)
# ------------------------------------------------------------------------------
run_backup_postgresql() {
    echo ""
    echo "============================================================"
    echo " [2] Backing up PostgreSQL Databases"
    echo "============================================================"
    local dest_dir="${BACKUP_BASE_DIR}/postgresql"
    mkdir -p "${dest_dir}"
    local tmp_dir="${dest_dir}/tmp_${TIMESTAMP}"
    mkdir -p "${tmp_dir}/databases"
    trap 'rm -rf "${tmp_dir}"' RETURN

    if ! docker ps --format '{{.Names}}' | grep -Eq "^${POSTGRES_CONTAINER}\$"; then
        echo "    [!] PostgreSQL container '${POSTGRES_CONTAINER}' is not running. Skipping."
        SUMMARY_DETAILS+="%0A• *PostgreSQL:* \`Container not running\`"
        return 0
    fi

    echo "    Dumping full PostgreSQL cluster (pg_dumpall)..."
    local full_dump="${tmp_dir}/all_databases_${TIMESTAMP}.sql.gz"
    docker exec -e PGPASSWORD="${POSTGRES_PASSWORD}" "${POSTGRES_CONTAINER}" \
        pg_dumpall -U "${POSTGRES_USER}" --clean --if-exists | gzip > "${full_dump}"

    echo "    Dumping individual user databases..."
    local databases
    databases=$(docker exec -e PGPASSWORD="${POSTGRES_PASSWORD}" "${POSTGRES_CONTAINER}" \
        psql -U "${POSTGRES_USER}" -d postgres -t -A -c "SELECT datname FROM pg_database WHERE datistemplate = false AND datname NOT IN ('postgres');" || true)

    for db in ${databases}; do
        if [ -n "${db}" ]; then
            local db_file="${tmp_dir}/databases/${db}_${TIMESTAMP}.sql.gz"
            docker exec -e PGPASSWORD="${POSTGRES_PASSWORD}" "${POSTGRES_CONTAINER}" \
                pg_dump -U "${POSTGRES_USER}" -d "${db}" --clean --if-exists | gzip > "${db_file}"
            echo "      - ${db}: $(du -sh "${db_file}" | cut -f1)"
        fi
    done

    if [ -f "${SCRIPT_DIR}/compose.postgresql.yml" ]; then
        cp "${SCRIPT_DIR}/compose.postgresql.yml" "${tmp_dir}/compose.postgresql.yml"
    fi

    local archive_name="postgresql_backup_${TIMESTAMP}.tar.gz"
    local archive_path="${dest_dir}/${archive_name}"

    tar -czf "${archive_path}" -C "${tmp_dir}" .
    rm -rf "${tmp_dir}"

    local size
    size=$(du -sh "${archive_path}" | cut -f1)
    echo "    Created: ${archive_name} (${size})"

    upload_and_prune_r2 "${dest_dir}" "${archive_name}" "postgresql"
    prune_local "${dest_dir}" "postgresql"

    SUMMARY_DETAILS+="%0A• *PostgreSQL:* \`${archive_name}\` (${size})"
}

# ------------------------------------------------------------------------------
# 3. Backup OpenProject Stack (Database, opdata Assets, Configs)
# ------------------------------------------------------------------------------
run_backup_openproject() {
    echo ""
    echo "============================================================"
    echo " [3] Backing up OpenProject Stack (Database & Assets)"
    echo "============================================================"
    local dest_dir="${BACKUP_BASE_DIR}/openproject"
    mkdir -p "${dest_dir}"
    local tmp_dir="${dest_dir}/tmp_${TIMESTAMP}"
    mkdir -p "${tmp_dir}"
    trap 'rm -rf "${tmp_dir}"' RETURN

    if [ ! -d "${OPENPROJECT_DIR}" ]; then
        echo "    [-] OpenProject directory '${OPENPROJECT_DIR}' not found. Skipping."
        return 0
    fi

    # 3a. Backup OpenProject Database
    local db_dump_file="${tmp_dir}/openproject_db_${TIMESTAMP}.sql.gz"
    local db_backed_up=false

    if docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" ps --status running 2>/dev/null | grep -q "db"; then
        echo "    Dumping OpenProject database via compose db service..."
        docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" exec -e PGPASSWORD="${OPENPROJECT_DB_PASSWORD}" -T db \
            pg_dump -U "${OPENPROJECT_DB_USER}" -d "${OPENPROJECT_DB_NAME}" --clean --if-exists | gzip > "${db_dump_file}"
        db_backed_up=true
    elif docker ps --format '{{.Names}}' | grep -Eq "openproject[-_]db|openproject_db_1"; then
        local op_db_cnt
        op_db_cnt=$(docker ps --format '{{.Names}}' | grep -E "openproject[-_]db|openproject_db_1" | head -n 1)
        echo "    Dumping OpenProject database via container '${op_db_cnt}'..."
        docker exec -e PGPASSWORD="${OPENPROJECT_DB_PASSWORD}" "${op_db_cnt}" \
            pg_dump -U "${OPENPROJECT_DB_USER}" -d "${OPENPROJECT_DB_NAME}" --clean --if-exists | gzip > "${db_dump_file}"
        db_backed_up=true
    else
        echo "    [-] OpenProject db service/container is not currently running."
    fi

    if [ "${db_backed_up}" = true ]; then
        echo "      Database dump created: $(du -sh "${db_dump_file}" | cut -f1)"
    fi

    # 3b. Backup OpenProject Assets (/var/openproject/assets & opdata volume/path)
    local assets_dump_file="${tmp_dir}/openproject_assets_${TIMESTAMP}.tar.gz"
    local assets_backed_up=false

    # Method 1: Dump directly from running OpenProject container if available
    local op_app_cnt
    op_app_cnt=$(docker ps --format '{{.Names}}' | grep -E "openproject[-_](web|worker|cron)" | head -n 1 || true)
    if [ -n "${op_app_cnt}" ]; then
        echo "    Backing up OpenProject assets from container '${op_app_cnt}' (/var/openproject/assets)..."
        if docker exec "${op_app_cnt}" tar --exclude="*.sock" -czf - -C /var/openproject/assets . > "${assets_dump_file}" 2>/dev/null; then
            if [ -s "${assets_dump_file}" ]; then
                assets_backed_up=true
                echo "      Assets archive created from container: $(du -sh "${assets_dump_file}" | cut -f1)"
            fi
        fi
    fi

    # Method 2: Check host directory path from .env or default /var/openproject/assets
    if [ "${assets_backed_up}" = false ]; then
        local host_opdata=""
        if [ -f "${OPENPROJECT_DIR}/.env" ]; then
            host_opdata=$(grep -E '^OPDATA=' "${OPENPROJECT_DIR}/.env" | cut -d '=' -f2- | tr -d '"' | tr -d "'" || true)
        fi
        [ -z "${host_opdata}" ] && host_opdata="/var/openproject/assets"

        if [ -d "${host_opdata}" ]; then
            echo "    Backing up OpenProject assets from host directory '${host_opdata}'..."
            tar --exclude="*.sock" -czf "${assets_dump_file}" -C "${host_opdata}" .
            assets_backed_up=true
            echo "      Assets archive created from host: $(du -sh "${assets_dump_file}" | cut -f1)"
        fi
    fi

    # Method 3: Check Docker named volume
    if [ "${assets_backed_up}" = false ]; then
        local compose_proj
        compose_proj=$(docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" config 2>/dev/null | grep -m1 '^name:' | awk '{print $2}' || echo "openproject")
        [ -z "${compose_proj}" ] && compose_proj="openproject"

        local opdata_vol=""
        if docker volume inspect "${compose_proj}_opdata" >/dev/null 2>&1; then
            opdata_vol="${compose_proj}_opdata"
        elif docker volume inspect "openproject_opdata" >/dev/null 2>&1; then
            opdata_vol="openproject_opdata"
        else
            local matched
            matched=$(docker volume ls -q | grep "opdata" | head -n 1 || true)
            [ -n "${matched}" ] && opdata_vol="${matched}"
        fi

        if [ -n "${opdata_vol}" ]; then
            echo "    Backing up OpenProject assets volume (${opdata_vol})..."
            docker run --rm \
                -v "${opdata_vol}:/data:ro" \
                -v "${tmp_dir}:/backup" \
                alpine tar -czf "/backup/openproject_assets_${TIMESTAMP}.tar.gz" -C /data .
            assets_backed_up=true
            echo "      Assets archive created from volume: $(du -sh "${assets_dump_file}" | cut -f1)"
        fi
    fi

    if [ "${assets_backed_up}" = false ]; then
        echo "    [-] Warning: Could not locate OpenProject assets (checked running container, host path, and docker volumes)."
    fi

    # 3c. Backup OpenProject Configuration files
    echo "    Backing up OpenProject configuration files..."
    local op_configs=()
    [ -f "${OPENPROJECT_COMPOSE}" ] && op_configs+=("docker-compose.yml")
    [ -f "${OPENPROJECT_DIR}/.env" ] && op_configs+=(".env")
    if [ ${#op_configs[@]} -gt 0 ]; then
        tar -czf "${tmp_dir}/openproject_config_${TIMESTAMP}.tar.gz" -C "${OPENPROJECT_DIR}" "${op_configs[@]}"
    fi

    local archive_name="openproject_backup_${TIMESTAMP}.tar.gz"
    local archive_path="${dest_dir}/${archive_name}"

    tar -czf "${archive_path}" -C "${tmp_dir}" .
    rm -rf "${tmp_dir}"

    local size
    size=$(du -sh "${archive_path}" | cut -f1)
    echo "    Created: ${archive_name} (${size})"

    upload_and_prune_r2 "${dest_dir}" "${archive_name}" "openproject"
    prune_local "${dest_dir}" "openproject"

    SUMMARY_DETAILS+="%0A• *OpenProject:* \`${archive_name}\` (${size})"
}

# ------------------------------------------------------------------------------
# Dispatch Execution
# ------------------------------------------------------------------------------
case "${TARGET}" in
    all)
        run_backup_configs
        run_backup_postgresql
        run_backup_openproject
        ;;
    configs)
        run_backup_configs
        ;;
    postgresql)
        run_backup_postgresql
        ;;
    openproject)
        run_backup_openproject
        ;;
    *)
        echo "Usage: $0 [all|configs|postgresql|openproject]"
        exit 1
        ;;
esac

# Prune main base logs
(cd "${BACKUP_BASE_DIR}" && ls -1t backup_*.log 2>/dev/null | tail -n +$((MAX_BACKUPS + 1)) | while IFS= read -r file; do
    [ -f "${file}" ] && rm -f "${file}"
done)

echo ""
echo "============================================================"
echo " All Requested Backups Completed Successfully!"
echo " Target     : ${TARGET}"
echo " Timestamp  : $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================================"

# Send Telegram notification
send_telegram "✅ *Docker Backup Success!*%0A*Target:* \`${TARGET}\`%0A*Host:* \`$(hostname 2>/dev/null || echo 'server')\`${SUMMARY_DETAILS}%0A*Time:* \`$(date '+%Y-%m-%d %H:%M:%S')\`"

exit 0
