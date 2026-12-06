#!/usr/bin/env bash
set -euo pipefail

LogFilePath="${TMPDIR:-${TEMP:-${TMP:-/tmp}}}/ntfy_script_toggle_log.txt"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=qbt-lib.sh
source "$SCRIPT_DIR/qbt-lib.sh"
require_jq

N=""
I=""
L=""
SendNotification=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -N|--name) N="${2:-}"; shift 2 ;;
    -I|--info-hash|--hash) I="${2:-}"; shift 2 ;;
    -L|--category) L="${2:-}"; shift 2 ;;
    --send-notification|-SendNotification) SendNotification=true; shift ;;
    *) [[ -z "$N" ]] && N="$1"; shift ;;
  esac
done

IncludedCategories=("JAV" "FC2" "Uncategorized" "")

contains_category() {
  local needle="$1" item
  [[ ${#IncludedCategories[@]} -eq 0 ]] && return 0
  for item in "${IncludedCategories[@]}"; do [[ "$item" == "$needle" ]] && return 0; done
  return 1
}

write_log "--- Script Start ---"
write_log "Incoming Name='$N' Hash='$I' Category='$L'"

if [[ -z "$I" ]]; then
  write_log "ERROR: InfoHash is missing. Cannot proceed."
  exit 1
fi

cookie_jar="$(mktemp)"
new_qbit_session "$qbtBaseUrl" "$qbtUsername" "$qbtPassword" "$cookie_jar" >/dev/null || exit 1

if contains_category "$L"; then
  write_log "Category '$L' matched logic. Checking sequential/priority settings..."
  info=""
  for retry in {1..10}; do
    info="$(get_qbit_torrent_info "$qbtBaseUrl" "$I" "$cookie_jar" 2>/dev/null || true)"
    [[ -n "$info" && "$info" != "null" ]] && break
    write_log "Info not found yet. Retrying in 1s ($retry/10)..."
    sleep 1
  done

  if [[ -n "$info" && "$info" != "null" ]]; then
    [[ "$(jq -r '.seq_dl // false' <<<"$info")" != "true" ]] && invoke_qbit_toggle_sequential "$qbtBaseUrl" "$I" "$cookie_jar" || write_log "Sequential download already enabled."
    [[ "$(jq -r '.f_l_piece_prio // false' <<<"$info")" != "true" ]] && invoke_qbit_toggle_first_last "$qbtBaseUrl" "$I" "$cookie_jar" || write_log "First/Last piece priority already enabled."
  else
    write_log "Warning: Could not fetch info for hash $I inside 10 attempts. Skipping toggle."
  fi

  if [[ "$SendNotification" == "true" && -n "$info" && "$info" != "null" ]]; then
    pretty_code="$(get_pretty_code "$N")"
    display_name="${pretty_code:-$N}"
    r18_info="null"
    local_image_file=""

    if [[ "$L" == "JAV" ]]; then
      write_log "Fetching R18 metadata for $display_name..."
      r18_info="$(get_jacket_info_from_r18dev "$N" false 2>/dev/null || printf 'null')"
      if [[ "$r18_info" != "null" && -n "$r18_info" ]]; then
        write_log "R18 metadata fetched successfully"
        dvd_id="$(jq -r '.DVDid // empty' <<<"$r18_info")"
        [[ -n "$dvd_id" ]] && display_name="$dvd_id"
      else
        write_log "R18 fetch failed, notification will be sent without metadata"
        r18_info="null"
      fi
    fi

    title="$display_name added to qBittorrent"
    if [[ "$r18_info" != "null" ]]; then
      body="$(jq -r '
        [
          "",
          (if .TitleEN then "**\(.TitleEN)**" else empty end),
          "",
          (if .Actresses and .Actresses != "" then "Actress: \(.Actresses)" else empty end),
          (if .Studio then "Studio: \(.Studio) (\(.LabelNameEN // ""))" else empty end),
          (if .Runtime then "Runtime: \(.Runtime) minutes" else empty end),
          (if .ReleaseDate then "Release Date: \(.ReleaseDate)" else empty end)
        ] | join("\n")' <<<"$r18_info")"
      jacket_url="$(jq -r '.JacketUrl // empty' <<<"$r18_info")"
      item_cache_dir="$(jq -r '.ItemCacheDir // empty' <<<"$r18_info")"
      if [[ -n "$jacket_url" && -n "$item_cache_dir" ]]; then
        local_image_file="$item_cache_dir/poster.jpg"
        if [[ ! -f "$local_image_file" ]]; then
          write_log "Downloading jacket image to cache..."
          curl -sS --fail -L -o "$local_image_file" "$jacket_url" && write_log "Jacket image cached: $local_image_file" || local_image_file=""
        else
          write_log "Using cached jacket image: $local_image_file"
        fi
      fi
    else
      body=$'Category: '"$L"$'\nSequential download enabled'
    fi

    headers="$(jq -n \
      --arg auth "Bearer $NtfyToken" \
      --arg tags "$(convert_to_ascii_safe "qbittorrent,added,$L")" \
      '{Authorization:$auth, Priority:"default", Markdown:"yes", Tags:$tags}')"
    ntfy_uri="${NtfyBaseUrl%/}/$NtfyTopic"
    write_log "Sending initial notification..."

    if [[ -n "$local_image_file" && -f "$local_image_file" ]]; then
      combined_id="$(jq -r '.CombinedId // "poster"' <<<"$r18_info")"
      headers="$(jq --arg filename "$combined_id.jpg" '.Filename = $filename' <<<"$headers")"
      message_id="$(send_ntfy_notification "$title" "$body" "$ntfy_uri" "$headers" "" "$local_image_file" "" true || true)"
    else
      jacket_url="$(jq -r '.JacketUrl // empty' <<<"$r18_info" 2>/dev/null || true)"
      message_id="$(send_ntfy_notification "$title" "$body" "$ntfy_uri" "$headers" "" "" "$jacket_url" true || true)"
    fi

    if [[ -n "${message_id:-}" ]]; then
      save_notification_id "$I" "$message_id" "$N" "$L" "$r18_info"
      write_log "Notification sent and ID cached for future updates."
    fi
  fi
else
  write_log "Category '$L' is not in IncludedCategories. Skipping toggles."
fi

rm -f -- "$cookie_jar"
write_log "Done."
