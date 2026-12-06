#!/usr/bin/env bash
# Shared library for qBittorrent notification and management scripts.

set -o pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

: "${NtfyBaseUrl:=http://localhost:8015/}"
: "${NtfyToken:=changeme}"
: "${NtfyTopic:=homelab}"
: "${NtfyTestingTopic:=testing}"
: "${NtfyFallbackTopic:=homelab-fallback}"
: "${NtfyFallbackBaseUrl:=https://ntfy.sh/}"
: "${NtfyFallbackToken:=changeme}"
: "${r18ApiUrl:=http://localhost:8000}"

: "${qbtHost:=localhost}"
: "${qbtPort:=8888}"
: "${qbtUseHttps:=false}"
: "${qbtUsername:=admin}"
: "${qbtPassword:=changeme}"
if [[ -z "${protocol:-}" ]]; then
  [[ "$qbtUseHttps" == "true" ]] && protocol="https" || protocol="http"
fi
: "${qbtBaseUrl:=${protocol}://${qbtHost}:${qbtPort}}"
: "${SharedUserAgent:=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36}"

require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "jq is required for these scripts. Install jq and retry." >&2
    return 1
  fi
}

urlencode() {
  jq -rn --arg v "${1:-}" '$v|@uri'
}

json_string() {
  jq -Rn --arg v "${1:-}" '$v'
}

temp_root() {
  printf '%s' "${TMPDIR:-${TEMP:-${TMP:-/tmp}}}"
}

write_log() {
  local log_message="$1"
  local timestamp full_message dir
  timestamp="$(date '+%Y-%m-%d %H:%M:%S:%3N')"
  full_message="[$timestamp] $log_message"
  echo "$full_message"

  if [[ -n "${LogFilePath:-}" ]]; then
    dir="$(dirname -- "$LogFilePath")"
    mkdir -p -- "$dir" 2>/dev/null || true
    printf '%s\n' "$full_message" >>"$LogFilePath" 2>/dev/null || true
  fi
}

convert_to_ascii_safe() {
  local value="${1:-}"
  if [[ -z "$value" ]]; then
    printf ''
    return
  fi
  printf '%s' "$value" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr -cd '\000-\177' || printf '%s' "$value"
}

get_pretty_code() {
  local name="$1"
  perl -Mfeature=say -e '
    my $name = shift;
    if ($name =~ /\bFC2[-_ ]?PPV[-_ ]?(\d{4,7})\b/i) {
      say "FC2-PPV-$1";
      exit;
    }
    my %bad = map { $_ => 1 } qw(HD FHD UHD HEVC H265 H264 AVC MP4 MKV JAV SUB UNCEN UNCENSORED CHS CHT KOR JP ENG WEB DVDRIP BD BDRIP BR P1080 P2160 P720 P480 RARBG WWW COM);
    my ($best_l, $best_d, $best_score);
    while ($name =~ /\b([A-Z]{2,10})[-_ ]?(\d{2,6})(?!\d)(?:[a-z]*\b)?/ig) {
      my ($l, $d) = (uc($1), $2);
      next if $bad{$l};
      my $score = length($d) * 10 + length($l);
      if (!defined($best_score) || $score > $best_score) {
        ($best_l, $best_d, $best_score) = ($l, $d, $score);
      }
    }
    say "$best_l-$best_d" if defined $best_score;
  ' "$name"
}

get_combined_from_name() {
  local name="$1" pretty
  write_log "Extracting code from torrent name: '$name'" >&2
  pretty="$(get_pretty_code "$name")"
  if [[ -z "$pretty" ]]; then
    write_log "No code found in name." >&2
    return 1
  fi
  if [[ "$pretty" =~ ^[Ff][Cc]2-[Pp][Pp][Vv]-([0-9]+)$ ]]; then
    printf 'fc2ppv%s' "${BASH_REMATCH[1]}"
  else
    printf '%s' "$pretty" | tr '[:upper:]' '[:lower:]' | tr -d '-_ '
  fi
}

repair_jacket_url_ps_to_pl() {
  local url="${1:-}"
  [[ -z "$url" ]] && printf '' && return
  perl -MURI -e '
    my $url = shift;
    my $uri = URI->new($url);
    my $path = $uri->path;
    my $new = $path;
    $new =~ s/ps(?=\.[^\/.]+$)/pl/i;
    if ($new ne $path) { $uri->path($new); print $uri->as_string; }
    else { print $url; }
  ' "$url" 2>/dev/null || printf '%s' "$url"
}

format_release_date() {
  local date_string="${1:-}" epoch today_epoch diff abs_diff formatted suffix years
  [[ -z "$date_string" || "$date_string" == "null" ]] && return
  epoch="$(date -d "$date_string" +%s 2>/dev/null)" || { printf '%s' "$date_string"; return; }
  today_epoch="$(date -d "$(date +%Y-%m-%d)" +%s)"
  formatted="$(date -d "@$epoch" '+%d %B %Y')"
  diff=$(( (epoch - today_epoch) / 86400 ))
  abs_diff="${diff#-}"
  if (( diff == 0 )); then
    printf '%s (released today)' "$formatted"
  elif (( abs_diff >= 365 )); then
    suffix="ahead"; (( diff < 0 )) && suffix="ago"
    years="$(awk -v d="$abs_diff" 'BEGIN { printf "%.0f", d / 365 }')"
    (( years <= 1 )) && printf '%s (1 year %s)' "$formatted" "$suffix" || printf '%s (%s years %s)' "$formatted" "$years" "$suffix"
  else
    suffix="ahead"; (( diff < 0 )) && suffix="ago"
    (( abs_diff == 1 )) && printf '%s (1 day %s)' "$formatted" "$suffix" || printf '%s (%s days %s)' "$formatted" "$abs_diff" "$suffix"
  fi
}

convert_size() {
  local bytes="${1:-0}"
  awk -v b="$bytes" '
    BEGIN {
      if (b >= 1125899906842624) printf "%.2f PB", b / 1125899906842624;
      else if (b >= 1099511627776) printf "%.2f TB", b / 1099511627776;
      else if (b >= 1073741824) printf "%.2f GB", b / 1073741824;
      else if (b >= 1048576) printf "%.2f MB", b / 1048576;
      else if (b >= 1024) printf "%.2f KB", b / 1024;
      else printf "%.0f Bytes", b;
    }'
}

get_notification_cache_path() {
  local info_hash="$1" cache_dir
  cache_dir="$(temp_root)/ntfy_notification_cache"
  mkdir -p -- "$cache_dir"
  printf '%s/%s.json' "$cache_dir" "$info_hash"
}

save_notification_id() {
  local info_hash="$1" message_id="$2" torrent_name="${3:-}" category="${4:-}" r18_json="${5:-null}" cache_path
  cache_path="$(get_notification_cache_path "$info_hash")"
  jq -n \
    --arg messageId "$message_id" \
    --arg torrentName "$torrent_name" \
    --arg category "$category" \
    --arg timestamp "$(date -Iseconds)" \
    --argjson r18Info "${r18_json:-null}" \
    '{messageId:$messageId,torrentName:$torrentName,category:$category,timestamp:$timestamp}
     + (if $r18Info == null then {} else {r18Info:$r18Info} end)' >"$cache_path" &&
    write_log "Saved notification ID to cache: $cache_path"
}

get_cached_notification_id() {
  local info_hash="$1" cache_path
  cache_path="$(get_notification_cache_path "$info_hash")"
  [[ -f "$cache_path" ]] || return 1
  write_log "Found cached notification ID for hash: $info_hash" >&2
  cat "$cache_path"
}

remove_notification_cache() {
  local info_hash="$1" cache_path
  cache_path="$(get_notification_cache_path "$info_hash")"
  if [[ -f "$cache_path" ]]; then
    rm -f -- "$cache_path"
    write_log "Removed notification cache: $cache_path"
  fi
}

send_ntfy_notification() {
  local title="$1" body="$2" uri="$3" headers_json="$4" sequence_id="${5:-}" attachment_path="${6:-}" attachment_url="${7:-}" capture_id="${8:-false}" fallback_uri="${9:-}" fallback_headers_json="${10:-}" user_agent="${11:-$SharedUserAgent}"
  local title_ascii tmp_headers response curl_args fallback_tmp
  title_ascii="$(convert_to_ascii_safe "$title")"
  tmp_headers="$(mktemp)"
  jq -r --arg title "$title_ascii" --arg seq "$sequence_id" --arg attach "$attachment_url" '
    .Title = $title
    | if $seq != "" then .["X-Sequence-ID"] = $seq else . end
    | if $attach != "" then .Attach = $attach else . end
    | to_entries[] | "-H\(.key): \(.value)"
  ' <<<"$headers_json" >"$tmp_headers"

  curl_args=(-sS --fail -X POST -A "$user_agent")
  while IFS= read -r h; do curl_args+=(-H "${h#-H}"); done <"$tmp_headers"

  if [[ -n "$attachment_path" && -f "$attachment_path" ]]; then
    write_log "Sending notification with attachment to: $uri"
    response="$(curl "${curl_args[@]}" --data-binary "@$attachment_path" --get --data-urlencode "message=$body" "$uri" 2>&1)" || response=""
  else
    write_log "Sending notification to: $uri"
    curl_args+=(-H "Content-Type: text/plain; charset=utf-8" --data-binary "$body")
    response="$(curl "${curl_args[@]}" "$uri" 2>&1)" || response=""
  fi
  rm -f -- "$tmp_headers"

  if jq -e . >/dev/null 2>&1 <<<"$response"; then
    write_log "Notification sent successfully."
    [[ "$capture_id" == "true" ]] && jq -r '.id // empty' <<<"$response"
    return 0
  fi

  write_log "ERROR: Failed to send notification. $response"
  if [[ -n "$fallback_uri" && -n "$fallback_headers_json" ]]; then
    fallback_tmp="$(mktemp)"
    jq -r --arg title "$title_ascii" '.Title = $title | to_entries[] | "-H\(.key): \(.value)"' <<<"$fallback_headers_json" >"$fallback_tmp"
    local fallback_args=(-sS --fail -X POST -A "$user_agent" -H "Content-Type: text/plain; charset=utf-8" --data-binary "$body")
    while IFS= read -r h; do fallback_args+=(-H "${h#-H}"); done <"$fallback_tmp"
    curl "${fallback_args[@]}" "$fallback_uri" >/dev/null 2>&1 && write_log "Fallback notification sent successfully." || write_log "FATAL: Failed to send fallback notification."
    rm -f -- "$fallback_tmp"
  fi
  return 1
}

get_jacket_info_from_r18dev() {
  local title_or_name="$1" use_dns_proxy="${2:-false}" user_agent="${3:-$SharedUserAgent}"
  local pretty combined prefix digits base_cache_dir item_cache_dir cache_file json search_json content_id url raw_json
  pretty="$(get_pretty_code "$title_or_name")"
  combined="$(get_combined_from_name "$title_or_name")" || return 1

  if [[ "$combined" =~ ^([a-z]+?)([0-9]+)$ && -f "$SCRIPT_DIR/../prefix-rules.json" ]]; then
    prefix="${BASH_REMATCH[1]}"
    digits="${BASH_REMATCH[2]}"
    if jq -e --arg p "$prefix" 'has($p)' "$SCRIPT_DIR/../prefix-rules.json" >/dev/null; then
      local prepend pad
      prepend="$(jq -r --arg p "$prefix" '.[$p].Prepend // ""' "$SCRIPT_DIR/../prefix-rules.json")"
      pad="$(jq -r --arg p "$prefix" '.[$p].PadDigits // 0' "$SCRIPT_DIR/../prefix-rules.json")"
      if [[ "$pad" =~ ^[0-9]+$ && "$pad" -gt 0 ]]; then
        digits="$(printf "%0${pad}d" "$digits")"
      fi
      combined="${prepend}${prefix}${digits}"
    fi
  fi

  base_cache_dir="$(temp_root)/r18_cache"
  item_cache_dir="$base_cache_dir/$combined"
  mkdir -p -- "$item_cache_dir"
  cache_file="$item_cache_dir/metadata.json"

  if [[ -f "$cache_file" ]]; then
    write_log "Cache hit for '$combined'. Loading from $cache_file" >&2
    json="$(cat "$cache_file")"
  fi

  if [[ -z "${json:-}" || "$json" == "null" ]]; then
    if [[ -n "$pretty" ]]; then
      local encoded_pretty
      encoded_pretty="$(urlencode "$pretty")"
      write_log "Searching local API: $r18ApiUrl/api/search?q=$encoded_pretty" >&2
      search_json="$(curl -sS --fail -A "$user_agent" -H 'Accept: application/json' "$r18ApiUrl/api/search?q=$encoded_pretty" 2>/dev/null)" || search_json=""
      if jq -e '.movies | length > 0' >/dev/null 2>&1 <<<"$search_json"; then
        content_id="$(jq -r '.movies[0].content_id' <<<"$search_json")"
        write_log "Fetching full metadata from local API: $r18ApiUrl/api/movies/$content_id" >&2
        json="$(curl -sS --fail -A "$user_agent" -H 'Accept: application/json' "$r18ApiUrl/api/movies/$content_id" 2>/dev/null)" || json=""
      else
        write_log "Fetching alternative metadata from local API: $r18ApiUrl/api/movies/$pretty" >&2
        json="$(curl -sS --fail -A "$user_agent" -H 'Accept: application/json' "$r18ApiUrl/api/movies/$pretty" 2>/dev/null)" || json=""
      fi
    fi

    if [[ -z "${json:-}" || "$json" == "null" ]]; then
      url="https://r18.dev/videos/vod/movies/detail/-/combined=$combined/json"
      write_log "Fetching metadata from: $url" >&2
      if [[ "$use_dns_proxy" == "true" ]]; then
        raw_json="$(curl -sS --fail --doh-url "https://unfiltered.adguard-dns.com/dns-query" -A "$user_agent" "$url" 2>/dev/null)" || return 1
      else
        raw_json="$(curl -sS --fail -A "$user_agent" -H 'Accept: */*' "$url" 2>/dev/null)" || return 1
      fi
      json="$raw_json"
    fi

    jq . <<<"$json" >"$cache_file" 2>/dev/null && write_log "Saved cache to $cache_file" >&2 || true
  fi

  jq -c \
    --arg combined "$combined" \
    --arg itemCacheDir "$item_cache_dir" \
    --arg jacketUrl "$(repair_jacket_url_ps_to_pl "$(jq -r '.jacket_full_url // empty' <<<"$json")")" \
    --arg releaseDate "$(format_release_date "$(jq -r '.release_date // empty' <<<"$json")")" '
    {
      CombinedId: $combined,
      ItemCacheDir: $itemCacheDir,
      JacketUrl: $jacketUrl,
      Actresses: ((.actresses // []) | map(if .name_kanji then "\(.name_romaji) (\(.name_kanji))" else .name_romaji end) | join(", ")),
      TitleEN: (.title_en // null),
      ReleaseDate: ($releaseDate | select(. != "")),
      Runtime: (.runtime_mins // null),
      Studio: (.maker_name_en // .label_name_en // null),
      DVDid: (.dvd_id // null),
      TrailerUrl: (.sample_url // null),
      LabelNameEN: (.label_name_en // null),
      TagActress: (((.actresses // [])[0].name_romaji // null) | if . then gsub(" "; "_") else null end),
      TagStudio: ((.maker_name_en // .label_name_en // null) | if . then gsub(" "; "_") else null end)
    }' <<<"$json"
}

new_qbit_session() {
  local base_url="$1" username="$2" password="$3" cookie_jar="${4:-}" user_agent="${5:-$SharedUserAgent}" response
  [[ -n "$cookie_jar" ]] || cookie_jar="$(mktemp)"
  write_log "Attempting to log in to qBittorrent at $base_url as '$username'..." >&2
  response="$(curl -sS --fail -A "$user_agent" -c "$cookie_jar" -b "$cookie_jar" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "username=$username" \
    --data-urlencode "password=$password" \
    "$base_url/api/v2/auth/login" 2>&1)" || {
      write_log "FATAL: Login failed to qBittorrent: $response" >&2
      return 1
    }
  if [[ "$response" != "Ok." && "$response" != "Ok" ]]; then
    write_log "FATAL: Login failed to qBittorrent: $response" >&2
    return 1
  fi
  write_log "Login successful. Session cookie obtained." >&2
  printf '%s' "$cookie_jar"
}

get_qbit_torrent_info() {
  local base_url="$1" hash="$2" cookie_jar="$3" user_agent="${4:-$SharedUserAgent}" encoded_hash
  encoded_hash="$(urlencode "$hash")"
  write_log "DEBUG: Fetching torrent info from $base_url/api/v2/torrents/info?hashes=$encoded_hash" >&2
  curl -sS --fail -A "$user_agent" -b "$cookie_jar" "$base_url/api/v2/torrents/info?hashes=$encoded_hash" |
    jq -c 'if type == "array" then .[0] // empty else . end'
}

invoke_qbit_toggle_sequential() {
  local base_url="$1" hashes="$2" cookie_jar="$3"
  write_log "Toggling Sequential Download for hash(es): $hashes"
  curl -sS --fail -b "$cookie_jar" -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "hashes=$hashes" "$base_url/api/v2/torrents/toggleSequentialDownload" >/dev/null || write_log "Error toggling sequential."
}

invoke_qbit_toggle_first_last() {
  local base_url="$1" hashes="$2" cookie_jar="$3"
  write_log "Toggling First/Last Piece Priority for hash(es): $hashes"
  curl -sS --fail -b "$cookie_jar" -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "hashes=$hashes" "$base_url/api/v2/torrents/toggleFirstLastPiecePrio" >/dev/null || write_log "Error toggling first/last."
}

remove_qbit_torrent() {
  local info_hash="$1" base_url="$2" cookie_jar="$3" delete_files="$4" max_retries="${5:-3}" retry_delay="${6:-15}" user_agent="${7:-$SharedUserAgent}"
  local attempt response
  [[ -n "$cookie_jar" ]] || { write_log "FATAL: No valid cookie jar provided to remove_qbit_torrent."; return 1; }
  for ((attempt = 1; attempt <= max_retries; attempt++)); do
    write_log "Attempting to remove torrent (Attempt $attempt of $max_retries)..."
    response="$(curl -sS --fail -A "$user_agent" -b "$cookie_jar" -H "Content-Type: application/x-www-form-urlencoded" \
      --data-urlencode "hashes=$info_hash" \
      --data-urlencode "deleteFiles=$delete_files" \
      "$base_url/api/v2/torrents/delete" 2>&1)" && {
        write_log "SUCCESS: Torrent with hash $info_hash removed successfully."
        return 0
      }
    write_log "ERROR on attempt $attempt: Failed to remove torrent. Reason: $response"
    (( attempt < max_retries )) && sleep "$retry_delay"
  done
  write_log "FATAL: Failed to remove torrent $info_hash after $max_retries attempts."
  return 1
}
