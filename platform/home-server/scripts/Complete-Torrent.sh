#!/usr/bin/env bash
set -euo pipefail

TorrentName=""
TorrentSize=""
SavePath=""
InfoHash=""
Category=""
Tags=""
DryRun=false
AttachLocal=false
DnsProxy=false
UpdateNotifications=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --torrent-name|-TorrentName) TorrentName="${2:-}"; shift 2 ;;
    --torrent-size|-TorrentSize) TorrentSize="${2:-}"; shift 2 ;;
    --save-path|-SavePath) SavePath="${2:-}"; shift 2 ;;
    --info-hash|-InfoHash) InfoHash="${2:-}"; shift 2 ;;
    --category|-Category) Category="${2:-}"; shift 2 ;;
    --tags|-Tags) Tags="${2:-}"; shift 2 ;;
    --dry-run|-DryRun) DryRun=true; shift ;;
    --attach-local|-AttachLocal) AttachLocal=true; shift ;;
    --dns-proxy|-DnsProxy) DnsProxy=true; shift ;;
    --update-notifications|-UpdateNotifications) UpdateNotifications=true; shift ;;
    *) shift ;;
  esac
done

DeleteFiles=false
IncludedCategories=("JAV" "FC2")
DeletionCategories=("JAV" "FC2" "KR" "SUKEBEI")
LogFilePath="${TMPDIR:-${TEMP:-${TMP:-/tmp}}}/ntfy_script_finished_log.txt"
CacheDir="${TMPDIR:-${TEMP:-${TMP:-/tmp}}}/r18_cache"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=qbt-lib.sh
source "$SCRIPT_DIR/qbt-lib.sh"
require_jq

contains_value() {
  local needle="$1"; shift
  local item
  for item in "$@"; do [[ "$item" == "$needle" ]] && return 0; done
  return 1
}

if [[ "$DryRun" == "true" ]]; then
  NtfyTopic="$NtfyTestingTopic"
fi

ntfy_uri="${NtfyBaseUrl%/}/$NtfyTopic"
should_notify=false
should_delete=false
[[ ${#IncludedCategories[@]} -eq 0 ]] || contains_value "$Category" "${IncludedCategories[@]}" && should_notify=true
contains_value "$Category" "${DeletionCategories[@]}" && should_delete=true

if [[ "$should_notify" != "true" && "$should_delete" != "true" ]]; then
  write_log "Category '$Category' is ignored (use --dry-run to test logic). Exiting early."
  exit 0
fi

write_log "--- Script Start ---"
write_log "Received Parameters: TorrentName='$TorrentName', TorrentSize='$TorrentSize', SavePath='$SavePath', InfoHash='$InfoHash', Category='$Category', Tags='$Tags'"
[[ "$DryRun" == "true" ]] && write_log "DryRun flag detected. No destructive actions will be taken."

torrent_name="${TorrentName#hhd800.com@}"
cookie_jar="$(mktemp)"
session_ok=false
if new_qbit_session "$qbtBaseUrl" "$qbtUsername" "$qbtPassword" "$cookie_jar" >/dev/null; then
  session_ok=true
fi

magnet="magnet:?xt=urn:btih:$InfoHash"
if [[ "$session_ok" == "true" ]]; then
  t_info="$(get_qbit_torrent_info "$qbtBaseUrl" "$InfoHash" "$cookie_jar" 2>/dev/null || true)"
  fetched_magnet="$(jq -r '.magnet_uri // empty' <<<"${t_info:-null}" 2>/dev/null || true)"
  if [[ -n "$fetched_magnet" ]]; then
    magnet="$fetched_magnet"
    write_log "Successfully fetched magnet URI from qBittorrent."
  else
    write_log "Warning: Could not retrieve magnet URI from API response. Using fallback."
  fi
fi

sukebei_url="https://sukebei.nyaa.si/?f=0&c=0_0&q=$InfoHash"

if [[ "$should_notify" == "true" ]]; then
  message_id=""
  r18_info="null"
  pretty_code="$(get_pretty_code "$torrent_name")"
  initial_display_name="${pretty_code:-$torrent_name}"
  cache_data="$(get_cached_notification_id "$InfoHash" 2>/dev/null || true)"

  if [[ -n "$cache_data" ]]; then
    write_log "Found cached notification ID from Toggle-Sequential. Will update existing notification."
    message_id="$(jq -r '.messageId // empty' <<<"$cache_data")"
    r18_info="$(jq -c '.r18Info // null' <<<"$cache_data")"
    [[ -z "$r18_info" ]] && r18_info="null"
  elif [[ "$UpdateNotifications" == "true" ]]; then
    initial_headers="$(jq -n \
      --arg auth "Bearer $NtfyToken" \
      --arg tags "$(convert_to_ascii_safe "qbittorrent,processing,$Category")" \
      '{Authorization:$auth, Priority:"default", Markdown:"yes", Tags:$tags}')"
    write_log "Sending initial notification..."
    message_id="$(send_ntfy_notification "Processing: $initial_display_name" "Torrent completed. Fetching metadata..." "$ntfy_uri" "$initial_headers" "" "" "" true || true)"
  fi

  if [[ "$Category" == "JAV" && "$r18_info" == "null" ]]; then
    write_log "No cached R18 data, fetching from API..."
    r18_info="$(get_jacket_info_from_r18dev "$torrent_name" "$DnsProxy" 2>/dev/null || printf 'null')"
  fi

  dvd_id="$(jq -r '.DVDid // empty' <<<"$r18_info" 2>/dev/null || true)"
  display_name="${dvd_id:-${pretty_code:-$torrent_name}}"
  notification_title="$display_name has finished downloading"

  if [[ "$r18_info" != "null" && -n "$r18_info" ]]; then
    message_body="$(jq -r --arg sukebei "$sukebei_url" --arg magnet "$magnet" '
      [
        (if .TitleEN then "**\(.TitleEN)**" else empty end),
        "",
        (if .Actresses and .Actresses != "" then "Actress: \(.Actresses)" else empty end),
        (if .Studio then "Studio: \(.Studio) (\(.LabelNameEN // ""))" else empty end),
        (if .Runtime then "Runtime: \(.Runtime) minutes" else empty end),
        (if .ReleaseDate then "Release Date: \(.ReleaseDate)" else empty end),
        "",
        "[Open Sukebei](\($sukebei))",
        "[Open magnet link](\($magnet))"
      ] | join("\n")' <<<"$r18_info")"
  elif [[ "$Category" != "JAV" && "$Category" != "FC2" ]]; then
    size_text="$(convert_size "${TorrentSize:-0}")"
    message_body="$(printf 'Category: %s\nTags: %s\nSize: %s\n[Open magnet link](%s)' "$Category" "$Tags" "$size_text" "$magnet")"
  else
    message_body="[Open magnet link]($magnet)"
  fi

  headers="$(jq -n \
    --arg auth "Bearer $NtfyToken" \
    --arg tags "$(convert_to_ascii_safe "qbittorrent,finished,$Category")" \
    '{Authorization:$auth, Priority:"high", Markdown:"yes", Tags:$tags}')"
  if [[ "$Category" == "JAV" ]]; then
    search_key="$(urlencode "$display_name")"
    headers="$(jq --arg actions "$(convert_to_ascii_safe "view, Open Web, https://www.javlibrary.com/en/vl_searchbyid.php?keyword=$search_key")" '.Actions = $actions' <<<"$headers")"
  elif [[ "$Category" == "FC2" ]]; then
    search_key="$(urlencode "$display_name")"
    headers="$(jq --arg actions "$(convert_to_ascii_safe "view, Open Web, https://sukebei.nyaa.si/?f=0&c=0_0&q=$search_key")" '.Actions = $actions' <<<"$headers")"
  fi

  fallback_uri="${NtfyFallbackBaseUrl%/}/$NtfyFallbackTopic"
  fallback_headers="$(jq -n --arg auth "Bearer $NtfyFallbackToken" '{Authorization:$auth}')"
  jacket_url="$(jq -r '.JacketUrl // empty' <<<"$r18_info" 2>/dev/null || true)"
  item_cache_dir="$(jq -r '.ItemCacheDir // empty' <<<"$r18_info" 2>/dev/null || true)"
  local_image_file=""

  if [[ "$AttachLocal" == "true" && -n "$jacket_url" && -n "$item_cache_dir" ]]; then
    local_image_file="$item_cache_dir/poster.jpg"
    if [[ ! -f "$local_image_file" ]]; then
      write_log "Downloading image from $jacket_url to $local_image_file..."
      if [[ "$DnsProxy" == "true" ]]; then
        curl -sS --fail --doh-url "https://unfiltered.adguard-dns.com/dns-query" -L -o "$local_image_file" "$jacket_url" || local_image_file=""
      else
        curl -sS --fail -L -o "$local_image_file" "$jacket_url" || local_image_file=""
      fi
    else
      write_log "Using cached image: $local_image_file"
    fi
  fi

  if [[ -n "$local_image_file" && -f "$local_image_file" ]]; then
    combined_id="$(jq -r '.CombinedId // "poster"' <<<"$r18_info")"
    headers="$(jq --arg filename "$combined_id.jpg" '.Filename = $filename' <<<"$headers")"
    send_ntfy_notification "$notification_title" "$message_body" "$ntfy_uri" "$headers" "$message_id" "$local_image_file" "" false "$fallback_uri" "$fallback_headers" >/dev/null || true
  else
    send_ntfy_notification "$notification_title" "$message_body" "$ntfy_uri" "$headers" "$message_id" "" "$jacket_url" false "$fallback_uri" "$fallback_headers" >/dev/null || true
  fi

  [[ -n "$cache_data" ]] && remove_notification_cache "$InfoHash"
fi

if [[ "$should_delete" == "true" ]]; then
  if [[ "$DryRun" == "true" ]]; then
    write_log "DRY RUN: Would have deleted torrent with hash $InfoHash (Category: $Category)."
  else
    write_log "Category '$Category' matched for deletion. Initiating removal process."
    if [[ "$session_ok" != "true" ]]; then
      new_qbit_session "$qbtBaseUrl" "$qbtUsername" "$qbtPassword" "$cookie_jar" >/dev/null && session_ok=true
    fi
    remove_qbit_torrent "$InfoHash" "$qbtBaseUrl" "$cookie_jar" "$DeleteFiles" && write_log "Removal process completed successfully." || write_log "Removal process FAILED."
  fi
fi

rm -f -- "$cookie_jar"
write_log "--- Script End ---"
