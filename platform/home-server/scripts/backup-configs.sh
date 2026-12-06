#!/usr/bin/env bash

# ==============================================================================
# CONFIGURATION BACKUP SCRIPT (GIT & CLOUDFLARE R2)
# ==============================================================================
# This script:
# 1. Commits and pushes any local config changes on the server to the Git repo.
# 2. Creates a tarball backup of the configs.
# 3. Uploads the backup to Cloudflare R2 using rclone.
# 4. Prunes both local and remote R2 backups to retain only the 3 latest copies.
# ==============================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# Configurable paths
DOCKER_DIR="/srv/homelab/docker"
CONFIGS_DIR="${DOCKER_DIR}/configs"
BACKUP_DIR="/srv/homelab/backups"
RCLONE_REMOTE="r2:configs-backup" # Configure this remote in rclone

# Make sure backup directory exists
mkdir -p "${BACKUP_DIR}"

echo "=== [$(date '+%Y-%m-%d %H:%M:%S')] Starting Config Backup ==="

# ------------------------------------------------------------------------------
# 2. Create Compressed Backup Tarball
# ------------------------------------------------------------------------------
cd "${DOCKER_DIR}"
TIMESTAMP_FILE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILENAME="configs_backup_${TIMESTAMP_FILE}.tar.gz"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_FILENAME}"

echo "Creating backup tarball: ${BACKUP_PATH}..."
# Compress configs folder, dereferencing symlinks if any, and ignoring socket files
tar --exclude="*.sock" -czf "${BACKUP_PATH}" -C "${DOCKER_DIR}" configs

# ------------------------------------------------------------------------------
# 3. Upload to Cloudflare R2 via Rclone
# ------------------------------------------------------------------------------
echo "Uploading backup to Cloudflare R2..."
rclone copy "${BACKUP_PATH}" "${RCLONE_REMOTE}/"

# ----------------------------------------------------------------------
# 4. Prune Old Backups (Retain only the 3 most recent)
# ----------------------------------------------------------------------

echo "Pruning old backups from Cloudflare R2..."

# Get only matching backup files, sort newest first, skip first 3, delete rest
rclone lsf "${RCLONE_REMOTE}/" --files-only | \
grep '^configs_backup_.*\.tar\.gz$' | \
sort -r | \
awk 'NR>3' | \
while read -r file_to_delete; do
    if [ -n "$file_to_delete" ]; then
        echo "Deleting old R2 backup: ${file_to_delete}"
        rclone deletefile "${RCLONE_REMOTE}/${file_to_delete}"
    fi
done

echo "Pruning old local backups..."

ls -t "${BACKUP_DIR}"/configs_backup_*.tar.gz 2>/dev/null | \
awk 'NR>3' | \
while read -r file_to_delete; do
    if [ -n "$file_to_delete" ]; then
        echo "Deleting old local backup: ${file_to_delete}"
        rm -f "$file_to_delete"
    fi
done
