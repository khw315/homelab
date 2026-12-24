#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="/var/backups/crowdsec"
SRC_DB="/var/lib/crowdsec/data/crowdsec.db"
RETENTION_DAYS=7
TS="$(date +%Y%m%d-%H%M%S)"
TMP_DB="${BACKUP_DIR}/crowdsec-${TS}.db"
DEST_GZ="${TMP_DB}.gz"

install -d -m 0700 -o root -g root "${BACKUP_DIR}"
[ -f "${SRC_DB}" ] || { echo "ERROR: ${SRC_DB} not found" >&2; exit 1; }

sqlite3 "${SRC_DB}" "VACUUM INTO '${TMP_DB}';"
gzip -9 "${TMP_DB}"
chmod 0600 "${DEST_GZ}"
find "${BACKUP_DIR}" -maxdepth 1 -name "crowdsec-*.db.gz" -type f -mtime +"${RETENTION_DAYS}" -delete

SIZE="$(du -h "${DEST_GZ}" | awk "{print \$1}")"
logger -t crowdsec-db-backup "Backed up CrowdSec SQLite DB to ${DEST_GZ} (${SIZE})"
echo "BACKUP_OK: ${DEST_GZ} (${SIZE})"
