#!/data/data/com.termux/files/usr/bin/bash
# dowvideo V12.0
# Public/authorized media downloader for Termux.
# No CAPTCHA, DRM, login, or access-control bypass.
set -u
umask 077
APP='dowvideo V12.0'
CACHE="${DOWVIDEO_CACHE:-$HOME/.cache/dowvideo}"
BASE="${DOWVIDEO_BASE:-$HOME/downloads}"
OUT="${DOWVIDEO_OUT:-$HOME/storage/downloads}"
CONF="${DOWVIDEO_CONF:-$HOME/.config/dowvideo/config}"
HISTORY="${DOWVIDEO_HISTORY:-$CACHE/history.tsv}"
FP_FILE="$CACHE/fingerprints.tsv"
PLUGIN_DIR="${DOWVIDEO_PLUGINS:-$HOME/.config/dowvideo/plugins.d}"
MIN_FREE_MB="${DOWVIDEO_MIN_FREE_MB:-100}"
MIN_DURATION=2 MIN_SIZE=65536 CONCURRENT_FRAGS=${DOWVIDEO_CONCURRENT_FRAGMENTS:-12} MAX_RETRIES=8
IFRAME_MAX_DEPTH=2 MAX_CANDIDATES_TO_TRY=12
DRY_RUN=0 NON_INTERACTIVE=0 CLI_URL='' CLI_AUTO=0 CLI_QUEUE='' CLI_JOBS=1 CLI_PROXY='' CLI_COOKIES='' CLI_RATE='' CLI_CLEANUP=0 CLI_STATS=0 LOG_FILE='' CLI_PRESET='best' CLI_AUDIO=0 CLI_TEMPLATE='' CLI_META=0 CLI_JSON=0 CLI_NOTIFY=0 LOG_FORMAT='text' FAILED_Q="$CACHE/failed.tsv"
PAGE_URL='' INPUT_URL='' UA_IDX=0 SUBCMD='' CLI_SELF_TEST=0 CLI_INSTALL=0 CLI_UPDATE=0 NO_COLOR="${NO_COLOR:-0}" PRESET_SET=0 AUDIO_SET=0 META_SET=0 NOTIFY_SET=0
UA_POOL=(
'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36'
'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Mobile Safari/537.36'
'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36')
usage(){
cat <<'HELP'
dowvideo V12.0 - Termux performance edition

Commands:
  dowvideo_v11_0.sh                         Open menu
  dowvideo_v11_0.sh inspect URL             X-RAY analysis
  dowvideo_v11_0.sh fetch URL               Auto analyze and download
  dowvideo_v11_0.sh batch FILE              TSV/JSON queue (sequential)
  dowvideo_v11_0.sh doctor                  Check environment
  dowvideo_v11_0.sh validate-all            Validate output files with FFprobe
  dowvideo_v11_0.sh retry-failed            Retry failed URLs
  dowvideo_v11_0.sh url-type URL            Detect URL type
  dowvideo_v11_0.sh stats                   Download statistics
  dowvideo_v11_0.sh cleanup                 Clean old cache

Options:
  --url URL --auto --queue FILE
  --preset best|1080p|720p|480p|worst|audio
  --audio-only --template FMT --meta --json
  --proxy URL --cookies FILE --rate 2M --retries N
  --dry-run --no-menu --log FILE --log-format text|json --notify
  --config FILE --plugin-dir DIR --help

HLS speed:
  Default: 12 concurrent fragments.
  Tune from 4 to 16 with DOWVIDEO_CONCURRENT_FRAGMENTS.

Queue runs sequentially to avoid file/cache collisions on Android.
Only download public or authorized media.
No CAPTCHA, DRM, login, or access-control bypass.
HELP
}
if [ "$#" -gt 0 ]; then case "$1" in inspect|fetch|batch|doctor|validate-all|retry-failed|url-type|stats|cleanup|wizard|self-test|install-deps|update-self) SUBCMD="$1"; shift;; esac; fi
while (($#)); do case "$1" in
--install-deps) CLI_INSTALL=1;; --update-self) CLI_UPDATE=1;; --dry-run) DRY_RUN=1;; --no-menu) NON_INTERACTIVE=1;; --auto) CLI_AUTO=1;; --stats) CLI_STATS=1;; --cleanup) CLI_CLEANUP=1;; --self-test) CLI_SELF_TEST=1;; --no-color) NO_COLOR=1;; --version) echo "$APP"; exit 0;;
--url) shift; CLI_URL="${1:-}";; --url=*) CLI_URL="${1#*=}";;
--queue) shift; CLI_QUEUE="${1:-}";; --queue=*) CLI_QUEUE="${1#*=}";;
--jobs) shift; CLI_JOBS="${1:-1}";; --jobs=*) CLI_JOBS="${1#*=}";;
--proxy) shift; CLI_PROXY="${1:-}";; --proxy=*) CLI_PROXY="${1#*=}";;
--cookies) shift; CLI_COOKIES="${1:-}";; --cookies=*) CLI_COOKIES="${1#*=}";;
--rate) shift; CLI_RATE="${1:-}";; --rate=*) CLI_RATE="${1#*=}";;
--retries) shift; MAX_RETRIES="${1:-8}";; --retries=*) MAX_RETRIES="${1#*=}";;
--log) shift; LOG_FILE="${1:-}";; --log=*) LOG_FILE="${1#*=}";;
--preset) shift; CLI_PRESET="${1:-best}"; PRESET_SET=1;; --audio-only) CLI_AUDIO=1; CLI_PRESET='audio'; AUDIO_SET=1; PRESET_SET=1;;
--template) shift; CLI_TEMPLATE="${1:-}";; --meta) CLI_META=1; META_SET=1;; --json) CLI_JSON=1;; --notify) CLI_NOTIFY=1; NOTIFY_SET=1;;
--log-format) shift; LOG_FORMAT="${1:-text}";;
--config) shift; CONF="${1:-}";; --plugin-dir) shift; PLUGIN_DIR="${1:-}";;
-h|--help) usage; exit 0;; *) if [ -n "$SUBCMD" ]; then case "$SUBCMD" in batch) CLI_QUEUE="$1";; *) CLI_URL="$1";; esac; SUBCMD_DONE=1; else echo "Tham số không rõ: $1" >&2; usage; exit 2; fi;; esac; shift; done
if [ -n "$SUBCMD" ] || [ -n "$CLI_URL" ] || [ -n "$CLI_QUEUE" ] || [ "$CLI_STATS" = 1 ] || [ "$CLI_CLEANUP" = 1 ] || [ "$CLI_SELF_TEST" = 1 ]; then NON_INTERACTIVE=1; fi
case "$LOG_FORMAT" in text|json) ;; *) echo 'log-format must be text or json' >&2; exit 2;; esac
case "$CLI_PRESET" in best|1080p|720p|480p|worst|audio) ;; *) echo 'Invalid preset' >&2; exit 2;; esac
case "$CONCURRENT_FRAGS" in ''|*[!0-9]*) CONCURRENT_FRAGS=12;; esac
[ "$CONCURRENT_FRAGS" -lt 4 ] && CONCURRENT_FRAGS=4
[ "$CONCURRENT_FRAGS" -gt 16 ] && CONCURRENT_FRAGS=16
mkdir -p "$CACHE" "$BASE" "$(dirname "$CONF")" "$(dirname "$HISTORY")"
[ -f "$CONF" ] && . "$CONF"
[ -n "${DOWVIDEO_OUT:-}" ] && OUT="$DOWVIDEO_OUT"
[ "$PRESET_SET" = 0 ] && CLI_PRESET="${DOWVIDEO_DEFAULT_PRESET:-$CLI_PRESET}"
[ "$AUDIO_SET" = 0 ] && CLI_AUDIO="${DOWVIDEO_AUDIO:-$CLI_AUDIO}"
[ "$META_SET" = 0 ] && CLI_META="${DOWVIDEO_META:-$CLI_META}"
[ "$NOTIFY_SET" = 0 ] && CLI_NOTIFY="${DOWVIDEO_NOTIFY:-$CLI_NOTIFY}"
[ ! -d "$HOME/storage/downloads" ] && [ -z "${DOWVIDEO_OUT:-}" ] && OUT="$BASE"
mkdir -p "$OUT" "$CACHE/jobs" "$(dirname "$FAILED_Q")"
: >> "$FAILED_Q"
HTML="$CACHE/page.html" CANDIDATES="$CACHE/candidates.tsv" VERIFIED="$CACHE/verified_url.txt" VERIFIED_REF="$CACHE/verified_referer.txt"
[ -s "$CACHE/page_url.txt" ] && PAGE_URL="$(head -n1 "$CACHE/page_url.txt")"
if [ -n "$CLI_PROXY" ]; then export HTTP_PROXY="$CLI_PROXY" HTTPS_PROXY="$CLI_PROXY" http_proxy="$CLI_PROXY" https_proxy="$CLI_PROXY"; fi
red(){ printf '\033[31m%s\033[0m\n' "$*" >&2; }
green(){ printf '\033[32m%s\033[0m\n' "$*"; }
yellow(){ printf '\033[33m%s\033[0m\n' "$*"; }
blue(){ if [ "$NO_COLOR" = 1 ]; then printf '%s\n' "$*"; else printf '\033[36m%s\033[0m\n' "$*"; fi; }
cyan(){ blue "$@"; }
log(){
  [ -n "$LOG_FILE" ] || return 0
  mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null
  if [ "$LOG_FORMAT" = json ]; then
    python -c 'import sys,json,datetime; print(json.dumps({"time":datetime.datetime.now().astimezone().isoformat(),"message":sys.argv[1]},ensure_ascii=False))' "$*" >> "$LOG_FILE"
  else
    printf '%s %s\n' "$(date -Iseconds 2>/dev/null)" "$*" >> "$LOG_FILE"
  fi
  return 0
}
pause(){ [ "$NON_INTERACTIVE" = 1 ] && return; printf '\nNhấn Enter...'; IFS= read -r _; }
valid_url(){ case "${1:-}" in http://*|https://*) return 0;; *) return 1;; esac; }
ask_url(){ if [ "$NON_INTERACTIVE" = 1 ] && [ -n "$CLI_URL" ]; then INPUT_URL="$CLI_URL"; else printf 'Dán URL: '; IFS= read -r INPUT_URL; fi; valid_url "$INPUT_URL" || { red 'URL không hợp lệ.'; return 1; }; }
get_ua(){ local n=${#UA_POOL[@]}; printf '%s' "${UA_POOL[$((UA_IDX%n))]}"; UA_IDX=$((UA_IDX+1)); }
save_page(){ PAGE_URL="$1"; printf '%s\n' "$1" > "$CACHE/page_url.txt"; }
record(){ printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -Iseconds 2>/dev/null)" "${1//$'\t'/ }" "${2//$'\t'/ }" "$3" "${4:-0}" "${5:-0}" >> "$HISTORY"; }
record_failed(){ printf '%s\t%s\t%s\n' "$(date -Iseconds 2>/dev/null)" "$1" "$2" >> "$FAILED_Q"; }
need_tools(){ local x miss=(); for x in curl python yt-dlp ffmpeg ffprobe; do command -v "$x" >/dev/null 2>&1 || miss+=("$x"); done; if ((${#miss[@]})); then command -v pkg >/dev/null 2>&1 || { red 'Cần Termux pkg.'; return 1; }; pkg install -y curl python ffmpeg yt-dlp coreutils || return 1; fi; }
check_disk(){ local a; a=$(df -m "$OUT" 2>/dev/null | awk 'NR==2{print $4}'); [ -z "$a" ] || [ "$a" -ge "$MIN_FREE_MB" ] || { red "Còn ${a}MB, cần ${MIN_FREE_MB}MB."; return 1; }; }
cleanup_cache(){ find "$CACHE/jobs" -mindepth 1 -maxdepth 1 -type d -mtime +7 -exec rm -rf {} + 2>/dev/null; find "$CACHE" -maxdepth 1 -type f -mtime +7 ! -name history.tsv ! -name fingerprints.tsv -delete 2>/dev/null; green 'Đã dọn cache cũ hơn 7 ngày.'; }
show_stats(){ [ -s "$HISTORY" ] || { yellow 'Chưa có lịch sử.'; return; }; awk -F '\t' '{n++;b+=$5;if($4=="ok")ok++;else fail++} END{printf "Tổng: %d | Thành công: %d | Khác: %d | Dung lượng: %.2f GB\n",n,ok,fail,b/1073741824}' "$HISTORY"; }
plugin_names=() plugin_patterns=() plugin_handlers=()
plugin_register(){ plugin_names+=("$1"); plugin_patterns+=("$2"); plugin_handlers+=("$3"); }
load_plugins(){ [ -d "$PLUGIN_DIR" ] || return; local f; for f in "$PLUGIN_DIR"/*.sh; do [ -f "$f" ] && . "$f"; done; }
try_plugins(){ local url="$1" ref="$2" work="$3" i; [ "$DRY_RUN" = 0 ] || return 1; for i in "${!plugin_names[@]}"; do if [[ "$url" =~ ${plugin_patterns[$i]} ]]; then "${plugin_handlers[$i]}" "$url" "$ref" "$work" && return 0; fi; done; return 1; }
load_plugins
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
_extract(){
  local analyzer="$SCRIPT_DIR/src/dowvideo/xray.py"
  if [ ! -f "$analyzer" ]; then
    red "Thiếu module X-RAY: $analyzer"
    red "Hãy cài bằng cách clone đầy đủ repository theo README.md."
    return 1
  fi
  python "$analyzer" "$1" "$2" "$3"
}
analyze_url(){ local page="$1"; save_page "$page"; echo '[1/3] Tải HTML công khai'; curl -fLsS --compressed --max-time 30 -A "$(get_ua)" "$page" -o "$HTML" || return 1; echo '[2/3] Trích xuất'; _extract "$HTML" "$page" "$CANDIDATES" || return 1; echo '[3/3] Hoàn tất: '"$CANDIDATES"; }
probe(){ local url="$1" ref="$2" kind="$3" body="$CACHE/probe.body" hdr="$CACHE/probe.hdr" code ctype; : > "$body"; : > "$hdr"; if [[ "$kind" == HLS || "$kind" == DASH ]]; then code=$(curl -LsS --compressed --max-time 20 --range 0-65535 -A "$(get_ua)" -e "$ref" -D "$hdr" -o "$body" -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; else code=$(curl -ILsS --max-time 15 -A "$(get_ua)" -e "$ref" -D "$hdr" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; fi; ctype=$(grep -i '^content-type:' "$hdr" | tail -1 | tr -d '\r'); echo "HTTP $code ${ctype:-}"; if head -c 8192 "$body" | grep -q '^#EXTM3U'; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if grep -Eqi '<MPD([ >])' "$body"; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if [[ "$code" == 2* ]] && [[ "$ctype" =~ (video/|octet-stream) ]]; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; return 1; }
verify_candidate(){ [ -s "$CANDIDATES" ] || { red 'Chạy mục 1 trước.'; return 1; }; awk -F '\t' '{printf "%2d. %-24s %-7s %s\n",NR,$1,$2,$4}' "$CANDIDATES"; printf 'Chọn số: '; read -r n; [[ "$n" =~ ^[0-9]+$ ]] || return 1; IFS=$'\t' read -r status kind where url < <(sed -n "${n}p" "$CANDIDATES"); [[ "$status" == PLACEHOLDER* ]] && { red 'Placeholder.'; return 1; }; probe "$url" "${PAGE_URL:-}" "$kind"; }
fingerprint(){ local f="$1" s h t; s=$(wc -c < "$f"|tr -d ' '); h=$(head -c 1048576 "$f"|sha256sum|awk '{print $1}'); t=$(tail -c 1048576 "$f"|sha256sum|awk '{print $1}'); printf '%s:%s:%s' "$s" "$h" "$t"; }
validate_file(){ local f="$1" s d v; [ -s "$f" ] || return 1; s=$(wc -c < "$f"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null|head -1); if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then v=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); else v=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); fi; [ -n "$v" ] && [ -n "$d" ] && [ "$s" -ge "$MIN_SIZE" ] && awk -v d="$d" -v m="$MIN_DURATION" 'BEGIN{exit !(d>=m)}'; }
unique_dest(){ local stem="$1" ext="$2" n=0 p; while :; do p="$OUT/$stem${n:+_$n}.$ext"; [ -e "$p" ] || { printf '%s' "$p"; return; }; n=$((n+1)); done; }
move_valid(){ local work="$1" src="$2" f dest fp; while IFS= read -r -d '' f; do if validate_file "$f"; then fp=$(fingerprint "$f"); if grep -Fq "$fp" "$FP_FILE" 2>/dev/null; then yellow 'Fingerprint đã từng xuất hiện; vẫn giữ bản tải mới để tránh xóa nhầm.'; fi; dest=$(unique_dest "$(basename "${f%.*}")" "${f##*.}"); mv "$f" "$dest" || return 1; printf '%s\t%s\n' "$fp" "$dest" >> "$FP_FILE"; local s d; s=$(wc -c < "$dest"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dest" 2>/dev/null|head -1); record "$src" "$dest" ok "$s" "$d"; if [ "$CLI_META" = 1 ]; then local info="${f%.*}.info.json" target="${dest%.*}.info.json"; [ -f "$info" ] && mv "$info" "$target"; fi; green "Đã lưu video hợp lệ: $dest"; report_success "$src" "$dest"; return 0; fi; yellow "Loại tệp không hợp lệ: $(basename "$f")"; rm -f "$f"; done < <(find "$work" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.ts' -o -iname '*.m4a' -o -iname '*.mp3' \) -print0); return 1; }
format_selector(){
  case "$CLI_PRESET" in
    best) printf 'bv*+ba/b';;
    1080p) printf 'bv*[height<=1080]+ba/b[height<=1080]/bv*+ba/b';;
    720p) printf 'bv*[height<=720]+ba/b[height<=720]/bv*+ba/b';;
    480p) printf 'bv*[height<=480]+ba/b[height<=480]/bv*+ba/b';;
    worst) printf 'wv*+wa/w';;
    audio) printf 'ba/b';;
  esac
}
ytdlp_download(){
  local url="$1" ref="$2" key work rc try=1 tmpl fmt
  key=$(printf '%s' "$url"|sha256sum|awk '{print substr($1,1,20)}')
  work="$CACHE/jobs/$key"; mkdir -p "$work"
  [ "$DRY_RUN" = 1 ] && { echo "[DRY-RUN] yt-dlp $url"; return 0; }
  check_disk || return 1
  tmpl="$CLI_TEMPLATE"; [ -n "$tmpl" ] || tmpl='%(title).150B [%(id)s].%(ext)s'
  case "$tmpl" in *'/'*) red 'Template cannot contain path separators'; return 1;; esac
  fmt=$(format_selector)
  local -a a
  a=(--no-warnings --no-playlist --continue --no-overwrites --progress
     --retries "$MAX_RETRIES" --fragment-retries "$MAX_RETRIES"
     --retry-sleep 1 --socket-timeout 25 --concurrent-fragments "$CONCURRENT_FRAGS"
     --buffer-size 32K -f "$fmt" -o "$work/$tmpl")
  [ -n "$ref" ] && a+=(--referer "$ref")
  [ -n "$CLI_COOKIES" ] && [ -f "$CLI_COOKIES" ] && a+=(--cookies "$CLI_COOKIES")
  [ -n "$CLI_PROXY" ] && a+=(--proxy "$CLI_PROXY")
  [ -n "$CLI_RATE" ] && a+=(--limit-rate "$CLI_RATE")
  [ "$CLI_META" = 1 ] && a+=(--write-info-json)
  if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then
    a+=(-x --audio-format m4a --audio-quality 0)
  else
    a+=(--merge-output-format mp4)
  fi
  while [ "$try" -le 3 ]; do
    echo "[TURBO] lần $try/3 | fragments=$CONCURRENT_FRAGS | preset=$CLI_PRESET"
    yt-dlp "${a[@]}" "$url"; rc=$?
    move_valid "$work" "$url" && return 0
    [ "$rc" = 0 ] && break
    [ "$try" -lt 3 ] && sleep "$((try * 2))"
    try=$((try+1))
  done
  return 1
}
ffmpeg_download(){
  local url="$1" ref="$2" work="$CACHE/ffmpeg_$$" f hdr rc
  [ "$DRY_RUN" = 1 ] && { echo "[DRY-RUN] ffmpeg $url"; return 0; }
  check_disk || return 1
  mkdir -p "$work"
  printf -v hdr 'User-Agent: %s\r\nReferer: %s\r\n' "$(get_ua)" "$ref"
  if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then
    f="$work/output.m4a"
    ffmpeg -hide_banner -nostdin -y -headers "$hdr" -i "$url" -vn -c:a aac -b:a 192k "$f" || { rm -rf "$work"; return 1; }
  else
    f="$work/output.mkv"
    ffmpeg -hide_banner -nostdin -y -headers "$hdr" -i "$url" -map 0:v:0 -map '0:a?' -c copy "$f" || { rm -rf "$work"; return 1; }
  fi
  move_valid "$work" "$url"
  rc=$?
  rm -rf "$work"
  return "$rc"
}
auto_scan(){ local page="$1" cand="$CACHE/auto.tsv" extra="$CACHE/extra.tsv" status kind where url depth=0; curl -fLsS --compressed --max-time 30 -A "$(get_ua)" "$page" -o "$CACHE/auto.html" || return 1; _extract "$CACHE/auto.html" "$page" "$cand" >/dev/null || return 1; while [ "$depth" -lt "$IFRAME_MAX_DEPTH" ]; do depth=$((depth+1)); while IFS=$'\t' read -r status kind where url; do [[ "$kind" == IFRAME || "$kind" == PLAYER ]] || continue; curl -fLsS --max-time 15 -A "$(get_ua)" -e "$page" "$url" -o "$CACHE/nested.html" 2>/dev/null || continue; _extract "$CACHE/nested.html" "$url" "$extra" >/dev/null 2>&1 || true; [ -s "$extra" ] && cat "$extra" >> "$cand"; done < "$cand"; done; awk -F '\t' '!seen[$4]++' "$cand" > "$CACHE/auto.unique"; mv "$CACHE/auto.unique" "$cand"; local count=0; while IFS=$'\t' read -r status kind where url; do [[ "$status" == PLACEHOLDER* ]] && continue; count=$((count+1)); [ "$count" -le "$MAX_CANDIDATES_TO_TRY" ] || break; case "$kind" in HLS|DASH|MEDIA) if probe "$url" "$page" "$kind"; then ytdlp_download "$url" "$page" && return 0; [[ "$kind" == HLS || "$kind" == DASH ]] && ffmpeg_download "$url" "$page" && return 0; fi;; IFRAME|PLAYER|LINK) ytdlp_download "$url" "$page" && return 0;; esac; done < "$cand"; return 1; }
auto_download(){ local page="$1"; save_page "$page"; if [ "$DRY_RUN" = 1 ]; then analyze_url "$page"; return $?; fi; local work="$CACHE/plugin_$$"; mkdir -p "$work"; try_plugins "$page" "$page" "$work" && move_valid "$work" "$page" && return 0; ytdlp_download "$page" "$page" && return 0; auto_scan "$page"; local rc=$?; [ "$rc" -eq 0 ] || record_failed "$page" no_valid_media; return "$rc"; }
download_direct(){ need_tools || return; ask_url || return; auto_download "$INPUT_URL"; }
hls_download(){ need_tools || return; local u ref name; [ -s "$VERIFIED" ] || { ask_url || return; probe "$INPUT_URL" "${PAGE_URL:-}" AUTO || return 1; }; u=$(head -1 "$VERIFIED"); ref=''; [ -s "$VERIFIED_REF" ] && ref=$(head -1 "$VERIFIED_REF"); printf 'Tên file: '; read -r name; [ -n "$name" ] || name="media_$(date +%Y%m%d_%H%M%S)"; DRY_RUN=0; ffmpeg_download "$u" "$ref"; }
show_formats(){ need_tools || return; ask_url || return; yt-dlp -F "$INPUT_URL"; }
http_diag(){ ask_url || return; curl -ILsS --max-time 20 -A "$(get_ua)" "$INPUT_URL" | grep -Ei 'HTTP/|content-type:|content-length:|accept-ranges:|location:'|tail -12; }
check_tools(){ local x; for x in curl python yt-dlp ffmpeg ffprobe aria2c chromium N_m3u8DL-RE; do command -v "$x" >/dev/null 2>&1 && green "$x: OK" || yellow "$x: chưa cài"; done; }
update_tools(){ pkg update -y && pkg upgrade -y && pkg install -y curl python ffmpeg yt-dlp; }
show_report(){ [ -s "$CANDIDATES" ] && cat "$CANDIDATES" || yellow 'Chưa có báo cáo.'; }
show_history(){ [ -s "$HISTORY" ] && tail -n30 "$HISTORY" || yellow 'Chưa có lịch sử.'; }
parse_queue(){ local f="$1" out="$2"; : > "$out"; if [[ "$f" == *.json ]]; then python - "$f" > "$out" <<'PY'
import json,sys
x=json.load(open(sys.argv[1],encoding='utf8')); x=x.get('items',x) if isinstance(x,dict) else x
for v in x:
 if isinstance(v,str): print(v+'\tauto\t'+v)
 elif isinstance(v,dict) and v.get('url'): print(v['url']+'\t'+v.get('mode','auto')+'\t'+v.get('referer',v['url']))
PY
else while IFS=$'\t' read -r u m r; do case "$u" in ''|'#'*) continue;; esac; valid_url "$u" && printf '%s\t%s\t%s\n' "$u" "${m:-auto}" "${r:-$u}" >> "$out"; done < "$f"; fi; }
queue_run(){ local q="$1"; [ -f "$q" ] || { red 'Không tìm thấy queue.'; return 1; }; parse_queue "$q" "$CACHE/queue.tsv" || return 1; local u m r ok=0 fail=0; while IFS=$'\t' read -r u m r; do if [ "$m" = xray ]; then analyze_url "$u" && ok=$((ok+1)) || fail=$((fail+1)); else auto_download "$u" && ok=$((ok+1)) || fail=$((fail+1)); fi; done < "$CACHE/queue.tsv"; echo "Queue: $ok thành công, $fail thất bại."; [ "$fail" -eq 0 ]; }
report_success(){
  local url="$1" output="$2"
  if [ "$CLI_JSON" = 1 ]; then
    python - "$url" "$output" <<'PY'
import sys,json,datetime
print(json.dumps({"time":datetime.datetime.now().astimezone().isoformat(),"status":"ok","url":sys.argv[1],"output":sys.argv[2]},ensure_ascii=False))
PY
  fi
  if [ "$CLI_NOTIFY" = 1 ] && command -v termux-notification >/dev/null 2>&1; then
    termux-notification --title "dowvideo V12.0" --content "$(basename "$output")" 2>/dev/null || true
  fi
}
doctor(){
  echo "dowvideo V12.0 doctor"
  local x
  for x in bash curl python yt-dlp ffmpeg ffprobe sha256sum; do
    command -v "$x" >/dev/null 2>&1 && echo "[OK] $x: $(command -v "$x")" || echo "[MISSING] $x"
  done
  echo "OUT=$OUT"
  df -h "$OUT" 2>/dev/null | tail -1
  [ -f "$SCRIPT_DIR/src/dowvideo/xray.py" ] && echo "[OK] Python X-RAY" || echo "[MISSING] Python X-RAY"
  echo "HLS concurrent fragments=$CONCURRENT_FRAGS"
}
validate_all(){
  need_tools || return 1
  local f n=0 ok=0 bad=0 old_audio="$CLI_AUDIO" old_preset="$CLI_PRESET"
  while IFS= read -r -d '' f; do
    n=$((n+1))
    case "$f" in
      *.m4a|*.mp3|*.aac|*.flac) CLI_AUDIO=1; CLI_PRESET=audio;;
      *) CLI_AUDIO=0; CLI_PRESET=best;;
    esac
    if validate_file "$f"; then ok=$((ok+1)); else bad=$((bad+1)); yellow "Invalid: $f"; fi
  done < <(find "$OUT" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.m4a' -o -iname '*.mp3' -o -iname '*.aac' -o -iname '*.flac' \) -print0)
  CLI_AUDIO="$old_audio"; CLI_PRESET="$old_preset"
  echo "Đã kiểm tra $n tệp | hợp lệ $ok | lỗi $bad"
  [ "$bad" -eq 0 ]
}
url_type(){
  local p="$1"
  p=$(printf '%s' "$p" | cut -d '?' -f1)
  case "$p" in
    *.m3u8) echo HLS;;
    *.mpd) echo DASH;;
    *.mp4|*.mkv|*.webm|*.mov|*.m4v) echo VIDEO_FILE;;
    *.mp3|*.m4a|*.aac|*.flac|*.ogg|*.wav) echo AUDIO_FILE;;
    *) echo PAGE_OR_UNKNOWN;;
  esac
}
retry_failed(){
  [ -s "$FAILED_Q" ] || { yellow 'Không có URL thất bại.'; return 0; }
  local tmp="$CACHE/failed.retry" stamp url reason ok=0 bad=0
  : > "$tmp"
  while IFS=$'\t' read -r stamp url reason; do
    [ -n "$url" ] || continue
    if auto_download "$url"; then ok=$((ok+1)); else bad=$((bad+1)); printf '%s\t%s\t%s\n' "$stamp" "$url" "$reason" >> "$tmp"; fi
  done < "$FAILED_Q"
  mv "$tmp" "$FAILED_Q"
  echo "Thử lại: $ok thành công, $bad còn lỗi."
  [ "$bad" -eq 0 ]
}
run_wizard(){
  local v tmp
  echo '=== WIZARD dowvideo V12.0 ==='
  printf 'Output folder [%s]: ' "$OUT"; IFS= read -r v; [ -n "$v" ] && OUT="$v"
  printf 'HLS fragments 4..16 [%s]: ' "$CONCURRENT_FRAGS"; IFS= read -r v
  if [[ "$v" =~ ^[0-9]+$ ]]; then [ "$v" -lt 4 ] && v=4; [ "$v" -gt 16 ] && v=16; CONCURRENT_FRAGS="$v"; fi
  printf 'Minimum free MB [%s]: ' "$MIN_FREE_MB"; IFS= read -r v; [[ "$v" =~ ^[0-9]+$ ]] && MIN_FREE_MB="$v"
  printf 'Preset [best/1080p/720p/480p/worst/audio] [%s]: ' "$CLI_PRESET"; IFS= read -r v
  case "$v" in best|1080p|720p|480p|worst|audio) CLI_PRESET="$v";; esac
  printf 'Metadata [y/N]: '; IFS= read -r v; case "$v" in y|Y|yes) CLI_META=1;; n|N|no) CLI_META=0;; esac
  printf 'Android notification [y/N]: '; IFS= read -r v; case "$v" in y|Y|yes) CLI_NOTIFY=1;; n|N|no) CLI_NOTIFY=0;; esac
  mkdir -p "$OUT" "$CACHE" "$(dirname "$CONF")"; tmp="$CONF.tmp.$$"
  { printf '# dowvideo V12.0 config\n'; printf 'DOWVIDEO_OUT=%q\n' "$OUT"; printf 'DOWVIDEO_CONCURRENT_FRAGMENTS=%q\n' "$CONCURRENT_FRAGS"; printf 'DOWVIDEO_MIN_FREE_MB=%q\n' "$MIN_FREE_MB"; printf 'DOWVIDEO_DEFAULT_PRESET=%q\n' "$CLI_PRESET"; printf 'DOWVIDEO_META=%q\n' "$CLI_META"; printf 'DOWVIDEO_NOTIFY=%q\n' "$CLI_NOTIFY"; } > "$tmp"
  chmod 600 "$tmp" && mv "$tmp" "$CONF" && green "Đã lưu cấu hình: $CONF"
}
self_test(){
  local fail=0 tmp
  for x in bash python curl; do command -v "$x" >/dev/null 2>&1 && green "[OK] $x" || { red "[FAIL] $x"; fail=1; }; done
  tmp="$CACHE/selftest.$$"; mkdir -p "$tmp"
  printf '%s\n' '<video src="https://cdn.example.test/v.mp4"></video>' > "$tmp/test.html"
  _extract "$tmp/test.html" "https://example.test/watch" "$tmp/out.tsv" >/dev/null 2>&1 && grep -q 'v.mp4' "$tmp/out.tsv" && green '[OK] X-RAY' || { red '[FAIL] X-RAY'; fail=1; }
  printf abc > "$tmp/bad.mp4"
  if command -v ffprobe >/dev/null 2>&1; then validate_file "$tmp/bad.mp4" && { red '[FAIL] validator accepted junk'; fail=1; } || green '[OK] validator rejects junk'; else yellow '[SKIP] ffprobe unavailable'; fi
  rm -rf "$tmp"; [ "$fail" -eq 0 ] && green 'SELF-TEST PASS' || red 'SELF-TEST FAIL'; return "$fail"
}
show_current_settings(){
  printf 'APP=%s\nOUT=%s\nCACHE=%s\nCONF=%s\n' "$APP" "$OUT" "$CACHE" "$CONF"
  printf 'PRESET=%s AUDIO=%s META=%s NOTIFY=%s JSON=%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_META" "$CLI_NOTIFY" "$CLI_JSON"
  printf 'PROXY=%s COOKIES=%s RATE=%s JOBS=%s\n' "${CLI_PROXY:+set}" "${CLI_COOKIES:+set}" "${CLI_RATE:-unlimited}" "$CLI_JOBS"
  printf 'FRAGMENTS=%s MIN_FREE_MB=%s\n' "$CONCURRENT_FRAGS" "$MIN_FREE_MB"
  [ -f "$CONF" ] && { echo '--- config ---'; cat "$CONF"; } || echo 'Config chưa có.'
}
if [ -n "$SUBCMD" ]; then
  case "$SUBCMD" in
    inspect) valid_url "$CLI_URL" || { red 'Cần URL.'; exit 2; }; need_tools || exit 1; analyze_url "$CLI_URL"; exit $?;;
    fetch) valid_url "$CLI_URL" || { red 'Cần URL.'; exit 2; }; need_tools || exit 1; auto_download "$CLI_URL"; exit $?;;
    batch) [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }; need_tools || exit 1; queue_run "$CLI_QUEUE"; exit $?;;
    doctor) doctor; exit $?;;
    validate-all) need_tools || exit 1; validate_all; exit $?;;
    retry-failed) need_tools || exit 1; retry_failed; exit $?;;
    url-type) valid_url "$CLI_URL" || { red 'Cần URL.'; exit 2; }; url_type "$CLI_URL"; exit 0;;
    stats) show_stats; exit 0;;
    cleanup) cleanup_cache; exit $?;;
    wizard) run_wizard; exit $?;;
    self-test) self_test; exit $?;;
    install-deps) install_dependencies; exit $?;;
    update-self) self_update; exit $?;;
  esac
fi
if [ "$CLI_SELF_TEST" = 1 ]; then self_test; exit $?; fi
if [ "$NON_INTERACTIVE" = 1 ]; then [ "$CLI_STATS" = 1 ] && { show_stats; exit; }; [ "$CLI_CLEANUP" = 1 ] && { cleanup_cache; exit; }; need_tools || exit 1; [ -n "$CLI_QUEUE" ] && { queue_run "$CLI_QUEUE"; exit $?; }; [ -n "$CLI_URL" ] || { usage; exit 2; }; valid_url "$CLI_URL" || exit 2; if [ "$CLI_AUTO" = 1 ]; then auto_download "$CLI_URL"; else analyze_url "$CLI_URL"; fi; exit $?; fi
term_width(){ local w; w="$(tput cols 2>/dev/null || true)"; case "$w" in ""|*[!0-9]*) w=40;; esac; [ "$w" -gt 72 ] && w=72; [ "$w" -lt 32 ] && w=32; TERM_WIDTH="$w"; }
supports_color(){ [ "$NO_COLOR" != 1 ] && [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; }
paint(){ local code="$1"; shift; if supports_color; then printf "\033[%sm%s\033[0m" "$code" "$*"; else printf "%s" "$*"; fi; }
line(){ printf "%*s\n" "$TERM_WIDTH" "" | tr " " "─"; }
center(){ local t="$1" p=$(( (TERM_WIDTH-${#1})/2 )); [ "$p" -lt 0 ] && p=0; printf "%*s%s\n" "$p" "" "$t"; }
section(){ printf "\n"; paint "38;5;45;1" "▸ $1"; printf "\n"; }
item(){ printf "  "; paint "38;5;220;1" "$(printf "%02d" "$1")"; printf "  %s\n" "$2"; }
disk_free_mb(){ local k; k="$(df -Pk "$OUT" 2>/dev/null | awk 'NR==2 {print $4; exit}')"; case "$k" in ""|*[!0-9]*) printf "?";; *) awk -v k="$k" 'BEGIN{printf "%.0f",k/1024}';; esac; }
history_summary(){ awk -F "\t" '{n++;bytes+=$5;if($4=="ok")o++;else f++}END{printf "%d %d %d %.2f",n+0,o+0,f+0,bytes/1073741824}' "$HISTORY" 2>/dev/null; }
menu_status(){ local free summary total ok fail gb failed; free="$(disk_free_mb)"; summary="$(history_summary)"; read -r total ok fail gb <<< "$summary"; failed="$(wc -l < "$FAILED_Q" 2>/dev/null | tr -d " ")"; [ -n "$failed" ] || failed=0; printf "  "; paint "38;5;45" "●"; printf "  "; paint "1" "SYSTEM OVERVIEW"; printf "\n"; printf "  Storage     %s MB free\n" "$free"; printf "  Downloads   %s  |  " "$total"; paint "38;5;82" "OK $ok"; printf "  |  "; paint "38;5;203" "ERR $fail"; printf "  |  Failed queue %s\n" "$failed"; printf "  Preset      %s  |  Audio %s  |  Meta %s\n" "$CLI_PRESET" "$CLI_AUDIO" "$CLI_META"; printf "  HLS         %s fragments  |  Notify %s\n" "$CONCURRENT_FRAGS" "$CLI_NOTIFY"; printf "  Output      %s\n" "$OUT"; printf "  Used total  %s GB\n" "$gb"; }
clear_screen(){ if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then printf "\033[H\033[2J"; fi; }
render_menu(){ term_width; clear_screen; printf "\n"; line; center "D O W V I D E O"; center "V12.0  •  TERMUX EDITION"; line; menu_status; line; section "ANALYZE"; item 1 "X-RAY page scanner"; item 2 "Verify media candidate"; item 10 "HTTP diagnostics"; item 18 "URL type detector"; section "DOWNLOAD"; item 3 "Smart AUTO download"; item 4 "Verified HLS / DASH"; item 5 "Format browser"; item 11 "Batch queue · sequential"; section "LIBRARY & MAINTENANCE"; item 8 "Candidate report"; item 12 "Download history"; item 13 "Statistics"; item 14 "Clean temporary cache"; item 16 "Validate downloaded files"; item 17 "Retry failed URLs"; section "TOOLS & PREFERENCES"; item 6 "Dependency checker"; item 7 "Update Termux packages"; item 9 "Optional tools"; item 15 "System doctor"; item 19 "Quality preset"; item 20 "Audio-only mode"; item 21 "Metadata sidecar"; item 22 "Android notifications"; item 23 "Setup wizard"; item 24 "Run self-test"; item 25 "View configuration"; item 26 "Install dependencies"; item 27 "Update dowvideo"; line; printf "  "; paint "38;5;82;1" "00"; printf "  Exit\n"; line; printf "\n  "; paint "1;38;5;45" "SELECT"; printf "  [00-27]  › "; }
show_history(){ [ -s "$HISTORY" ] || { yellow "Chưa có lịch sử."; return; }; tail -n 30 "$HISTORY"; }
show_report(){ [ -s "$CANDIDATES" ] && cat "$CANDIDATES" || yellow "Chưa có báo cáo."; }
check_tools(){ local x miss=0; for x in bash curl python yt-dlp ffmpeg ffprobe sha256sum; do if command -v "$x" >/dev/null 2>&1; then paint "38;5;82" "●"; printf " %s  %s\n" "$x" "$(command -v "$x")"; else paint "38;5;203" "●"; printf " %s  MISSING\n" "$x"; miss=1; fi; done; return "$miss"; }
install_dependencies(){ command -v pkg >/dev/null 2>&1 || { red "Lệnh pkg chỉ có trên Termux."; return 1; }; pkg update -y && pkg install -y git bash curl python ffmpeg yt-dlp coreutils; }
self_update(){ command -v git >/dev/null 2>&1 || { red "Cần cài git trước."; return 1; }; local root branch dirty; root="$SCRIPT_DIR"; git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || { red "Thư mục không phải Git clone."; return 1; }; branch="$(git -C "$root" branch --show-current)"; [ "$branch" = "feature/dowvideo-v11.0-modern-menu" ] || { red "Nhánh hiện tại là $branch; không tự đổi nhánh."; return 1; }; dirty="$(git -C "$root" status --porcelain)"; [ -z "$dirty" ] || { red "Có chỉnh sửa cục bộ; hãy sao lưu trước khi cập nhật."; return 1; }; git -C "$root" pull --ff-only origin "$branch"; }
doctor(){ echo "$APP doctor"; check_tools || true; echo "Output: $OUT"; echo "Free: $(disk_free_mb) MB"; df -h "$OUT" 2>/dev/null | tail -1 || true; [ -f "$SCRIPT_DIR/src/dowvideo/xray.py" ] && echo "[OK] Python X-RAY" || echo "[MISSING] Python X-RAY"; [ -w "$OUT" ] && echo "[OK] Output writable" || echo "[MISSING] Output not writable"; echo "HLS fragments=$CONCURRENT_FRAGS"; }
run_menu(){ local choice; while true; do render_menu; IFS= read -r choice || exit 0; case "$choice" in 1) analyze_page; pause;; 2) verify_candidate; pause;; 3) download_direct; pause;; 4) hls_download; pause;; 5) show_formats; pause;; 6) check_tools; pause;; 7) update_tools; pause;; 8) show_report; pause;; 9) check_tools; pause;; 10) http_diag; pause;; 11) printf "Queue file: "; IFS= read -r q; queue_run "$q"; pause;; 12) show_history; pause;; 13) show_stats; pause;; 14) cleanup_cache; pause;; 15) doctor; pause;; 16) validate_all; pause;; 17) need_tools && retry_failed; pause;; 18) printf "URL: "; IFS= read -r u; url_type "$u"; pause;; 19) printf "Preset: "; IFS= read -r p; case "$p" in best|1080p|720p|480p|worst) CLI_PRESET="$p"; CLI_AUDIO=0;; audio) CLI_PRESET=audio; CLI_AUDIO=1;; *) red "Preset không hợp lệ.";; esac; pause;; 20) if [ "$CLI_AUDIO" = 1 ]; then CLI_AUDIO=0; [ "$CLI_PRESET" = audio ] && CLI_PRESET=best; else CLI_AUDIO=1; fi; echo "Audio-only=$CLI_AUDIO"; pause;; 21) [ "$CLI_META" = 1 ] && CLI_META=0 || CLI_META=1; echo "Metadata=$CLI_META"; pause;; 22) [ "$CLI_NOTIFY" = 1 ] && CLI_NOTIFY=0 || CLI_NOTIFY=1; echo "Notify=$CLI_NOTIFY"; pause;; 23) run_wizard; pause;; 24) self_test; pause;; 25) show_current_settings; pause;; 26) install_dependencies; pause;; 27) self_update; pause;; 0|00) exit 0;; *) red "Lựa chọn không hợp lệ."; sleep 1;; esac; done; }
run_menu
