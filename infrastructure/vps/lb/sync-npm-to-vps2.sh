#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="/home/<USER>/npm"
DST_HOST="<USER>@10.60.0.7"
DST_PORT="<SSH_PORT>"
SSH_KEY="/home/<USER>/.priv_key.pem"
SSH_OPTS=(-o BatchMode=yes -o StrictHostKeyChecking=accept-new -p "${DST_PORT}" -i "${SSH_KEY}")
TMP_STAGE="/tmp/npm-sync-stage"

rm -rf "${TMP_STAGE}"
mkdir -p "${TMP_STAGE}/data"

python3 - "${SRC_DIR}/data/database.sqlite" "${TMP_STAGE}/data/database.sqlite" <<'PY'
import sqlite3, sys
src = sqlite3.connect(sys.argv[1])
dst = sqlite3.connect(sys.argv[2])
src.backup(dst)
dst.close()
src.close()
PY

python3 - "${TMP_STAGE}/data/database.sqlite" <<'PY'
import sqlite3, sys
conn = sqlite3.connect(sys.argv[1])
cur = conn.cursor()
cur.execute("UPDATE proxy_host SET forward_host = '10.61.0.2' WHERE forward_host = '10.60.0.2'")
cur.execute("UPDATE proxy_host SET enabled = 0 WHERE forward_host IN ('roundcube', 'mailserver-mta-sts', 'adguardhome')")
conn.commit()
conn.close()
PY

ssh "${SSH_OPTS[@]}" "${DST_HOST}" 'mkdir -p /home/<USER>/npm/data/logs /home/<USER>/npm/letsencrypt && docker network create proxy 2>/dev/null || true'
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "${SRC_DIR}/docker-compose.yml" "${DST_HOST}:/home/<USER>/npm/docker-compose.yml"
rsync -az --delete -e "ssh ${SSH_OPTS[*]}" "${SRC_DIR}/letsencrypt/" "${DST_HOST}:/home/<USER>/npm/letsencrypt/"
rsync -az --delete --exclude 'logs/' --exclude 'database.sqlite*' -e "ssh ${SSH_OPTS[*]}" "${SRC_DIR}/data/" "${DST_HOST}:/home/<USER>/npm/data/"
rsync -az -e "ssh ${SSH_OPTS[*]}" "${TMP_STAGE}/data/database.sqlite" "${DST_HOST}:/home/<USER>/npm/data/database.sqlite"
rm -rf "${TMP_STAGE}"

ssh "${SSH_OPTS[@]}" "${DST_HOST}" 'bash -s' <<'INNER_EOF'
set -e
cd /home/<USER>/npm
for f in data/nginx/proxy_host/*.conf; do
  [ -f "$f" ] || continue
  if grep -qE 'set \$server\s+"(roundcube|mailserver-mta-sts|adguardhome)"' "$f"; then
    rm -f "$f"
  else
    sed -i 's|10\.60\.0\.2|10.61.0.2|g' "$f"
  fi
done
sudo chown -R 1000:1000 /home/<USER>/npm/data /home/<USER>/npm/letsencrypt
docker compose up -d
sleep 3
docker exec -u 1000 npm nginx -t
docker exec npm nginx -s reload 2>/dev/null || docker compose restart app
INNER_EOF
