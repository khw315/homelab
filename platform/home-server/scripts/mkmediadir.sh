#!/usr/bin/env bash
# Bootstrap media directories with SGID (2775) and default POSIX ACL inheritance
# so all Arr, downloader, and media containers share write access cleanly across disks.
set -euo pipefail

TARGET_USER="${TARGET_USER:-homelab}"
TARGET_GROUP="${TARGET_GROUP:-mediashare}"

if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <dir_path_1> [dir_path_2 ...]"
    exit 1
fi

for TARGET_DIR in "$@"; do
    mkdir -p "$TARGET_DIR"
    chown "$TARGET_USER:$TARGET_GROUP" "$TARGET_DIR"
    chmod 2775 "$TARGET_DIR"
    setfacl -m "g:$TARGET_GROUP:rwx" "$TARGET_DIR"
    setfacl -d -m "g:$TARGET_GROUP:rwx" "$TARGET_DIR"
    echo "Created media directory: $TARGET_DIR (2775 + ACL $TARGET_GROUP)"
done
