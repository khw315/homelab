#!/usr/bin/env bash

# ==============================================================================
# Unified Restore Script for Docker Server Stack & OpenProject
# ==============================================================================
# Features:
#   1. Restores Docker Application Configurations (from backups/configs/)
#   2. Restores PostgreSQL Database Cluster or Single DB (from backups/postgresql/)
#   3. Restores OpenProject Database & Assets (/var/openproject/assets)
#   4. Direct Cloudflare R2 / S3 download support (s3://...)
#   5. Auto-detects archive type & contents automatically
#
# Usage Examples:
#   1. Restore Configurations:
#      ./restore.sh ./backups/configs/configs_backup_YYYYMMDD_HHMMSS.tar.gz
#      ./restore.sh s3://backup/backups/configs/configs_backup_YYYYMMDD_HHMMSS.tar.gz
#
#   2. Restore PostgreSQL (Full Cluster):
#      ./restore.sh ./backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz
#      ./restore.sh s3://backup/backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz
#
#   3. Restore PostgreSQL (Specific Single Database):
#      ./restore.sh ./backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz gitea
#      ./restore.sh ./backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz dockhand
#
#   4. Restore OpenProject (Database + Assets / Attachments):
#      ./restore.sh ./backups/openproject/openproject_backup_YYYYMMDD_HHMMSS.tar.gz
#      ./restore.sh s3://backup/backups/openproject/openproject_backup_YYYYMMDD_HHMMSS.tar.gz
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_INPUT="${1:-}"
EXTRA_PARAM="${2:-}"

if [ -z "${BACKUP_INPUT}" ]; then
    echo "============================================================"
    echo " Docker Server Stack & OpenProject Restore Utility"
    echo "============================================================"
    echo "Usage: $0 <path_to_backup_archive.tar.gz | s3://...> [specific_database_name]"
    echo ""
    echo "Examples:"
    echo "  • Restore Configs:"
    echo "      $0 ./backups/configs/configs_backup_20260829_120000.tar.gz"
    echo ""
    echo "  • Restore PostgreSQL (All Databases):"
    echo "      $0 ./backups/postgresql/postgresql_backup_20260829_120000.tar.gz"
    echo ""
    echo "  • Restore Single Database (e.g. 'gitea' or 'dockhand'):"
    echo "      $0 ./backups/postgresql/postgresql_backup_20260829_120000.tar.gz dockhand"
    echo ""
    echo "  • Restore OpenProject (DB + Assets):"
    echo "      $0 ./backups/openproject/openproject_backup_20260829_120000.tar.gz"
    echo ""
    echo "  • Restore directly from Cloudflare R2:"
    echo "      $0 s3://backup/backups/openproject/openproject_backup_20260829_120000.tar.gz"
    echo "============================================================"
    exit 1
fi

# ------------------------------------------------------------------------------
# Hardcoded Credentials & Configuration
# ------------------------------------------------------------------------------
POSTGRES_CONTAINER="postgresql"
POSTGRES_USER="postgres"
POSTGRES_PASSWORD=changeme

OPENPROJECT_DIR="${SCRIPT_DIR}/openproject"
OPENPROJECT_COMPOSE="${OPENPROJECT_DIR}/docker-compose.yml"
OPENPROJECT_DB_USER="postgres"
OPENPROJECT_DB_PASSWORD=changeme
OPENPROJECT_DB_NAME="openproject"

# Cloudflare R2 Settings
R2_ACCESS_KEY_ID=changeme
R2_SECRET_ACCESS_KEY="changeme"
R2_ENDPOINT="https://<CF_ACCOUNT_ID>.r2.cloudflarestorage.com"
R2_REGION="auto"

if [ -n "${R2_ENDPOINT}" ]; then
    if [[ "${R2_ENDPOINT}" =~ ^// ]]; then
        R2_ENDPOINT="https:${R2_ENDPOINT}"
    elif [[ ! "${R2_ENDPOINT}" =~ ^https?:// ]]; then
        R2_ENDPOINT="https://${R2_ENDPOINT}"
    fi
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# ------------------------------------------------------------------------------
# Download / Locate Backup Archive
# ------------------------------------------------------------------------------
if [[ "${BACKUP_INPUT}" =~ ^s3:// ]]; then
    echo "[*] Downloading backup from Cloudflare R2: ${BACKUP_INPUT}..."
    LOCAL_DOWNLOAD="${TMP_DIR}/downloaded_backup.tar.gz"

    docker run --rm \
        -e AWS_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
        -e AWS_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
        -e AWS_DEFAULT_REGION="${R2_REGION}" \
        -v "${TMP_DIR}:/aws_restore" \
        amazon/aws-cli \
        --endpoint-url "${R2_ENDPOINT}" \
        s3 cp "${BACKUP_INPUT}" "/aws_restore/downloaded_backup.tar.gz"

    BACKUP_ARCHIVE="${LOCAL_DOWNLOAD}"
else
    BACKUP_ARCHIVE="${BACKUP_INPUT}"
fi

if [ ! -f "${BACKUP_ARCHIVE}" ]; then
    echo "[!] Error: Backup archive not found: ${BACKUP_ARCHIVE}"
    exit 1
fi

echo "============================================================"
echo " Starting Restore Operation"
echo " Archive : ${BACKUP_ARCHIVE}"
[ -n "${EXTRA_PARAM}" ] && echo " Param   : ${EXTRA_PARAM}"
echo "============================================================"

# Extract backup archive
EXTRACT_DIR="${TMP_DIR}/extracted"
mkdir -p "${EXTRACT_DIR}"
echo "[*] Extracting archive..."
tar -xzf "${BACKUP_ARCHIVE}" -C "${EXTRACT_DIR}"

# ------------------------------------------------------------------------------
# Component Restoration Logic
# ------------------------------------------------------------------------------

restore_configs() {
    local src="$1"
    echo ""
    echo "--- Restoring Configurations & Compose Files ---"

    if [ -d "${SCRIPT_DIR}/configs" ]; then
        local safety_bak="${SCRIPT_DIR}/configs.bak.$(date +'%Y%m%d_%H%M%S')"
        echo "    Backing up existing configs to: $(basename "${safety_bak}")..."
        cp -r "${SCRIPT_DIR}/configs" "${safety_bak}"
    fi

    # Check for configs_dir.tar.gz or raw configs directory
    local configs_tar
    configs_tar=$(find "${src}" -name "configs_dir*.tar.gz" | head -n 1)
    if [ -n "${configs_tar}" ] && [ -f "${configs_tar}" ]; then
        echo "    Extracting configs/ directory..."
        tar -xzf "${configs_tar}" -C "${SCRIPT_DIR}"
    elif [ -d "${src}/configs" ]; then
        echo "    Copying configs/ directory..."
        cp -r "${src}/configs" "${SCRIPT_DIR}/"
    fi

    # Check for compose_manifests.tar.gz
    local manifests_tar
    manifests_tar=$(find "${src}" -name "compose_manifests*.tar.gz" | head -n 1)
    if [ -n "${manifests_tar}" ] && [ -f "${manifests_tar}" ]; then
        echo "    Extracting compose manifests & root .env..."
        tar -xzf "${manifests_tar}" -C "${SCRIPT_DIR}"
    fi

    echo "    Configurations restore completed successfully."
}

restore_postgresql() {
    local src="$1"
    local specific_db="$2"
    echo ""
    echo "--- Restoring PostgreSQL Database ---"

    if ! docker ps --format '{{.Names}}' | grep -Eq "^${POSTGRES_CONTAINER}\$"; then
        echo "    [!] Error: PostgreSQL container '${POSTGRES_CONTAINER}' is not running!"
        exit 1
    fi

    if [ -n "${specific_db}" ] && [ "${specific_db}" != "all" ] && [ "${specific_db}" != "postgresql" ]; then
        # Restore specific database
        local db_file
        db_file=$(find "${src}" -name "${specific_db}_*.sql.gz" 2>/dev/null | head -n 1)
        if [ -n "${db_file}" ] && [ -f "${db_file}" ]; then
            echo "    Restoring single database '${specific_db}'..."
            gunzip -c "${db_file}" | docker exec -e PGPASSWORD="${POSTGRES_PASSWORD}" -i "${POSTGRES_CONTAINER}" \
                psql -U "${POSTGRES_USER}" -d "${specific_db}"
            echo "    Single database '${specific_db}' restored successfully."
        else
            echo "    [!] Error: Database dump file for '${specific_db}' not found in archive."
            exit 1
        fi
    else
        # Full cluster dump
        local full_dump
        full_dump=$(find "${src}" -name "all_databases_*.sql.gz" | head -n 1)
        if [ -n "${full_dump}" ] && [ -f "${full_dump}" ]; then
            echo "    Restoring full PostgreSQL cluster (all databases)..."
            gunzip -c "${full_dump}" | docker exec -e PGPASSWORD="${POSTGRES_PASSWORD}" -i "${POSTGRES_CONTAINER}" \
                psql -U "${POSTGRES_USER}" -d postgres
            echo "    Full cluster restore completed successfully."
        else
            echo "    [!] Error: Full cluster dump (all_databases_*.sql.gz) not found in archive."
            exit 1
        fi
    fi
}

restore_openproject() {
    local src="$1"
    echo ""
    echo "--- Restoring OpenProject Stack ---"

    local db_dump
    db_dump=$(find "${src}" -name "openproject_db_*.sql.gz" | head -n 1)

    local assets_dump
    assets_dump=$(find "${src}" -name "openproject_assets_*.tar.gz" | head -n 1)

    local config_dump
    config_dump=$(find "${src}" -name "openproject_config_*.tar.gz" | head -n 1)

    # 1. Restore Configs
    if [ -n "${config_dump}" ] && [ -f "${config_dump}" ]; then
        echo "    Restoring OpenProject configuration files..."
        mkdir -p "${OPENPROJECT_DIR}"
        tar -xzf "${config_dump}" -C "${OPENPROJECT_DIR}"
    fi

    # 2. Restore Database
    if [ -n "${db_dump}" ] && [ -f "${db_dump}" ]; then
        echo "    Restoring OpenProject PostgreSQL Database..."
        if docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" ps db 2>/dev/null | grep -q "db"; then
            gunzip -c "${db_dump}" | docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" exec -e PGPASSWORD="${OPENPROJECT_DB_PASSWORD}" -T db \
                psql -U "${OPENPROJECT_DB_USER}" -d "${OPENPROJECT_DB_NAME}"
        elif docker ps --format '{{.Names}}' | grep -Eq "openproject[-_]db|openproject_db_1"; then
            local op_db_cnt
            op_db_cnt=$(docker ps --format '{{.Names}}' | grep -E "openproject[-_]db|openproject_db_1" | head -n 1)
            gunzip -c "${db_dump}" | docker exec -e PGPASSWORD="${OPENPROJECT_DB_PASSWORD}" -i "${op_db_cnt}" \
                psql -U "${OPENPROJECT_DB_USER}" -d "${OPENPROJECT_DB_NAME}"
        else
            echo "    [!] Warning: OpenProject db container is not running. Skipping DB restore."
        fi
        echo "    OpenProject database restore completed."
    fi

    # 3. Restore Assets (/var/openproject/assets & opdata volume/path)
    if [ -n "${assets_dump}" ] && [ -f "${assets_dump}" ]; then
        local assets_restored=false

        # Method 1: Check host OPDATA directory from .env
        local host_opdata=""
        if [ -f "${OPENPROJECT_DIR}/.env" ]; then
            host_opdata=$(grep -E '^OPDATA=' "${OPENPROJECT_DIR}/.env" | cut -d '=' -f2- | tr -d '"' | tr -d "'" || true)
        fi
        [ -z "${host_opdata}" ] && host_opdata="/var/openproject/assets"

        if [ -d "${host_opdata}" ]; then
            echo "    Restoring OpenProject assets to host directory '${host_opdata}'..."
            tar -xzf "${assets_dump}" -C "${host_opdata}"
            assets_restored=true
            echo "    OpenProject assets restored to host directory."
        fi

        # Method 2: Check docker named volume
        if [ "${assets_restored}" = false ]; then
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
                echo "    Restoring OpenProject assets to volume '${opdata_vol}'..."
                docker run --rm \
                    -v "${opdata_vol}:/data" \
                    -v "$(dirname "${assets_dump}"):/backup" \
                    alpine sh -c "rm -rf /data/* && tar -xzf /backup/$(basename "${assets_dump}") -C /data"
                assets_restored=true
                echo "    OpenProject assets restored to volume."
            fi
        fi

        # Method 3: Direct restore into running container
        if [ "${assets_restored}" = false ]; then
            local op_app_cnt
            op_app_cnt=$(docker ps --format '{{.Names}}' | grep -E "openproject[-_](web|worker|cron)" | head -n 1 || true)
            if [ -n "${op_app_cnt}" ]; then
                echo "    Restoring OpenProject assets into container '${op_app_cnt}' (/var/openproject/assets)..."
                docker exec -i "${op_app_cnt}" sh -c "tar -xzf - -C /var/openproject/assets" < "${assets_dump}"
                assets_restored=true
                echo "    OpenProject assets restored into container."
            fi
        fi

        if [ "${assets_restored}" = false ]; then
            echo "    [-] Warning: Could not find target destination to restore OpenProject assets."
        fi
    fi

    # 4. Restart OpenProject
    if [ -f "${OPENPROJECT_COMPOSE}" ]; then
        echo "    Restarting OpenProject services..."
        docker compose -f "${OPENPROJECT_COMPOSE}" --project-directory "${OPENPROJECT_DIR}" restart web worker cron seeder 2>/dev/null || true
    fi
}

# ------------------------------------------------------------------------------
# Auto-detect Archive Content Type
# ------------------------------------------------------------------------------
IS_CONFIGS=false
IS_POSTGRESQL=false
IS_OPENPROJECT=false

# Check by filename first
ARCHIVE_BASE=$(basename "${BACKUP_ARCHIVE}")
if [[ "${ARCHIVE_BASE}" =~ configs_backup ]]; then
    IS_CONFIGS=true
elif [[ "${ARCHIVE_BASE}" =~ postgresql_backup ]]; then
    IS_POSTGRESQL=true
elif [[ "${ARCHIVE_BASE}" =~ openproject_backup ]]; then
    IS_OPENPROJECT=true
fi

# Fallback: check by extracted contents
if [ "${IS_CONFIGS}" = false ] && [ "${IS_POSTGRESQL}" = false ] && [ "${IS_OPENPROJECT}" = false ]; then
    if find "${EXTRACT_DIR}" -name "configs_dir*.tar.gz" -o -name "compose_manifests*.tar.gz" -o -d "${EXTRACT_DIR}/configs" | grep -q "."; then
        IS_CONFIGS=true
    fi
    if find "${EXTRACT_DIR}" -name "all_databases_*.sql.gz" -o -name "compose.postgresql.yml" | grep -q "."; then
        IS_POSTGRESQL=true
    fi
    if find "${EXTRACT_DIR}" -name "openproject_db_*.sql.gz" -o -name "openproject_assets_*.tar.gz" | grep -q "."; then
        IS_OPENPROJECT=true
    fi
fi

# Execute matched restore
if [ "${IS_CONFIGS}" = true ]; then
    restore_configs "${EXTRACT_DIR}"
fi
if [ "${IS_POSTGRESQL}" = true ]; then
    restore_postgresql "${EXTRACT_DIR}" "${EXTRA_PARAM}"
fi
if [ "${IS_OPENPROJECT}" = true ]; then
    restore_openproject "${EXTRACT_DIR}"
fi

echo ""
echo "============================================================"
echo " Restore Operation Completed Successfully!"
echo " Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================================"

exit 0
