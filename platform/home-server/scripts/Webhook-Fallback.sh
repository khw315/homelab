#!/usr/bin/env bash
set -euo pipefail

Event=""
Name=""
InfoHash=""
Category=""
Size=""
SavePath=""
Tags=""
apiUrl="${apiUrl:-http://localhost:8001/api/torrent}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --event|-Event) Event="${2:-}"; shift 2 ;;
    --name|-Name) Name="${2:-}"; shift 2 ;;
    --info-hash|-InfoHash|--hash) InfoHash="${2:-}"; shift 2 ;;
    --category|-Category) Category="${2:-}"; shift 2 ;;
    --size|-Size) Size="${2:-}"; shift 2 ;;
    --save-path|-SavePath) SavePath="${2:-}"; shift 2 ;;
    --tags|-Tags) Tags="${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done

if [[ -z "$Event" || -z "$Name" || -z "$InfoHash" ]]; then
  echo "Usage: $0 --event Added|Completed --name NAME --info-hash HASH [--category CATEGORY]" >&2
  exit 2
fi

post_form() {
  local endpoint="$1"; shift
  curl -sS --fail -X POST "$apiUrl/$endpoint" "$@" >/dev/null
}

case "$Event" in
  Added)
    if post_form "added" -F "name=$Name" -F "hash=$InfoHash" -F "category=$Category"; then
      echo "Successfully sent 'Added' event to API."
    else
      echo "API is down or returned an error. Falling back to local script..." >&2
      "$SCRIPT_DIR/Toggle-Sequential.sh" --name "$Name" --info-hash "$InfoHash" --category "$Category" --send-notification
    fi
    ;;
  Completed)
    if post_form "completed" -F "name=$Name" -F "hash=$InfoHash" -F "category=$Category" -F "size=$Size" -F "save_path=$SavePath" -F "tags=$Tags"; then
      echo "Successfully sent 'Completed' event to API."
    else
      echo "API is down or returned an error. Falling back to local script..." >&2
      "$SCRIPT_DIR/Complete-Torrent.sh" --torrent-name "$Name" --torrent-size "$Size" --save-path "$SavePath" --info-hash "$InfoHash" --category "$Category" --tags "$Tags" --attach-local
    fi
    ;;
  *)
    echo "Invalid event '$Event'. Expected Added or Completed." >&2
    exit 2
    ;;
esac
