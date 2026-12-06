#!/usr/bin/env bash
set -euo pipefail

QbtHost="http://127.0.0.1:8888"
QbtUser="fafr"
QbtPassword=changeme
Category=""
Tag=""
TrackerFilter=""
OnlyHnR=false
ExportCsv=""
InsecureSkipCertCheck=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --qbt-host|-QbtHost) QbtHost="${2:-}"; shift 2 ;;
    --qbt-user|-QbtUser) QbtUser="${2:-}"; shift 2 ;;
    --qbt-password|-QbtPassword) QbtPassword="${2:-}"; shift 2 ;;
    --category|-Category) Category="${2:-}"; shift 2 ;;
    --tag|-Tag) Tag="${2:-}"; shift 2 ;;
    --tracker-filter|-TrackerFilter) TrackerFilter="${2:-}"; shift 2 ;;
    --only-hnr|-OnlyHnR) OnlyHnR=true; shift ;;
    --export-csv|-ExportCsv) ExportCsv="${2:-}"; shift 2 ;;
    --insecure-skip-cert-check|-InsecureSkipCertCheck) InsecureSkipCertCheck=true; shift ;;
    *) shift ;;
  esac
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=qbt-lib.sh
source "$SCRIPT_DIR/qbt-lib.sh"
require_jq

if [[ -z "$QbtPassword" ]]; then
  read -rsp "qBittorrent password: " QbtPassword
  echo
fi

cookie_jar="$(mktemp)"
curl_tls=()
[[ "$InsecureSkipCertCheck" == "true" ]] && curl_tls=(-k)

login_resp="$(curl -sS --fail "${curl_tls[@]}" -c "$cookie_jar" -b "$cookie_jar" \
  --data-urlencode "username=$QbtUser" \
  --data-urlencode "password=$QbtPassword" \
  "${QbtHost%/}/api/v2/auth/login" 2>&1)" || {
    echo "Failed to authenticate to qBittorrent WebUI at $QbtHost. $login_resp" >&2
    exit 1
  }
[[ "$login_resp" == "Ok." || "$login_resp" == "Ok" ]] || { echo "Login did not return Ok." >&2; exit 1; }

query=()
[[ -n "$Category" ]] && query+=(--data-urlencode "category=$Category")
[[ -n "$Tag" ]] && query+=(--data-urlencode "tag=$Tag")
if [[ ${#query[@]} -gt 0 ]]; then
  query_string="$(curl -sG -o /dev/null -w '%{url_effective}' "${query[@]}" "http://x/" | sed 's|http://x/??||;s|http://x/?||')"
  info_url="${QbtHost%/}/api/v2/torrents/info?$query_string"
else
  info_url="${QbtHost%/}/api/v2/torrents/info"
fi

torrents="$(curl -sS --fail "${curl_tls[@]}" -b "$cookie_jar" "$info_url")" || {
  echo "Failed to query torrents." >&2
  exit 1
}

if [[ "$(jq 'length' <<<"$torrents")" -eq 0 ]]; then
  echo "No torrents found."
  exit 0
fi

report="$(jq -r --arg trackerFilter "$TrackerFilter" '
  def gb: if . <= 0 then 0 else (. / 1073741824) end;
  def roundn($n): (. * (10|pow($n)) | round) / (10|pow($n));
  def hnr_req($tracker; $sizegb):
    if ($tracker // "" | test("avistaz|cinemaz|privatehd"; "i")) then
      {
        rule:"Avistaz/PrivateHD/CinemaZ",
        ratio:1.0,
        hours:(if $sizegb <= 1 then 72.0 elif $sizegb < 50 then 72.0 + (2.0 * $sizegb) else (100.0 * ($sizegb | log)) - 219.2023 end)
      }
    else {rule:"Generic", ratio:1.0, hours:72.0}
    end;
  .[]
  | select(($trackerFilter == "") or ((.tracker // "") | test($trackerFilter; "i")))
  | . as $t
  | (($t.total_size // $t.size // 0) | gb) as $sizeGB
  | (($t.downloaded // 0) | gb) as $downloadedGB
  | (($t.uploaded // 0) | gb) as $uploadedGB
  | (($t.progress // 0) >= 0.9999) as $isComplete
  | (($t.seeding_time // 0) / 3600 | roundn(2)) as $seedingTimeH
  | hnr_req(($t.tracker // ""); $sizeGB) as $req
  | ($req.hours | roundn(2)) as $reqHours
  | if ($t.progress // 0) < 0.1 then
      {name:$t.name, tracker:$t.tracker, category:$t.category, tags:$t.tags, rule:"Pending (<10%)", status:"Cleared", action:"You may delete; not counted as H&R.", sizeGB:($sizeGB|roundn(3)), progressPct:(($t.progress // 0)*100|roundn(2)), downloadedGB:($downloadedGB|roundn(3)), uploadedGB:($uploadedGB|roundn(3)), ratio:(if ($t.downloaded // 0) > 0 then (($t.uploaded // 0) / ($t.downloaded // 1)|roundn(3)) else null end), seedTimeH:$seedingTimeH, hoursReq:$reqHours, hoursRemain:null, addedOn:$t.added_on}
    elif $isComplete then
      ([0, ($reqHours - $seedingTimeH)] | max | roundn(2)) as $hoursRemain
      | ([0, (($req.ratio * $sizeGB) - $uploadedGB)] | max | roundn(3)) as $gbRemain
      | (($hoursRemain <= 0.0001) or ($gbRemain <= 0.0001)) as $cleared
      | {name:$t.name, tracker:$t.tracker, category:$t.category, tags:$t.tags, rule:$req.rule, status:(if $cleared then "Cleared" else "Marked as H&R" end), action:(if $cleared then "Cleared by time or upload." else "Seed ~\($hoursRemain) h more OR upload ~\($gbRemain) GB (to Ratio \($req.ratio))." end), sizeGB:($sizeGB|roundn(3)), progressPct:(($t.progress // 0)*100|roundn(2)), downloadedGB:($downloadedGB|roundn(3)), uploadedGB:($uploadedGB|roundn(3)), ratio:(if ($t.downloaded // 0) > 0 then (($t.uploaded // 0) / ($t.downloaded // 1)|roundn(3)) else null end), seedTimeH:$seedingTimeH, hoursReq:$reqHours, hoursRemain:$hoursRemain, addedOn:$t.added_on}
    else
      ([0, (($req.ratio * $downloadedGB) - $uploadedGB)] | max | roundn(3)) as $gbRemain
      | {name:$t.name, tracker:$t.tracker, category:$t.category, tags:$t.tags, rule:("Partial (" + $req.rule + ")"), status:(if $gbRemain <= 0.0001 then "Cleared" else "Marked as H&R" end), action:(if $gbRemain <= 0.0001 then "Cleared by uploading ratio of downloaded." else "Upload ~\($gbRemain) GB more. Alt: keep until ~60d since added." end), sizeGB:($sizeGB|roundn(3)), progressPct:(($t.progress // 0)*100|roundn(2)), downloadedGB:($downloadedGB|roundn(3)), uploadedGB:($uploadedGB|roundn(3)), ratio:(if ($t.downloaded // 0) > 0 then (($t.uploaded // 0) / ($t.downloaded // 1)|roundn(3)) else null end), seedTimeH:$seedingTimeH, hoursReq:$reqHours, hoursRemain:null, addedOn:$t.added_on}
    end
  | @base64
' <<<"$torrents")"

if [[ "$OnlyHnR" == "true" ]]; then
  report="$(while IFS= read -r row; do
    [[ -z "$row" ]] && continue
    decoded="$(printf '%s' "$row" | base64 -d)"
    [[ "$(jq -r '.status' <<<"$decoded")" == "Marked as H&R" ]] && printf '%s\n' "$row"
  done <<<"$report")"
fi

printf '%-60s %-14s %10s %8s %12s\n' "Name" "Status" "SizeGB" "Ratio" "HoursRemain"
printf '%-60s %-14s %10s %8s %12s\n' "----" "------" "------" "-----" "-----------"
while IFS= read -r row; do
  [[ -z "$row" ]] && continue
  decoded="$(printf '%s' "$row" | base64 -d)"
  jq -r '[.name, .status, (.sizeGB|tostring), (.ratio // ""|tostring), (.hoursRemain // ""|tostring)] | @tsv' <<<"$decoded" |
    awk -F '\t' '{ printf "%-60.60s %-14s %10s %8s %12s\n", $1, $2, $3, $4, $5 }'
done <<<"$report"

if [[ -n "$ExportCsv" ]]; then
  {
    echo "Name,Rule,Status,Action,SizeGB,ProgressPct,DownloadedGB,UploadedGB,Ratio,SeedTimeH,HoursReq,HoursRemain,AddedOn"
    while IFS= read -r row; do
      [[ -z "$row" ]] && continue
      printf '%s' "$row" | base64 -d | jq -r '[.name,.rule,.status,.action,.sizeGB,.progressPct,.downloadedGB,.uploadedGB,.ratio,.seedTimeH,.hoursReq,.hoursRemain,.addedOn] | @csv'
    done <<<"$report"
  } >"$ExportCsv"
  echo "Report exported to $ExportCsv"
fi

rm -f -- "$cookie_jar"
