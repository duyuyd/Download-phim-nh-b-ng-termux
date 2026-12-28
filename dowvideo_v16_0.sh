#!/data/data/com.termux/files/usr/bin/bash
# dowvideo V16.0.0
# Public/authorized media downloader for Termux.
# No CAPTCHA, DRM, login, or access-control bypass.
set -u
umask 077
APP='dowvideo V16.0.0'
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
CLI_SUBS=0 CLI_CHAPTERS=0 CLI_RESUME=1 USE_NM3U8=0 USE_ARIA2=0 EMBED_META=0 USE_FLOCK=1 ADAPTIVE_FRAGS="${DOWVIDEO_ADAPTIVE_FRAGS:-1}" PLAN_ONLY=0 TRACE_REDIRECTS=0 VERIFY_TYPES=0 WATCH_INTERVAL=300 WATCH_COUNT=0 WATCH_POSITION=0 SUPPRESS_FAILED=0
PRESET_SET=0 AUDIO_SET=0 META_SET=0 NOTIFY_SET=0
PAGE_URL='' INPUT_URL='' UA_IDX=0 SUBCMD='' NO_COLOR="${NO_COLOR:-0}"
UA_POOL=(
'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36'
'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Mobile Safari/537.36'
'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36')
usage(){
cat <<'HELP'
dowvideo V16.0.0 - Termux Media Manager

CÁCH DÙNG:
  bash dowvideo_v16_0.sh                    Mở menu
  bash dowvideo_v16_0.sh fetch URL          Tự phân tích và tải
  bash dowvideo_v16_0.sh inspect URL        X-RAY phân tích trang
  bash dowvideo_v16_0.sh batch FILE         Tải queue TSV/JSON, có resume
  bash dowvideo_v16_0.sh queue-check FILE  Kiểm tra queue, không tải
  bash dowvideo_v16_0.sh watch URL [SEC] [N] Theo dõi nguồn và thử lại
  bash dowvideo_v16_0.sh plan URL           Xem kế hoạch, không tải
  bash dowvideo_v16_0.sh resume             Xem queue có thể tiếp tục
  bash dowvideo_v16_0.sh doctor             Kiểm tra môi trường
  bash dowvideo_v16_0.sh install-optional   Cài Node, Chromium, N_m3u8DL-RE
  bash dowvideo_v16_0.sh self-test          Kiểm tra chức năng
  bash dowvideo_v16_0.sh validate-all      Kiểm tra tệp bằng FFprobe
  bash dowvideo_v16_0.sh retry-failed       Thử lại URL lỗi
  bash dowvideo_v16_0.sh stats|cleanup|wizard|url-type|install-optional

TÙY CHỌN:
  --preset best|1080p|720p|480p|worst|audio
  --audio-only --subs --chapters --no-resume --adaptive
  --watch SEC --proxy URL --cookies FILE --rate 2M --retries N
  --meta --embed-metadata --json --notify --template FMT --jobs N
  --nm3u8dl --aria2 --flock|--no-flock --adaptive-probe
  --redirects --verify-types --plan --dry-run --no-menu --no-color
  --config FILE --plugin-dir DIR --log FILE --log-format text|json
  --version --help

QUEUE:
  TSV: mỗi dòng URL [TAB mode [TAB referer]]
  JSON: mảng URL hoặc {"items":[{"url":"...","mode":"auto"}]}
  Resume dựa trên hash nội dung queue; đổi nội dung file sẽ tạo phiên mới.
  Queue chạy tuần tự để ổn định trên Android; --jobs không bật tải song song.

AN TOÀN:
  Chỉ tải media công khai hoặc nội dung bạn có quyền truy cập.
  Không vượt CAPTCHA, DRM, đăng nhập hoặc cơ chế kiểm soát truy cập.
HELP
}
# Parse command and arguments once; watch positional arguments are captured here.
if [ "$#" -gt 0 ]; then
  case "$1" in
    inspect|fetch|batch|doctor|validate-all|retry-failed|url-type|stats|cleanup|wizard|self-test|watch|plan|resume|queue-check|install-optional)
      SUBCMD="$1"; shift;;
  esac
fi
while [ "$#" -gt 0 ]; do
  case "$1" in
    --version) echo "$APP"; exit 0;;
    --help|-h) usage; exit 0;;
    --no-color) NO_COLOR=1;;
    --dry-run) DRY_RUN=1;;
    --plan) PLAN_ONLY=1;;
    --no-menu) NON_INTERACTIVE=1;;
    --auto) CLI_AUTO=1;;
    --stats) CLI_STATS=1;;
    --cleanup) CLI_CLEANUP=1;;
    --no-resume) CLI_RESUME=0;;
    --subs) CLI_SUBS=1;;
    --chapters) CLI_CHAPTERS=1;;
    --adaptive) ADAPTIVE_FRAGS=1;;
    --adaptive-probe) ADAPTIVE_FRAGS=2;;
    --nm3u8dl) USE_NM3U8=1;;
    --no-nm3u8dl) USE_NM3U8=0;;
    --aria2) USE_ARIA2=1;;
    --no-aria2) USE_ARIA2=0;;
    --embed-metadata) EMBED_META=1;;
    --no-embed-metadata) EMBED_META=0;;
    --flock) USE_FLOCK=1;;
    --no-flock) USE_FLOCK=0;;
    --redirects) TRACE_REDIRECTS=1;;
    --verify-types) VERIFY_TYPES=1;;
    --watch) shift; WATCH_INTERVAL="${1:-300}";;
    --watch=*) WATCH_INTERVAL="${1#*=}";;
    --url) shift; CLI_URL="${1:-}";;
    --url=*) CLI_URL="${1#*=}";;
    --queue) shift; CLI_QUEUE="${1:-}";;
    --queue=*) CLI_QUEUE="${1#*=}";;
    --jobs) shift; CLI_JOBS="${1:-1}";;
    --jobs=*) CLI_JOBS="${1#*=}";;
    --proxy) shift; CLI_PROXY="${1:-}";;
    --proxy=*) CLI_PROXY="${1#*=}";;
    --cookies) shift; CLI_COOKIES="${1:-}";;
    --cookies=*) CLI_COOKIES="${1#*=}";;
    --rate) shift; CLI_RATE="${1:-}";;
    --rate=*) CLI_RATE="${1#*=}";;
    --retries) shift; MAX_RETRIES="${1:-8}";;
    --retries=*) MAX_RETRIES="${1#*=}";;
    --preset) shift; CLI_PRESET="${1:-best}"; PRESET_SET=1;;
    --preset=*) CLI_PRESET="${1#*=}"; PRESET_SET=1;;
    --audio-only) CLI_AUDIO=1; CLI_PRESET=audio; AUDIO_SET=1; PRESET_SET=1;;
    --template) shift; CLI_TEMPLATE="${1:-}";;
    --template=*) CLI_TEMPLATE="${1#*=}";;
    --meta) CLI_META=1; META_SET=1;;
    --json) CLI_JSON=1;;
    --notify) CLI_NOTIFY=1; NOTIFY_SET=1;;
    --log) shift; LOG_FILE="${1:-}";;
    --log=*) LOG_FILE="${1#*=}";;
    --log-format) shift; LOG_FORMAT="${1:-text}";;
    --log-format=*) LOG_FORMAT="${1#*=}";;
    --config) shift; CONF="${1:-}";;
    --config=*) CONF="${1#*=}";;
    --plugin-dir) shift; PLUGIN_DIR="${1:-}";;
    --plugin-dir=*) PLUGIN_DIR="${1#*=}";;
    -* ) echo "Tham số không rõ: $1" >&2; usage; exit 2;;
    *)
      case "$SUBCMD" in
        batch|queue-check) [ -n "$CLI_QUEUE" ] || CLI_QUEUE="$1";;
        watch)
          WATCH_POSITION=$((WATCH_POSITION+1))
          case "$WATCH_POSITION" in
            1) CLI_URL="$1";;
            2) WATCH_INTERVAL="$1";;
            3) WATCH_COUNT="$1";;
            *) echo "Tham số watch thừa: $1" >&2; exit 2;;
          esac;;
        plan|inspect|fetch|url-type) [ -n "$CLI_URL" ] || CLI_URL="$1";;
        *) [ -n "$CLI_URL" ] || CLI_URL="$1";;
      esac;;
  esac
  shift
done
case "$SUBCMD" in
  watch)
    [ -n "$CLI_URL" ] || { echo 'Cần URL cho watch.' >&2; exit 2; }
    case "$WATCH_INTERVAL" in ''|*[!0-9]*) echo 'Watch interval phải là số giây.' >&2; exit 2;; esac
    [ "$WATCH_INTERVAL" -ge 30 ] || { echo 'Watch interval tối thiểu 30 giây.' >&2; exit 2; }
    case "$WATCH_COUNT" in ''|*[!0-9]*) echo 'Watch count phải là số nguyên >= 0.' >&2; exit 2;; esac;;
  plan) [ -n "$CLI_URL" ] || { echo 'Cần URL cho plan.' >&2; exit 2; };;
esac
if [ -n "$SUBCMD" ] || [ -n "$CLI_URL" ] || [ -n "$CLI_QUEUE" ] || [ "$CLI_STATS" = 1 ] || [ "$CLI_CLEANUP" = 1 ] || [ "$PLAN_ONLY" = 1 ]; then NON_INTERACTIVE=1; fi
case "$LOG_FORMAT" in text|json) ;; *) echo 'log-format must be text or json' >&2; exit 2;; esac
case "$CLI_PRESET" in best|1080p|720p|480p|worst|audio) ;; *) echo 'Invalid preset' >&2; exit 2;; esac
case "$MAX_RETRIES" in ''|*[!0-9]*|0) MAX_RETRIES=8;; esac
[ "$MAX_RETRIES" -gt 20 ] && MAX_RETRIES=20
case "$CLI_JOBS" in ''|*[!0-9]*|0) CLI_JOBS=1;; esac
[ "$CLI_JOBS" -gt 4 ] && CLI_JOBS=4
if [ -n "$CLI_RATE" ] && ! [[ "$CLI_RATE" =~ ^[0-9]+([KkMmGg])?$ ]]; then echo 'Rate không hợp lệ (ví dụ 2M, 500K).' >&2; exit 2; fi
if [ -n "$CLI_PROXY" ] && ! [[ "$CLI_PROXY" =~ ^(http|https|socks5|socks5h):// ]]; then echo 'Proxy URL không hợp lệ.' >&2; exit 2; fi
if [ -n "$CLI_COOKIES" ] && [ ! -r "$CLI_COOKIES" ]; then echo 'Không đọc được cookies file.' >&2; exit 2; fi
case "$CONCURRENT_FRAGS" in ''|*[!0-9]*) CONCURRENT_FRAGS=12;; esac
[ "$CONCURRENT_FRAGS" -lt 4 ] && CONCURRENT_FRAGS=4
[ "$CONCURRENT_FRAGS" -gt 16 ] && CONCURRENT_FRAGS=16
mkdir -p "$CACHE" "$BASE" "$(dirname "$CONF")" "$(dirname "$HISTORY")"
[ -f "$CONF" ] && . "$CONF"
if [ "$PRESET_SET" = 0 ] && [ -n "${DOWVIDEO_DEFAULT_PRESET:-}" ]; then CLI_PRESET="$DOWVIDEO_DEFAULT_PRESET"; fi
if [ "$AUDIO_SET" = 0 ] && [ "${DOWVIDEO_AUDIO:-0}" = 1 ]; then CLI_AUDIO=1; fi
if [ "$META_SET" = 0 ] && [ "${DOWVIDEO_META:-0}" = 1 ]; then CLI_META=1; fi
if [ "$NOTIFY_SET" = 0 ] && [ "${DOWVIDEO_NOTIFY:-0}" = 1 ]; then CLI_NOTIFY=1; fi
[ -n "${DOWVIDEO_SUBS:-}" ] && [ "$CLI_SUBS" = 0 ] && CLI_SUBS="$DOWVIDEO_SUBS"
[ -n "${DOWVIDEO_CHAPTERS:-}" ] && [ "$CLI_CHAPTERS" = 0 ] && CLI_CHAPTERS="$DOWVIDEO_CHAPTERS"
[ -n "${DOWVIDEO_RESUME:-}" ] && CLI_RESUME="$DOWVIDEO_RESUME"
[ -n "${DOWVIDEO_ADAPTIVE_FRAGS:-}" ] && ADAPTIVE_FRAGS="$DOWVIDEO_ADAPTIVE_FRAGS"
[ -n "${DOWVIDEO_USE_NM3U8:-}" ] && USE_NM3U8="$DOWVIDEO_USE_NM3U8"
[ -n "${DOWVIDEO_USE_ARIA2:-}" ] && USE_ARIA2="$DOWVIDEO_USE_ARIA2"
[ -n "${DOWVIDEO_EMBED_META:-}" ] && EMBED_META="$DOWVIDEO_EMBED_META"
[ -n "${DOWVIDEO_USE_FLOCK:-}" ] && USE_FLOCK="$DOWVIDEO_USE_FLOCK"
[ -n "${DOWVIDEO_OUT:-}" ] && OUT="$DOWVIDEO_OUT"
[ ! -d "$HOME/storage/downloads" ] && [ -z "${DOWVIDEO_OUT:-}" ] && OUT="$BASE"
mkdir -p "$OUT" "$CACHE/jobs" "$(dirname "$FAILED_Q")"
HTML="$CACHE/page.html" CANDIDATES="$CACHE/candidates.tsv" VERIFIED="$CACHE/verified_url.txt" VERIFIED_REF="$CACHE/verified_referer.txt"
[ -s "$CACHE/page_url.txt" ] && PAGE_URL="$(head -n1 "$CACHE/page_url.txt")"
if [ -n "$CLI_PROXY" ]; then export HTTP_PROXY="$CLI_PROXY" HTTPS_PROXY="$CLI_PROXY" http_proxy="$CLI_PROXY" https_proxy="$CLI_PROXY"; fi
if [ -t 1 ] && [ "$NO_COLOR" != 1 ] && [ "${TERM:-dumb}" != dumb ]; then
  red(){ printf '\033[31m%s\033[0m\n' "$*" >&2; }
  green(){ printf '\033[32m%s\033[0m\n' "$*"; }
  yellow(){ printf '\033[33m%s\033[0m\n' "$*"; }
  blue(){ printf '\033[36m%s\033[0m\n' "$*"; }
else
  red(){ printf '%s\n' "$*" >&2; }
  green(){ printf '%s\n' "$*"; }
  yellow(){ printf '%s\n' "$*"; }
  blue(){ printf '%s\n' "$*"; }
fi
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
BLOCK_KIND=''
BLOCK_MESSAGE=''
classify_access_block(){
  local body="$1" headers="$2" code="$3" combined=''
  [ -f "$body" ] && combined="$(head -c 524288 "$body" 2>/dev/null)"
  [ -f "$headers" ] && combined="$combined
$(tail -c 65536 "$headers" 2>/dev/null)"
  BLOCK_KIND=''; BLOCK_MESSAGE=''
  if grep -Eiq 'captcha|verify you are human|human verification|hcaptcha|recaptcha|turnstile' <<< "$combined"; then
    BLOCK_KIND='CAPTCHA'
    BLOCK_MESSAGE='Nguồn yêu cầu CAPTCHA. Hãy xác minh trực tiếp trên trang chính thức; DowVideo không giải hoặc vượt CAPTCHA.'
  elif grep -Eiq 'widevine|playready|fairplay|encrypted.?media|content.?protection|drm|license acquisition|license server|pssh' <<< "$combined"; then
    BLOCK_KIND='DRM'
    BLOCK_MESSAGE='Nguồn có dấu hiệu bảo vệ DRM. Hãy dùng ứng dụng/trình phát chính thức được cấp quyền; DowVideo không gỡ DRM.'
  elif grep -Eiq 'sign[ -]?in required|log[ -]?in required|authentication required|unauthorized|session expired|account required|members only' <<< "$combined" || [ "$code" = 401 ]; then
    BLOCK_KIND='LOGIN'
    BLOCK_MESSAGE='Nguồn yêu cầu đăng nhập hoặc phiên đã hết hạn. Hãy đăng nhập trực tiếp trên nền tảng và dùng phương thức tải được cho phép.'
  elif grep -Eiq 'access denied|forbidden|not authorized|permission denied|geo.?restricted|geoblocked' <<< "$combined" || [ "$code" = 403 ]; then
    BLOCK_KIND='ACCESS'
    BLOCK_MESSAGE='Máy chủ từ chối truy cập. Hãy kiểm tra quyền hoặc liên hệ chủ nội dung; DowVideo không né giới hạn.'
  fi
  [ -n "$BLOCK_KIND" ]
}
show_access_block(){
  red "ACCESS GUARD [$1]"
  yellow "$2"
  yellow 'Đã dừng retry/fallback để tránh lặp yêu cầu vào nguồn bị bảo vệ.'
}
valid_url(){ case "${1:-}" in http://*|https://*) return 0;; *) return 1;; esac; }
ask_url(){ if [ "$NON_INTERACTIVE" = 1 ] && [ -n "$CLI_URL" ]; then INPUT_URL="$CLI_URL"; else printf 'Dán URL: '; IFS= read -r INPUT_URL; fi; valid_url "$INPUT_URL" || { red 'URL không hợp lệ.'; return 1; }; }
get_ua(){ local n=${#UA_POOL[@]}; printf '%s' "${UA_POOL[$((UA_IDX%n))]}"; UA_IDX=$((UA_IDX+1)); }
save_page(){ PAGE_URL="$1"; printf '%s\n' "$1" > "$CACHE/page_url.txt"; }
append_locked(){
  local file="$1" line="$2" lockdir i=0
  mkdir -p "$(dirname "$file")" || return 1
  (
    if [ "$USE_FLOCK" = 1 ] && command -v flock >/dev/null 2>&1; then
      exec 9>>"$file.lock"
      flock -x 9 || exit 1
      printf '%s\n' "$line" >> "$file"
    else
      lockdir="$file.lockdir"
      while ! mkdir "$lockdir" 2>/dev/null; do
        i=$((i+1)); [ "$i" -le 100 ] || exit 1
        sleep 0.05
      done
      printf '%s\n' "$line" >> "$file"
      rmdir "$lockdir" 2>/dev/null || true
    fi
  )
}
record(){ append_locked "$HISTORY" "$(printf '%s\t%s\t%s\t%s\t%s\t%s' "$(date -Iseconds 2>/dev/null)" "${1//
record_failed(){ append_locked "$FAILED_Q" "$(printf '%s\t%s\t%s' "$(date -Iseconds 2>/dev/null)" "$1" "$2")" || { red 'Không khóa được failed queue.'; return 1; }; }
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
analyze_url(){
  local page="$1" code
  save_page "$page"
  [ "$TRACE_REDIRECTS" = 1 ] && trace_redirects "$page"
  echo '[1/3] Đọc HTML công khai...'
  code="$(curl -LsS --compressed --max-time 30 -A "$(get_ua)" -D "$CACHE/page_headers.txt" -o "$HTML" -w '%{http_code}' "$page" 2>/dev/null)" || code=ERR
  if classify_access_block "$HTML" "$CACHE/page_headers.txt" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    record_failed "$page" "blocked_$BLOCK_KIND"
    return 3
  fi
  case "$code" in 2*) ;; *) red "Không lấy được HTML (HTTP $code)."; return 1;; esac
  echo '[2/3] Trích xuất ứng viên media...'
  _extract "$HTML" "$page" "$CANDIDATES" || return 1
  echo '[3/3] Hoàn tất: '"$CANDIDATES"
}
probe(){ local url="$1" ref="$2" kind="$3" body="$CACHE/probe.body" hdr="$CACHE/probe.hdr" code ctype; : > "$body"; : > "$hdr"; if [[ "$kind" == HLS || "$kind" == DASH ]]; then code=$(curl -LsS --compressed --max-time 20 --range 0-65535 -A "$(get_ua)" -e "$ref" -D "$hdr" -o "$body" -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; else code=$(curl -ILsS --max-time 15 -A "$(get_ua)" -e "$ref" -D "$hdr" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; fi; ctype=$(grep -i '^content-type:' "$hdr" | tail -1 | tr -d '\r'); echo "HTTP $code ${ctype:-}";
  if classify_access_block "$body" "$hdr" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    return 3
  fi
  if [ "$VERIFY_TYPES" = 1 ] && [[ "$code" == 2* ]]; then
    case "$kind" in
      MEDIA) [[ "$ctype" =~ ^(video/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải video: ${ctype:-unknown}"; return 1; };;
      AUDIO) [[ "$ctype" =~ ^(audio/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải audio: ${ctype:-unknown}"; return 1; };;
    esac
  fi
  if head -c 8192 "$body" | grep -q '^#EXTM3U'; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if grep -Eqi '<MPD([ >])' "$body"; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if [[ "$code" == 2* ]] && [[ "$ctype" =~ (video/|octet-stream) ]]; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; return 1; }
verify_candidate(){ [ -s "$CANDIDATES" ] || { red 'Chạy mục 1 trước.'; return 1; }; awk -F '\t' '{printf "%2d. %-24s %-7s %s\n",NR,$1,$2,$4}' "$CANDIDATES"; printf 'Chọn số: '; read -r n; [[ "$n" =~ ^[0-9]+$ ]] || return 1; IFS=$'\t' read -r status kind where url < <(sed -n "${n}p" "$CANDIDATES"); [[ "$status" == PLACEHOLDER* ]] && { red 'Placeholder.'; return 1; }; probe "$url" "${PAGE_URL:-}" "$kind"; }
fingerprint(){ local f="$1" s h t; s=$(wc -c < "$f"|tr -d ' '); h=$(head -c 1048576 "$f"|sha256sum|awk '{print $1}'); t=$(tail -c 1048576 "$f"|sha256sum|awk '{print $1}'); printf '%s:%s:%s' "$s" "$h" "$t"; }
validate_file(){ local f="$1" s d v; [ -s "$f" ] || return 1; s=$(wc -c < "$f"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null|head -1); if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then v=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); else v=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); fi; [ -n "$v" ] && [ -n "$d" ] && [ "$s" -ge "$MIN_SIZE" ] && awk -v d="$d" -v m="$MIN_DURATION" 'BEGIN{exit !(d>=m)}'; }
unique_dest(){ local stem="$1" ext="$2" n=0 p; while :; do p="$OUT/$stem${n:+_$n}.$ext"; [ -e "$p" ] || { printf '%s' "$p"; return; }; n=$((n+1)); done; }
move_valid(){ local work="$1" src="$2" f dest fp; while IFS= read -r -d '' f; do if validate_file "$f"; then fp=$(fingerprint "$f"); if grep -Fq "$fp" "$FP_FILE" 2>/dev/null; then yellow 'Fingerprint đã từng xuất hiện; vẫn giữ bản tải mới để tránh xóa nhầm.'; fi; dest=$(unique_dest "$(basename "${f%.*}")" "${f##*.}"); mv "$f" "$dest" || return 1; append_locked "$FP_FILE" "$(printf '%s\t%s' "$fp" "$dest")" || yellow 'Không ghi được fingerprint.'; local s d; s=$(wc -c < "$dest"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dest" 2>/dev/null|head -1); record "$src" "$dest" ok "$s" "$d"; if [ "$CLI_META" = 1 ]; then local info="${f%.*}.info.json" target="${dest%.*}.info.json"; [ -f "$info" ] && mv "$info" "$target"; fi; green "Đã lưu video hợp lệ: $dest"; report_success "$src" "$dest"; return 0; fi; yellow "Loại tệp không hợp lệ: $(basename "$f")"; rm -f "$f"; done < <(find "$work" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.ts' -o -iname '*.m4a' -o -iname '*.mp3' \) -print0); return 1; }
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
adaptive_fragments(){
  local url="$1" elapsed
  [ "$ADAPTIVE_FRAGS" = 1 ] || { printf '%s' "$CONCURRENT_FRAGS"; return 0; }
  # Measure time-to-first-byte against the actual source, not an unrelated host.
  elapsed="$(curl -L -sS --range 0-4095 --max-filesize 65536 -o /dev/null -w '%{time_starttransfer}' --max-time 8 "$url" 2>/dev/null)" || elapsed=''
  case "$elapsed" in ''|*[!0-9.]*) printf '%s' "$CONCURRENT_FRAGS"; return 0;; esac
  if awk -v t="$elapsed" 'BEGIN{exit !(t>4.0)}'; then
    printf '4'
  elif awk -v t="$elapsed" 'BEGIN{exit !(t>2.0)}'; then
    local half=$((CONCURRENT_FRAGS/2)); [ "$half" -lt 4 ] && half=4; printf '%s' "$half"
  else
    printf '%s' "$CONCURRENT_FRAGS"
  fi
}
ytdlp_download(){
  local url="$1" ref="$2" key work rc try=1 tmpl fmt frags
  key=$(printf '%s' "$url"|sha256sum|awk '{print substr($1,1,20)}')
  work="$CACHE/jobs/$key"; mkdir -p "$work"
  [ "$DRY_RUN" = 1 ] && { echo "[DRY-RUN] yt-dlp $url"; return 0; }
  check_disk || return 1
  tmpl="$CLI_TEMPLATE"; [ -n "$tmpl" ] || tmpl='%(title).150B [%(id)s].%(ext)s'
  case "$tmpl" in *'/'*) red 'Template cannot contain path separators'; return 1;; esac
  fmt=$(format_selector)
  frags="$(adaptive_fragments "$url")"
  local -a a
  a=(--no-warnings --no-playlist --no-overwrites --progress
     --retries "$MAX_RETRIES" --fragment-retries "$MAX_RETRIES"
     --retry-sleep 1 --socket-timeout 25 --concurrent-fragments "$frags"
     --buffer-size 32K -f "$fmt" -o "$work/$tmpl")
  [ -n "$ref" ] && a+=(--referer "$ref")
  [ -n "$CLI_COOKIES" ] && [ -f "$CLI_COOKIES" ] && a+=(--cookies "$CLI_COOKIES")
  [ -n "$CLI_PROXY" ] && a+=(--proxy "$CLI_PROXY")
  [ -n "$CLI_RATE" ] && a+=(--limit-rate "$CLI_RATE")
  [ "$CLI_META" = 1 ] && a+=(--write-info-json)
  [ "$CLI_SUBS" = 1 ] && a+=(--write-subs --write-auto-subs --sub-langs 'vi,en' --embed-subs)
  [ "$CLI_CHAPTERS" = 1 ] && a+=(--split-chapters)
  [ "$CLI_RESUME" = 0 ] && a+=(--no-continue)
  if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then
    a+=(-x --audio-format m4a --audio-quality 0)
  else
    a+=(--merge-output-format mp4)
  fi
  while [ "$try" -le 3 ]; do
    echo "[TURBO] lần $try/3 | fragments=$frags | preset=$CLI_PRESET | resume=$CLI_RESUME | subs=$CLI_SUBS | chapters=$CLI_CHAPTERS"
    yt-dlp "${a[@]}" "$url" 2>&1 | tee "$work/yt-dlp.log"
    rc=${PIPESTATUS[0]}
    if grep -Eiq 'captcha|verify you are human|hcaptcha|recaptcha|turnstile|widevine|playready|fairplay|drm|license acquisition|sign[ -]?in required|log[ -]?in required|authentication required|http error 401|http error 403|access denied|forbidden' "$work/yt-dlp.log"; then
      if classify_access_block "$work/yt-dlp.log" '' ''; then
        show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
      else
        red 'Nguồn có dấu hiệu bị giới hạn truy cập; đã dừng fallback/retry.'
      fi
      record_failed "$url" access_guard
      return 3
    fi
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
auto_download(){ local page="$1"; save_page "$page"; if [ "$DRY_RUN" = 1 ]; then analyze_url "$page"; return $?; fi; local work="$CACHE/plugin_$$"; mkdir -p "$work"; try_plugins "$page" "$page" "$work" && move_valid "$work" "$page" && return 0; ytdlp_download "$page" "$page" && return 0; auto_scan "$page"; local rc=$?; [ "$rc" -eq 0 ] || [ "$SUPPRESS_FAILED" = 1 ] || record_failed "$page" no_valid_media; return "$rc"; }
download_direct(){ need_tools || return; ask_url || return; auto_download "$INPUT_URL"; }
hls_download(){ need_tools || return; local u ref name; [ -s "$VERIFIED" ] || { ask_url || return; probe "$INPUT_URL" "${PAGE_URL:-}" AUTO || return 1; }; u=$(head -1 "$VERIFIED"); ref=''; [ -s "$VERIFIED_REF" ] && ref=$(head -1 "$VERIFIED_REF"); printf 'Tên file: '; read -r name; [ -n "$name" ] || name="media_$(date +%Y%m%d_%H%M%S)"; DRY_RUN=0; ffmpeg_download "$u" "$ref"; }
show_formats(){ need_tools || return; ask_url || return; yt-dlp -F "$INPUT_URL"; }
http_diag(){ ask_url || return; curl -ILsS --max-time 20 -A "$(get_ua)" "$INPUT_URL" | grep -Ei 'HTTP/|content-type:|content-length:|accept-ranges:|location:'|tail -12; }
check_tools(){
  local x missing=0
  echo '=== Công cụ BẮT BUỘC ==='
  for x in bash curl python yt-dlp ffmpeg ffprobe sha256sum; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[OK] $x: $(command -v "$x")"
    else
      red "[THIẾU] $x"
      missing=1
    fi
  done
  [ "$missing" -eq 0 ] && green 'Đã đủ công cụ bắt buộc.' || yellow 'Chọn mục 07 để cài/cập nhật các gói cơ bản.'
}
check_optional_tools(){
  local found=0 browser=''
  echo '=== Công cụ TÙY CHỌN (không bắt buộc) ==='
  for x in aria2c node N_m3u8DL-RE termux-notification; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[CÓ] $x: $(command -v "$x")"; found=1
    else
      yellow "[CHƯA CÀI] $x"
    fi
  done
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  if [ -n "$browser" ]; then
    green "[CÓ] Chromium: $browser (chromium/chromium-browser dùng chung)"
    found=1
  else
    yellow '[CHƯA CÀI] Chromium (cung cấp lệnh chromium-browser)'
  fi
  [ "$found" -gt 0 ] || yellow 'Các công cụ tùy chọn còn thiếu sẽ được cài ở mục 34.'
}
install_nodejs(){
  command -v node >/dev/null 2>&1 && { green "Node.js đã có: $(node --version 2>/dev/null)"; return 0; }
  pkg install -y nodejs-lts || return 1
  command -v node >/dev/null 2>&1 || { red 'Cài Node.js xong nhưng không tìm thấy lệnh node.'; return 1; }
  green "Node.js: $(node --version 2>/dev/null)"
}
install_chromium(){
  local browser
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] && { green "Chromium đã có: $browser"; return 0; }
  yellow 'Chromium cần kho X11 của Termux và dung lượng cài đặt lớn.'
  pkg install -y x11-repo || return 1
  pkg update -y || return 1
  pkg install -y chromium || return 1
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] || { red 'Gói Chromium cài xong nhưng chưa tìm thấy lệnh chạy.'; return 1; }
  green "Chromium: $browser"
}
install_nm3u8dlre(){
  local machine asset_key api_json asset_url work archive found install_dir wrapper
  command -v N_m3u8DL-RE >/dev/null 2>&1 && {
    green 'N_m3u8DL-RE đã có.'
    return 0
  }
  machine="$(uname -m 2>/dev/null || true)"
  case "$machine" in
    aarch64|arm64) asset_key='android-bionic-arm64';;
    x86_64|amd64) asset_key='android-bionic-x64';;
    *) red "N_m3u8DL-RE không có gói Android Bionic cho kiến trúc: $machine"; return 1;;
  esac
  pkg install -y openssl || return 1
  api_json="$CACHE/nm3u8-release.json"
  curl -fLsS --retry 3 --connect-timeout 15 --max-time 60 \
    -H 'Accept: application/vnd.github+json' \
    'https://api.github.com/repos/nilaoda/N_m3u8DL-RE/releases/latest' -o "$api_json" || {
      red 'Không lấy được danh sách release N_m3u8DL-RE từ GitHub.'
      return 1
    }
  asset_url="$(python - "$api_json" "$asset_key" <<'PY'
import json,sys
try:
    data=json.load(open(sys.argv[1],encoding='utf-8'))
    key=sys.argv[2]
    assets=data.get('assets',[])
    candidates=[a for a in assets if key in a.get('name','') and a.get('name','').endswith(('.tar.gz','.tgz','.zip'))]
    candidates.sort(key=lambda a: (not a['name'].endswith(('.tar.gz','.tgz')), a['name']))
    print(candidates[0]['browser_download_url'] if candidates else '')
except Exception:
    print('')
PY
)"
  [ -n "$asset_url" ] || { red "Release mới nhất không có asset $asset_key."; return 1; }
  work="$(mktemp -d "$CACHE/nm3u8.XXXXXX")" || return 1
  mkdir -p "$work/extract"
  archive="$work/$(basename "$asset_url")"
  if ! curl -fL --retry 3 --connect-timeout 15 --max-time 300 "$asset_url" -o "$archive"; then
    rm -rf "$work"; red 'Tải N_m3u8DL-RE thất bại.'; return 1
  fi
  case "$archive" in
    *.tar.gz|*.tgz) tar -xzf "$archive" -C "$work/extract" || { rm -rf "$work"; return 1; };;
    *.zip)
      command -v unzip >/dev/null 2>&1 || pkg install -y unzip || { rm -rf "$work"; return 1; }
      unzip -q "$archive" -d "$work/extract" || { rm -rf "$work"; return 1; };;
    *) rm -rf "$work"; red 'Định dạng N_m3u8DL-RE không được hỗ trợ.'; return 1;;
  esac
  found="$(find "$work/extract" -type f -name N_m3u8DL-RE -print -quit)"
  [ -n "$found" ] || { rm -rf "$work"; red 'Không tìm thấy binary N_m3u8DL-RE trong gói.'; return 1; }
  install_dir="$PREFIX/lib/dowvideo-nm3u8dlre"
  mkdir -p "$install_dir" "$PREFIX/bin" || { rm -rf "$work"; return 1; }
  cp -a "$(dirname "$found")/." "$install_dir/" || { rm -rf "$work"; return 1; }
  install -m 755 "$found" "$install_dir/N_m3u8DL-RE" || { rm -rf "$work"; return 1; }
  wrapper="$PREFIX/bin/N_m3u8DL-RE"
  cat > "$wrapper" <<'SH'
#!/data/data/com.termux/files/usr/bin/sh
PFX="${PREFIX:-/data/data/com.termux/files/usr}"
export LD_LIBRARY_PATH="$PFX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$PFX/lib/dowvideo-nm3u8dlre/N_m3u8DL-RE" "$@"
SH
  chmod 755 "$wrapper"
  rm -rf "$work"
  if "$wrapper" --help >/dev/null 2>&1; then
    green 'N_m3u8DL-RE đã cài và chạy thử --help thành công.'
  else
    red 'Binary đã cài nhưng kiểm tra khởi động thất bại; xem mục 15 Doctor và lỗi thư viện.'
    return 1
  fi
}
install_optional_tools(){
  command -v pkg >/dev/null 2>&1 || { red 'Chỉ hỗ trợ cài công cụ tự động trong Termux.'; return 1; }
  [ -n "${PREFIX:-}" ] || { red 'Không xác định được PREFIX của Termux.'; return 1; }
  local failed=0
  echo '=== CÀI TOÀN BỘ CÔNG CỤ TÙY CHỌN CÒN THIẾU ==='
  echo 'Node.js LTS + Chromium (X11) + N_m3u8DL-RE Android Bionic'
  pkg update -y || return 1
  install_nodejs || failed=1
  install_chromium || failed=1
  install_nm3u8dlre || failed=1
  echo
  check_optional_tools
  if [ "$failed" = 0 ]; then
    green 'Hoàn tất cài đặt các công cụ còn thiếu.'
    return 0
  fi
  yellow 'Một số công cụ chưa cài được. Công cụ đã cài thành công vẫn được giữ lại; xem lỗi phía trên.'
  return 1
}
update_tools(){ pkg update -y && pkg upgrade -y && pkg install -y curl python ffmpeg yt-dlp; }
show_report(){ [ -s "$CANDIDATES" ] && cat "$CANDIDATES" || yellow 'Chưa có báo cáo.'; }
show_history(){ [ -s "$HISTORY" ] && tail -n30 "$HISTORY" || yellow 'Chưa có lịch sử.'; }
parse_queue(){
  local file="$1" dest="$2"
  : > "$dest"
  if [[ "$file" == *.json ]]; then
    python - "$file" > "$dest" <<'PY'
import json, sys
from urllib.parse import urlparse
try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        data = json.load(stream)
except Exception as exc:
    print(f"Queue JSON lỗi: {exc}", file=sys.stderr)
    sys.exit(2)
items = data.get("items", []) if isinstance(data, dict) else data
if not isinstance(items, list):
    print("Queue JSON phải là mảng URL hoặc object có items.", file=sys.stderr)
    sys.exit(2)
for item in items:
    if isinstance(item, str):
        url, mode, referer = item, "auto", item
    elif isinstance(item, dict):
        url = item.get("url", "")
        mode = item.get("mode", "auto")
        referer = item.get("referer", url)
    else:
        continue
    if not all(isinstance(v, str) for v in (url, mode, referer)):
        continue
    if any(ch in value for value in (url, mode, referer) for ch in ("\t", "\r", "\n")):
        continue
    parsed = urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        continue
    if mode not in ("auto", "xray"):
        mode = "auto"
    if not referer:
        referer = url
    print(f"{url}\t{mode}\t{referer}")
PY
    return $?
  fi
  local url mode referer
  while IFS=$'\t' read -r url mode referer || [ -n "${url:-}" ]; do
    url="${url%$'\r'}"; mode="${mode%$'\r'}"; referer="${referer%$'\r'}"
    case "$url" in ''|'#'*) continue;; esac
    valid_url "$url" || continue
    case "$mode" in auto|xray) ;; *) mode=auto;; esac
    printf '%s\t%s\t%s\n' "$url" "$mode" "${referer:-$url}" >> "$dest"
  done < "$file"
}
queue_run(){
  local q="$1"
  [ -f "$q" ] || { red 'Không tìm thấy queue.'; return 1; }
  parse_queue "$q" "$CACHE/queue.tsv" || return 1
  local fingerprint qhash state_file u m r ok=0 fail=0 skipped=0 idx=0 start_idx=0 resume_idx=0 item_ok
  fingerprint="$(sha256sum "$q" | awk '{print $1}')"
  qhash="$(printf '%s' "$fingerprint" | sha256sum | awk '{print substr($1,1,20)}')"
  state_file="$CACHE/queue_state_$qhash.tsv"
  if [ "$CLI_RESUME" = 0 ]; then rm -f "$state_file" "$state_file.tmp"; fi
  if [ "$CLI_RESUME" = 1 ] && [ -f "$state_file" ]; then
    start_idx="$(awk -F '\t' -v fp="$fingerprint" '$1=="fingerprint" && $2==fp {valid=1} $1=="idx" && valid {print $2; exit}' "$state_file")"
    case "$start_idx" in ''|*[!0-9]*) start_idx=0;; esac
    [ "$start_idx" -gt 0 ] && yellow "Resume: tiếp tục từ mục $((start_idx+1))."
  fi
  resume_idx="$start_idx"
  if [ "$CLI_JOBS" -gt 1 ]; then
    yellow "Termux: queue vẫn chạy tuần tự để tránh xung đột tệp (jobs=$CLI_JOBS)."
  fi
  while IFS=$'\t' read -r u m r || [ -n "${u:-}" ]; do
    [ -n "$u" ] || continue
    idx=$((idx+1))
    if [ "$idx" -le "$start_idx" ]; then skipped=$((skipped+1)); continue; fi
    printf '[%s] %s\n' "$idx" "$u"
    item_ok=0
    if [ "$m" = xray ]; then
      if analyze_url "$u"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    else
      if auto_download "$u" "$r"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    fi
    if [ "$CLI_RESUME" = 1 ]; then
      if [ "$item_ok" = 1 ] && [ "$idx" -eq $((resume_idx+1)) ]; then resume_idx="$idx"; fi
      { printf 'fingerprint\t%s\n' "$fingerprint"; printf 'idx\t%s\n' "$resume_idx"; } > "$state_file.tmp"
      mv "$state_file.tmp" "$state_file"
    fi
  done < "$CACHE/queue.tsv"
  if [ "$CLI_RESUME" = 1 ] && [ "$fail" -eq 0 ]; then rm -f "$state_file"; fi
  echo "Queue: $ok thành công, $fail lỗi, $skipped đã bỏ qua."
  [ "$fail" -eq 0 ]
}
report_success(){
  local url="$1" output="$2"
  if [ "$CLI_JSON" = 1 ]; then
    python - "$url" "$output" <<'PY'
import sys,json,datetime
print(json.dumps({"time":datetime.datetime.now().astimezone().isoformat(),"status":"ok","url":sys.argv[1],"output":sys.argv[2]},ensure_ascii=False))
PY
  fi
  if [ "$CLI_NOTIFY" = 1 ] && command -v termux-notification >/dev/null 2>&1; then
    termux-notification --title "dowvideo V16.0.0" --content "$(basename "$output")" 2>/dev/null || true
  fi
}
doctor(){
  echo "dowvideo V16.0.0 doctor"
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
  echo '=== DOWVIDEO V14 SETUP ==='
  printf 'Output folder [%s]: ' "$OUT"; IFS= read -r v; [ -n "$v" ] && OUT="$v"
  printf 'HLS fragments 4..16 [%s]: ' "$CONCURRENT_FRAGS"; IFS= read -r v
  if [[ "$v" =~ ^[0-9]+$ ]]; then [ "$v" -lt 4 ] && v=4; [ "$v" -gt 16 ] && v=16; CONCURRENT_FRAGS="$v"; fi
  printf 'Adaptive fragments y/N [%s]: ' "$ADAPTIVE_FRAGS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) ADAPTIVE_FRAGS=1;; n|N|no|NO) ADAPTIVE_FRAGS=0;; esac
  printf 'Minimum free MB [%s]: ' "$MIN_FREE_MB"; IFS= read -r v; [[ "$v" =~ ^[0-9]+$ ]] && MIN_FREE_MB="$v"
  printf 'Preset [best/1080p/720p/480p/worst/audio] [%s]: ' "$CLI_PRESET"; IFS= read -r v
  case "$v" in best|1080p|720p|480p|worst|audio) CLI_PRESET="$v";; esac
  printf 'Subtitles y/N [%s]: ' "$CLI_SUBS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_SUBS=1;; n|N|no|NO) CLI_SUBS=0;; esac
  printf 'Split chapters y/N [%s]: ' "$CLI_CHAPTERS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_CHAPTERS=1;; n|N|no|NO) CLI_CHAPTERS=0;; esac
  printf 'Resume partial downloads y/N [%s]: ' "$CLI_RESUME"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_RESUME=1;; n|N|no|NO) CLI_RESUME=0;; esac
  mkdir -p "$OUT" "$CACHE" "$(dirname "$CONF")"; tmp="$CONF.tmp.$$"
  {
    printf '# dowvideo V16.0.0 config\n'
    printf 'DOWVIDEO_OUT=%q\n' "$OUT"
    printf 'DOWVIDEO_CONCURRENT_FRAGMENTS=%q\n' "$CONCURRENT_FRAGS"
    printf 'DOWVIDEO_ADAPTIVE_FRAGS=%q\n' "$ADAPTIVE_FRAGS"
    printf 'DOWVIDEO_MIN_FREE_MB=%q\n' "$MIN_FREE_MB"
    printf 'DOWVIDEO_DEFAULT_PRESET=%q\n' "$CLI_PRESET"
    printf 'DOWVIDEO_AUDIO=%q\n' "$CLI_AUDIO"
    printf 'DOWVIDEO_META=%q\n' "$CLI_META"
    printf 'DOWVIDEO_NOTIFY=%q\n' "$CLI_NOTIFY"
    printf 'DOWVIDEO_SUBS=%q\n' "$CLI_SUBS"
    printf 'DOWVIDEO_CHAPTERS=%q\n' "$CLI_CHAPTERS"
    printf 'DOWVIDEO_RESUME=%q\n' "$CLI_RESUME"
  } > "$tmp"
  chmod 600 "$tmp" && mv "$tmp" "$CONF" && green "Đã lưu cấu hình: $CONF"
}
show_current_settings(){
  printf 'APP=%s\nOUT=%s\nCACHE=%s\nCONF=%s\n' "$APP" "$OUT" "$CACHE" "$CONF"
  printf 'PRESET=%s AUDIO=%s META=%s NOTIFY=%s JSON=%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_META" "$CLI_NOTIFY" "$CLI_JSON"
  printf 'HLS_FRAGMENTS=%s ADAPTIVE=%s SUBS=%s CHAPTERS=%s RESUME=%s MIN_FREE_MB=%s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$CLI_SUBS" "$CLI_CHAPTERS" "$CLI_RESUME" "$MIN_FREE_MB"
  [ -f "$CONF" ] && { echo '--- config ---'; cat "$CONF"; } || echo 'Config chưa có.'
}
self_test(){
  local fail=0 tmp
  for x in bash python curl; do command -v "$x" >/dev/null 2>&1 && green "[OK] $x" || { red "[FAIL] $x"; fail=1; }; done
  tmp="$CACHE/selftest.$$"; mkdir -p "$tmp"
  printf '%s\n' '<video src="https://cdn.example.test/v.mp4"></video>' > "$tmp/test.html"
  _extract "$tmp/test.html" "https://example.test/watch" "$tmp/out.tsv" >/dev/null 2>&1 && grep -q 'v.mp4' "$tmp/out.tsv" && green '[OK] X-RAY' || { red '[FAIL] X-RAY'; fail=1; }
  printf abc > "$tmp/bad.mp4"
  if command -v ffprobe >/dev/null 2>&1; then validate_file "$tmp/bad.mp4" && { red '[FAIL] validator accepted junk'; fail=1; } || green '[OK] validator rejects junk'; else yellow '[SKIP] ffprobe unavailable'; fi

  printf '%s\\n' 'Please complete CAPTCHA verification' > "$tmp/captcha.html"
  if classify_access_block "$tmp/captcha.html" '' ''; then
    [ "$BLOCK_KIND" = CAPTCHA ] && green '[OK] access guard detects CAPTCHA' || { red '[FAIL] CAPTCHA classification'; fail=1; }
  else red '[FAIL] CAPTCHA not detected'; fail=1; fi
  printf '%s\\n' 'Content protection: Widevine DRM' > "$tmp/drm.html"
  if classify_access_block "$tmp/drm.html" '' ''; then
    [ "$BLOCK_KIND" = DRM ] && green '[OK] access guard detects DRM' || { red '[FAIL] DRM classification'; fail=1; }
  else red '[FAIL] DRM not detected'; fail=1; fi
  printf '%s\\n' 'Sign in required' > "$tmp/login.html"
  if classify_access_block "$tmp/login.html" '' ''; then
    [ "$BLOCK_KIND" = LOGIN ] && green '[OK] access guard detects login wall' || { red '[FAIL] login classification'; fail=1; }
  else red '[FAIL] login wall not detected'; fail=1; fi
  if classify_access_block '' '' 403; then
    [ "$BLOCK_KIND" = ACCESS ] && green '[OK] access guard detects HTTP 403' || { red '[FAIL] HTTP 403 classification'; fail=1; }
  else red '[FAIL] HTTP 403 not detected'; fail=1; fi
  rm -rf "$tmp"
  [ "$fail" -eq 0 ] && green 'SELF-TEST PASS' || red 'SELF-TEST FAIL'
  return "$fail"
}
trace_redirects(){
  local url="$1" response code next hop=0
  echo "=== Redirect chain ==="
  while [ "$hop" -lt 8 ]; do
    response="$(curl -sS -o /dev/null -w '%{http_code}|%{redirect_url}' --max-time 15 "$url" 2>/dev/null)" || response='ERR|'
    code="${response%%|*}"; next="${response#*|}"
    printf '  [%s] %s\n' "$code" "$url"
    [ -n "$next" ] || break
    url="$next"; hop=$((hop+1))
  done
}
print_plan(){
  local url="$1"
  echo "=== DOWVIDEO V16.0.0 PLAN ==="
  printf 'URL: %s\nOutput: %s\nPreset: %s\nAudio-only: %s\nSubs: %s\nChapters: %s\n' "$url" "$OUT" "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  printf 'Fragments: %s (adaptive=%s)\nRetries: %s\nResume: %s\nRate: %s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$MAX_RETRIES" "$CLI_RESUME" "${CLI_RATE:-unlimited}"
  echo 'Flow: yt-dlp direct -> X-RAY HTML/iframe -> verified source -> yt-dlp/FFmpeg.'
  echo 'Plan only: no page request or media download is performed.'
}
watch_url(){
  local url="$1" interval="$WATCH_INTERVAL" count="$WATCH_COUNT" attempt=0 old_suppress="$SUPPRESS_FAILED"
  SUPPRESS_FAILED=1
  printf 'Watch: interval=%ss, attempts=%s (0 = vô hạn)\n' "$interval" "$count"
  while :; do
    attempt=$((attempt+1))
    printf '\n[WATCH %s] %s\n' "$attempt" "$(date -Iseconds 2>/dev/null)"
    if auto_download "$url"; then
      SUPPRESS_FAILED="$old_suppress"
      green 'Tải thành công; dừng watch.'
      return 0
    fi
    if [ "$count" -gt 0 ] && [ "$attempt" -ge "$count" ]; then
      SUPPRESS_FAILED="$old_suppress"
      record_failed "$url" "watch_exhausted"
      yellow 'Đã hết số lần thử.'
      return 1
    fi
    echo "Thử lại sau $interval giây. Ctrl-C để dừng."
    sleep "$interval" || { SUPPRESS_FAILED="$old_suppress"; return 130; }
  done
}
resume_queue(){
  local found=0 file
  echo 'Các phiên queue có trạng thái:'
  for file in "$CACHE"/queue_state_*.tsv; do
    [ -f "$file" ] || continue
    found=1
    printf '  %s\n' "$file"
  done
  [ "$found" = 1 ] || echo 'Không có queue đang dở. Chạy lại: batch FILE.'
}
# Run commands only after their functions have been declared.
if [ -n "$SUBCMD" ]; then
  case "$SUBCMD" in
    inspect) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; analyze_url "$CLI_URL"; exit $?;;
    fetch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; auto_download "$CLI_URL" "$CLI_URL"; exit $?;;
    batch) [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }; need_tools || exit 1; queue_run "$CLI_QUEUE"; exit $?;;
    queue-check)
      [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }
      parse_queue "$CLI_QUEUE" "$CACHE/queue-check.tsv" || exit 2
      printf 'Queue hợp lệ: %s mục. Không tải nội dung.\n' "$(wc -l < "$CACHE/queue-check.tsv" | tr -d ' ')"
      exit 0;;
    doctor) doctor; exit $?;;
    validate-all) need_tools || exit 1; validate_all; exit $?;;
    retry-failed) need_tools || exit 1; retry_failed; exit $?;;
    url-type) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; url_type "$CLI_URL"; exit 0;;
    stats) show_stats; exit 0;;
    cleanup) cleanup_cache; exit $?;;
    wizard) run_wizard; exit $?;;
    self-test) self_test; exit $?;;
    watch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; watch_url "$CLI_URL"; exit $?;;
    plan) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; print_plan "$CLI_URL"; exit 0;;
    resume) resume_queue; exit 0;;
    install-optional) install_optional_tools; exit $?;;
  esac
fi
if [ "$NON_INTERACTIVE" = 1 ]; then
  [ "$CLI_STATS" = 1 ] && { show_stats; exit 0; }
  [ "$CLI_CLEANUP" = 1 ] && { cleanup_cache; exit 0; }
  if [ "$PLAN_ONLY" = 1 ]; then
    valid_url "$CLI_URL" || { red 'Cần URL hợp lệ cho --plan.'; exit 2; }
    print_plan "$CLI_URL"; exit 0
  fi
  need_tools || exit 1
  [ -n "$CLI_QUEUE" ] && { queue_run "$CLI_QUEUE"; exit $?; }
  [ -n "$CLI_URL" ] || { usage; exit 2; }
  valid_url "$CLI_URL" || { red 'URL không hợp lệ.'; exit 2; }
  if [ "$CLI_AUTO" = 1 ]; then auto_download "$CLI_URL" "$CLI_URL"; else analyze_url "$CLI_URL"; fi
  exit $?
fi

disk_free_mb(){
  local k
  k="$(df -Pk "$OUT" 2>/dev/null | awk 'NR==2 {print $4; exit}')"
  case "$k" in ''|*[!0-9]*) printf '?';; *) awk -v k="$k" 'BEGIN{printf "%.0f",k/1024}';; esac
}
paint(){
  local code="$1"; shift
  if [ "$NO_COLOR" != 1 ] && [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then
    printf '\033[%sm%s\033[0m' "$code" "$*"
  else
    printf '%s' "$*"
  fi
}
term_width(){
  local dims w
  dims="$(stty size 2>/dev/null || true)"
  w="${dims##* }"
  case "$w" in ''|*[!0-9]*) w="$(tput cols 2>/dev/null || true)";; esac
  case "$w" in ''|*[!0-9]*) w=40;; esac
  [ "$w" -gt 44 ] && w=44
  [ "$w" -lt 32 ] && w=32
  TERM_WIDTH="$w"
}
rule(){ printf '%*s\n' "$TERM_WIDTH" '' | tr ' ' '='; }
heading(){ printf '\n'; paint '1;36' "== $1 =="; printf '\n'; }
menu_item(){ printf '  '; paint '1;33' "$(printf '%02d' "$1")"; printf '  %s\n' "$2"; }
menu_stats(){
  local free n=0 ok=0 fail=0 bytes=0 failed=0
  free="$(disk_free_mb)"
  if [ -s "$HISTORY" ]; then
    read -r n ok fail bytes < <(awk -F '\t' '{n++;b+=$5;if($4=="ok")o++;else f++}END{printf "%d %d %d %.2f",n+0,o+0,f+0,b/1073741824}' "$HISTORY")
  fi
  [ -f "$FAILED_Q" ] && failed="$(wc -l < "$FAILED_Q" | tr -d ' ')"
  printf '  '; paint '36' '[*]'; printf '  '; paint '1' 'SYSTEM STATUS'; printf '\n'
  printf '  Storage: %s MB free\n' "$free"
  printf '  Downloads: %s  OK:%s  ERR:%s\n' "$n" "$ok" "$fail"
  printf '  Failed queue: %s  HLS fragments: %s\n' "$failed" "$CONCURRENT_FRAGS"
  printf '  Preset: %s  Audio:%s  Subs:%s  Chapters:%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  local short_out="$OUT"
  short_out="${short_out/#$HOME/~}"
  [ "${#short_out}" -gt 29 ] && short_out="...${short_out: -26}"
  printf '  Save: %s\n' "$short_out"
  printf '  Adaptive: %s  Resume: %s  Meta: %s\n' "$ADAPTIVE_FRAGS" "$CLI_RESUME" "$CLI_META"
  printf '  Downloaded: %s GB\n' "$bytes"
}
render_menu(){
  term_width
  if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then printf '\033[H\033[2J'; fi
  printf '\n'; rule; printf '\n'
  paint '1;36' '       D O W V I D E O'; printf '\n'
  paint '2;37' '          V16.0.0 / TERMUX'; printf '\n\n'
  menu_stats; rule
  heading '01 PHAN TICH'
  menu_item 1 'X-RAY scan page'; menu_item 2 'Verify media candidate'; menu_item 10 'HTTP diagnostics'; menu_item 18 'URL type detector'; menu_item 26 'Redirect chain'
  heading '02 DOWNLOAD'
  menu_item 3 'AUTO analyze + download'; menu_item 4 'Verified HLS / DASH'; menu_item 5 'yt-dlp formats'; menu_item 11 'Batch queue (resume)'
  menu_item 27 'Plan only'; menu_item 28 'Resume queue status'; menu_item 29 'Watch URL'
  heading '03 LIBRARY & MAINTENANCE'
  menu_item 8 'URL candidate report'; menu_item 12 'Download history'; menu_item 13 'Statistics'; menu_item 14 'Clean old cache'; menu_item 16 'Validate files'; menu_item 17 'Retry failed URLs'
  heading '04 TOOLS & DIAGNOSTICS'
  menu_item 6 'Check required tools'; menu_item 7 'Update Termux tools'; menu_item 9 'Optional tools'; menu_item 15 'System doctor'; menu_item 24 'Self-test'
  heading '05 PREFERENCES'
  menu_item 19 'Quality preset'; menu_item 20 'Audio-only toggle'; menu_item 21 'Metadata toggle'; menu_item 22 'Android notification'; menu_item 23 'Setup wizard'; menu_item 25 'View configuration'
  menu_item 30 'Subtitles toggle'; menu_item 31 'Chapters toggle'; menu_item 32 'Resume toggle'; menu_item 33 'Adaptive fragments toggle'; menu_item 34 'Install missing optional tools'
  rule; printf '  '; paint '1;32' '00'; printf '  Exit\n'; rule
  printf '\n  '; paint '1;36' 'SELECT'; printf '  [00-34] > '
}

analyze_page(){ need_tools || return; ask_url && analyze_url "$INPUT_URL"; }
show_menu(){
  local choice
  while true; do
    render_menu
    IFS= read -r choice || exit 0
    case "$choice" in
      1) analyze_page; pause;; 2) verify_candidate; pause;; 3) download_direct; pause;;
      4) hls_download; pause;; 5) show_formats; pause;; 6) check_tools; pause;;
      7) update_tools; pause;; 8) show_report; pause;; 9) check_optional_tools; pause;; 10) http_diag; pause;;
      11) printf 'Queue file: '; IFS= read -r q; queue_run "$q"; pause;;
      12) show_history; pause;; 13) show_stats; pause;; 14) cleanup_cache; pause;;
      15) doctor; pause;; 16) validate_all; pause;; 17) retry_failed; pause;;
      18) printf 'URL: '; IFS= read -r u; url_type "$u"; pause;;
      19) printf 'Preset [best/1080p/720p/480p/worst/audio]: '; IFS= read -r p; case "$p" in best|1080p|720p|480p|worst) CLI_PRESET="$p"; CLI_AUDIO=0;; audio) CLI_PRESET=audio; CLI_AUDIO=1;; *) red 'Preset không hợp lệ.';; esac; pause;;
      20) if [ "$CLI_AUDIO" = 1 ]; then CLI_AUDIO=0; [ "$CLI_PRESET" = audio ] && CLI_PRESET=best; else CLI_AUDIO=1; fi; echo "Audio-only=$CLI_AUDIO"; pause;;
      21) [ "$CLI_META" = 1 ] && CLI_META=0 || CLI_META=1; echo "Metadata=$CLI_META"; pause;;
      22) [ "$CLI_NOTIFY" = 1 ] && CLI_NOTIFY=0 || CLI_NOTIFY=1; echo "Notify=$CLI_NOTIFY"; pause;;
      23) run_wizard; pause;; 24) self_test; pause;; 25) show_current_settings; pause;;
      26) printf 'URL: '; IFS= read -r u; trace_redirects "$u"; pause;;
      27) printf 'URL: '; IFS= read -r u; print_plan "$u"; pause;;
      28) resume_queue; pause;;
      29) printf 'URL: '; IFS= read -r u; printf 'Interval seconds [%s]: ' "$WATCH_INTERVAL"; IFS= read -r iv; case "$iv" in ''|*[!0-9]*) iv="$WATCH_INTERVAL";; esac; [ "$iv" -lt 30 ] && iv=30; printf 'Attempts (0=infinite): '; IFS= read -r cnt; case "$cnt" in ''|*[!0-9]*) cnt=0;; esac; WATCH_INTERVAL="$iv"; WATCH_COUNT="$cnt"; watch_url "$u"; pause;;
      30) [ "$CLI_SUBS" = 1 ] && CLI_SUBS=0 || CLI_SUBS=1; echo "Subs=$CLI_SUBS"; pause;;
      31) [ "$CLI_CHAPTERS" = 1 ] && CLI_CHAPTERS=0 || CLI_CHAPTERS=1; echo "Chapters=$CLI_CHAPTERS"; pause;;
      32) [ "$CLI_RESUME" = 1 ] && CLI_RESUME=0 || CLI_RESUME=1; echo "Resume=$CLI_RESUME"; pause;;
      33) [ "$ADAPTIVE_FRAGS" = 1 ] && ADAPTIVE_FRAGS=0 || ADAPTIVE_FRAGS=1; echo "Adaptive=$ADAPTIVE_FRAGS"; pause;;
      34) install_optional_tools; pause;;
      00|0) exit 0;; *) red 'Lựa chọn không hợp lệ.'; sleep 1;;
    esac
  done
}
show_menu

\t'/ }" "${2//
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
analyze_url(){
  local page="$1" code
  save_page "$page"
  [ "$TRACE_REDIRECTS" = 1 ] && trace_redirects "$page"
  echo '[1/3] Đọc HTML công khai...'
  code="$(curl -LsS --compressed --max-time 30 -A "$(get_ua)" -D "$CACHE/page_headers.txt" -o "$HTML" -w '%{http_code}' "$page" 2>/dev/null)" || code=ERR
  if classify_access_block "$HTML" "$CACHE/page_headers.txt" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    record_failed "$page" "blocked_$BLOCK_KIND"
    return 3
  fi
  case "$code" in 2*) ;; *) red "Không lấy được HTML (HTTP $code)."; return 1;; esac
  echo '[2/3] Trích xuất ứng viên media...'
  _extract "$HTML" "$page" "$CANDIDATES" || return 1
  echo '[3/3] Hoàn tất: '"$CANDIDATES"
}
probe(){ local url="$1" ref="$2" kind="$3" body="$CACHE/probe.body" hdr="$CACHE/probe.hdr" code ctype; : > "$body"; : > "$hdr"; if [[ "$kind" == HLS || "$kind" == DASH ]]; then code=$(curl -LsS --compressed --max-time 20 --range 0-65535 -A "$(get_ua)" -e "$ref" -D "$hdr" -o "$body" -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; else code=$(curl -ILsS --max-time 15 -A "$(get_ua)" -e "$ref" -D "$hdr" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; fi; ctype=$(grep -i '^content-type:' "$hdr" | tail -1 | tr -d '\r'); echo "HTTP $code ${ctype:-}";
  if classify_access_block "$body" "$hdr" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    return 3
  fi
  if [ "$VERIFY_TYPES" = 1 ] && [[ "$code" == 2* ]]; then
    case "$kind" in
      MEDIA) [[ "$ctype" =~ ^(video/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải video: ${ctype:-unknown}"; return 1; };;
      AUDIO) [[ "$ctype" =~ ^(audio/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải audio: ${ctype:-unknown}"; return 1; };;
    esac
  fi
  if head -c 8192 "$body" | grep -q '^#EXTM3U'; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if grep -Eqi '<MPD([ >])' "$body"; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if [[ "$code" == 2* ]] && [[ "$ctype" =~ (video/|octet-stream) ]]; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; return 1; }
verify_candidate(){ [ -s "$CANDIDATES" ] || { red 'Chạy mục 1 trước.'; return 1; }; awk -F '\t' '{printf "%2d. %-24s %-7s %s\n",NR,$1,$2,$4}' "$CANDIDATES"; printf 'Chọn số: '; read -r n; [[ "$n" =~ ^[0-9]+$ ]] || return 1; IFS=$'\t' read -r status kind where url < <(sed -n "${n}p" "$CANDIDATES"); [[ "$status" == PLACEHOLDER* ]] && { red 'Placeholder.'; return 1; }; probe "$url" "${PAGE_URL:-}" "$kind"; }
fingerprint(){ local f="$1" s h t; s=$(wc -c < "$f"|tr -d ' '); h=$(head -c 1048576 "$f"|sha256sum|awk '{print $1}'); t=$(tail -c 1048576 "$f"|sha256sum|awk '{print $1}'); printf '%s:%s:%s' "$s" "$h" "$t"; }
validate_file(){ local f="$1" s d v; [ -s "$f" ] || return 1; s=$(wc -c < "$f"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null|head -1); if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then v=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); else v=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); fi; [ -n "$v" ] && [ -n "$d" ] && [ "$s" -ge "$MIN_SIZE" ] && awk -v d="$d" -v m="$MIN_DURATION" 'BEGIN{exit !(d>=m)}'; }
unique_dest(){ local stem="$1" ext="$2" n=0 p; while :; do p="$OUT/$stem${n:+_$n}.$ext"; [ -e "$p" ] || { printf '%s' "$p"; return; }; n=$((n+1)); done; }
move_valid(){ local work="$1" src="$2" f dest fp; while IFS= read -r -d '' f; do if validate_file "$f"; then fp=$(fingerprint "$f"); if grep -Fq "$fp" "$FP_FILE" 2>/dev/null; then yellow 'Fingerprint đã từng xuất hiện; vẫn giữ bản tải mới để tránh xóa nhầm.'; fi; dest=$(unique_dest "$(basename "${f%.*}")" "${f##*.}"); mv "$f" "$dest" || return 1; append_locked "$FP_FILE" "$(printf '%s\t%s' "$fp" "$dest")" || yellow 'Không ghi được fingerprint.'; local s d; s=$(wc -c < "$dest"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dest" 2>/dev/null|head -1); record "$src" "$dest" ok "$s" "$d"; if [ "$CLI_META" = 1 ]; then local info="${f%.*}.info.json" target="${dest%.*}.info.json"; [ -f "$info" ] && mv "$info" "$target"; fi; green "Đã lưu video hợp lệ: $dest"; report_success "$src" "$dest"; return 0; fi; yellow "Loại tệp không hợp lệ: $(basename "$f")"; rm -f "$f"; done < <(find "$work" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.ts' -o -iname '*.m4a' -o -iname '*.mp3' \) -print0); return 1; }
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
adaptive_fragments(){
  local url="$1" elapsed
  [ "$ADAPTIVE_FRAGS" = 1 ] || { printf '%s' "$CONCURRENT_FRAGS"; return 0; }
  # Measure time-to-first-byte against the actual source, not an unrelated host.
  elapsed="$(curl -L -sS --range 0-4095 --max-filesize 65536 -o /dev/null -w '%{time_starttransfer}' --max-time 8 "$url" 2>/dev/null)" || elapsed=''
  case "$elapsed" in ''|*[!0-9.]*) printf '%s' "$CONCURRENT_FRAGS"; return 0;; esac
  if awk -v t="$elapsed" 'BEGIN{exit !(t>4.0)}'; then
    printf '4'
  elif awk -v t="$elapsed" 'BEGIN{exit !(t>2.0)}'; then
    local half=$((CONCURRENT_FRAGS/2)); [ "$half" -lt 4 ] && half=4; printf '%s' "$half"
  else
    printf '%s' "$CONCURRENT_FRAGS"
  fi
}
ytdlp_download(){
  local url="$1" ref="$2" key work rc try=1 tmpl fmt frags
  key=$(printf '%s' "$url"|sha256sum|awk '{print substr($1,1,20)}')
  work="$CACHE/jobs/$key"; mkdir -p "$work"
  [ "$DRY_RUN" = 1 ] && { echo "[DRY-RUN] yt-dlp $url"; return 0; }
  check_disk || return 1
  tmpl="$CLI_TEMPLATE"; [ -n "$tmpl" ] || tmpl='%(title).150B [%(id)s].%(ext)s'
  case "$tmpl" in *'/'*) red 'Template cannot contain path separators'; return 1;; esac
  fmt=$(format_selector)
  frags="$(adaptive_fragments "$url")"
  local -a a
  a=(--no-warnings --no-playlist --no-overwrites --progress
     --retries "$MAX_RETRIES" --fragment-retries "$MAX_RETRIES"
     --retry-sleep 1 --socket-timeout 25 --concurrent-fragments "$frags"
     --buffer-size 32K -f "$fmt" -o "$work/$tmpl")
  [ -n "$ref" ] && a+=(--referer "$ref")
  [ -n "$CLI_COOKIES" ] && [ -f "$CLI_COOKIES" ] && a+=(--cookies "$CLI_COOKIES")
  [ -n "$CLI_PROXY" ] && a+=(--proxy "$CLI_PROXY")
  [ -n "$CLI_RATE" ] && a+=(--limit-rate "$CLI_RATE")
  [ "$CLI_META" = 1 ] && a+=(--write-info-json)
  [ "$CLI_SUBS" = 1 ] && a+=(--write-subs --write-auto-subs --sub-langs 'vi,en' --embed-subs)
  [ "$CLI_CHAPTERS" = 1 ] && a+=(--split-chapters)
  [ "$CLI_RESUME" = 0 ] && a+=(--no-continue)
  if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then
    a+=(-x --audio-format m4a --audio-quality 0)
  else
    a+=(--merge-output-format mp4)
  fi
  while [ "$try" -le 3 ]; do
    echo "[TURBO] lần $try/3 | fragments=$frags | preset=$CLI_PRESET | resume=$CLI_RESUME | subs=$CLI_SUBS | chapters=$CLI_CHAPTERS"
    yt-dlp "${a[@]}" "$url" 2>&1 | tee "$work/yt-dlp.log"
    rc=${PIPESTATUS[0]}
    if grep -Eiq 'captcha|verify you are human|hcaptcha|recaptcha|turnstile|widevine|playready|fairplay|drm|license acquisition|sign[ -]?in required|log[ -]?in required|authentication required|http error 401|http error 403|access denied|forbidden' "$work/yt-dlp.log"; then
      if classify_access_block "$work/yt-dlp.log" '' ''; then
        show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
      else
        red 'Nguồn có dấu hiệu bị giới hạn truy cập; đã dừng fallback/retry.'
      fi
      record_failed "$url" access_guard
      return 3
    fi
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
auto_download(){ local page="$1"; save_page "$page"; if [ "$DRY_RUN" = 1 ]; then analyze_url "$page"; return $?; fi; local work="$CACHE/plugin_$$"; mkdir -p "$work"; try_plugins "$page" "$page" "$work" && move_valid "$work" "$page" && return 0; ytdlp_download "$page" "$page" && return 0; auto_scan "$page"; local rc=$?; [ "$rc" -eq 0 ] || [ "$SUPPRESS_FAILED" = 1 ] || record_failed "$page" no_valid_media; return "$rc"; }
download_direct(){ need_tools || return; ask_url || return; auto_download "$INPUT_URL"; }
hls_download(){ need_tools || return; local u ref name; [ -s "$VERIFIED" ] || { ask_url || return; probe "$INPUT_URL" "${PAGE_URL:-}" AUTO || return 1; }; u=$(head -1 "$VERIFIED"); ref=''; [ -s "$VERIFIED_REF" ] && ref=$(head -1 "$VERIFIED_REF"); printf 'Tên file: '; read -r name; [ -n "$name" ] || name="media_$(date +%Y%m%d_%H%M%S)"; DRY_RUN=0; ffmpeg_download "$u" "$ref"; }
show_formats(){ need_tools || return; ask_url || return; yt-dlp -F "$INPUT_URL"; }
http_diag(){ ask_url || return; curl -ILsS --max-time 20 -A "$(get_ua)" "$INPUT_URL" | grep -Ei 'HTTP/|content-type:|content-length:|accept-ranges:|location:'|tail -12; }
check_tools(){
  local x missing=0
  echo '=== Công cụ BẮT BUỘC ==='
  for x in bash curl python yt-dlp ffmpeg ffprobe sha256sum; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[OK] $x: $(command -v "$x")"
    else
      red "[THIẾU] $x"
      missing=1
    fi
  done
  [ "$missing" -eq 0 ] && green 'Đã đủ công cụ bắt buộc.' || yellow 'Chọn mục 07 để cài/cập nhật các gói cơ bản.'
}
check_optional_tools(){
  local found=0 browser=''
  echo '=== Công cụ TÙY CHỌN (không bắt buộc) ==='
  for x in aria2c node N_m3u8DL-RE termux-notification; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[CÓ] $x: $(command -v "$x")"; found=1
    else
      yellow "[CHƯA CÀI] $x"
    fi
  done
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  if [ -n "$browser" ]; then
    green "[CÓ] Chromium: $browser (chromium/chromium-browser dùng chung)"
    found=1
  else
    yellow '[CHƯA CÀI] Chromium (cung cấp lệnh chromium-browser)'
  fi
  [ "$found" -gt 0 ] || yellow 'Các công cụ tùy chọn còn thiếu sẽ được cài ở mục 34.'
}
install_nodejs(){
  command -v node >/dev/null 2>&1 && { green "Node.js đã có: $(node --version 2>/dev/null)"; return 0; }
  pkg install -y nodejs-lts || return 1
  command -v node >/dev/null 2>&1 || { red 'Cài Node.js xong nhưng không tìm thấy lệnh node.'; return 1; }
  green "Node.js: $(node --version 2>/dev/null)"
}
install_chromium(){
  local browser
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] && { green "Chromium đã có: $browser"; return 0; }
  yellow 'Chromium cần kho X11 của Termux và dung lượng cài đặt lớn.'
  pkg install -y x11-repo || return 1
  pkg update -y || return 1
  pkg install -y chromium || return 1
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] || { red 'Gói Chromium cài xong nhưng chưa tìm thấy lệnh chạy.'; return 1; }
  green "Chromium: $browser"
}
install_nm3u8dlre(){
  local machine asset_key api_json asset_url work archive found install_dir wrapper
  command -v N_m3u8DL-RE >/dev/null 2>&1 && {
    green 'N_m3u8DL-RE đã có.'
    return 0
  }
  machine="$(uname -m 2>/dev/null || true)"
  case "$machine" in
    aarch64|arm64) asset_key='android-bionic-arm64';;
    x86_64|amd64) asset_key='android-bionic-x64';;
    *) red "N_m3u8DL-RE không có gói Android Bionic cho kiến trúc: $machine"; return 1;;
  esac
  pkg install -y openssl || return 1
  api_json="$CACHE/nm3u8-release.json"
  curl -fLsS --retry 3 --connect-timeout 15 --max-time 60 \
    -H 'Accept: application/vnd.github+json' \
    'https://api.github.com/repos/nilaoda/N_m3u8DL-RE/releases/latest' -o "$api_json" || {
      red 'Không lấy được danh sách release N_m3u8DL-RE từ GitHub.'
      return 1
    }
  asset_url="$(python - "$api_json" "$asset_key" <<'PY'
import json,sys
try:
    data=json.load(open(sys.argv[1],encoding='utf-8'))
    key=sys.argv[2]
    assets=data.get('assets',[])
    candidates=[a for a in assets if key in a.get('name','') and a.get('name','').endswith(('.tar.gz','.tgz','.zip'))]
    candidates.sort(key=lambda a: (not a['name'].endswith(('.tar.gz','.tgz')), a['name']))
    print(candidates[0]['browser_download_url'] if candidates else '')
except Exception:
    print('')
PY
)"
  [ -n "$asset_url" ] || { red "Release mới nhất không có asset $asset_key."; return 1; }
  work="$(mktemp -d "$CACHE/nm3u8.XXXXXX")" || return 1
  mkdir -p "$work/extract"
  archive="$work/$(basename "$asset_url")"
  if ! curl -fL --retry 3 --connect-timeout 15 --max-time 300 "$asset_url" -o "$archive"; then
    rm -rf "$work"; red 'Tải N_m3u8DL-RE thất bại.'; return 1
  fi
  case "$archive" in
    *.tar.gz|*.tgz) tar -xzf "$archive" -C "$work/extract" || { rm -rf "$work"; return 1; };;
    *.zip)
      command -v unzip >/dev/null 2>&1 || pkg install -y unzip || { rm -rf "$work"; return 1; }
      unzip -q "$archive" -d "$work/extract" || { rm -rf "$work"; return 1; };;
    *) rm -rf "$work"; red 'Định dạng N_m3u8DL-RE không được hỗ trợ.'; return 1;;
  esac
  found="$(find "$work/extract" -type f -name N_m3u8DL-RE -print -quit)"
  [ -n "$found" ] || { rm -rf "$work"; red 'Không tìm thấy binary N_m3u8DL-RE trong gói.'; return 1; }
  install_dir="$PREFIX/lib/dowvideo-nm3u8dlre"
  mkdir -p "$install_dir" "$PREFIX/bin" || { rm -rf "$work"; return 1; }
  cp -a "$(dirname "$found")/." "$install_dir/" || { rm -rf "$work"; return 1; }
  install -m 755 "$found" "$install_dir/N_m3u8DL-RE" || { rm -rf "$work"; return 1; }
  wrapper="$PREFIX/bin/N_m3u8DL-RE"
  cat > "$wrapper" <<'SH'
#!/data/data/com.termux/files/usr/bin/sh
PFX="${PREFIX:-/data/data/com.termux/files/usr}"
export LD_LIBRARY_PATH="$PFX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$PFX/lib/dowvideo-nm3u8dlre/N_m3u8DL-RE" "$@"
SH
  chmod 755 "$wrapper"
  rm -rf "$work"
  if "$wrapper" --help >/dev/null 2>&1; then
    green 'N_m3u8DL-RE đã cài và chạy thử --help thành công.'
  else
    red 'Binary đã cài nhưng kiểm tra khởi động thất bại; xem mục 15 Doctor và lỗi thư viện.'
    return 1
  fi
}
install_optional_tools(){
  command -v pkg >/dev/null 2>&1 || { red 'Chỉ hỗ trợ cài công cụ tự động trong Termux.'; return 1; }
  [ -n "${PREFIX:-}" ] || { red 'Không xác định được PREFIX của Termux.'; return 1; }
  local failed=0
  echo '=== CÀI TOÀN BỘ CÔNG CỤ TÙY CHỌN CÒN THIẾU ==='
  echo 'Node.js LTS + Chromium (X11) + N_m3u8DL-RE Android Bionic'
  pkg update -y || return 1
  install_nodejs || failed=1
  install_chromium || failed=1
  install_nm3u8dlre || failed=1
  echo
  check_optional_tools
  if [ "$failed" = 0 ]; then
    green 'Hoàn tất cài đặt các công cụ còn thiếu.'
    return 0
  fi
  yellow 'Một số công cụ chưa cài được. Công cụ đã cài thành công vẫn được giữ lại; xem lỗi phía trên.'
  return 1
}
update_tools(){ pkg update -y && pkg upgrade -y && pkg install -y curl python ffmpeg yt-dlp; }
show_report(){ [ -s "$CANDIDATES" ] && cat "$CANDIDATES" || yellow 'Chưa có báo cáo.'; }
show_history(){ [ -s "$HISTORY" ] && tail -n30 "$HISTORY" || yellow 'Chưa có lịch sử.'; }
parse_queue(){
  local file="$1" dest="$2"
  : > "$dest"
  if [[ "$file" == *.json ]]; then
    python - "$file" > "$dest" <<'PY'
import json, sys
from urllib.parse import urlparse
try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        data = json.load(stream)
except Exception as exc:
    print(f"Queue JSON lỗi: {exc}", file=sys.stderr)
    sys.exit(2)
items = data.get("items", []) if isinstance(data, dict) else data
if not isinstance(items, list):
    print("Queue JSON phải là mảng URL hoặc object có items.", file=sys.stderr)
    sys.exit(2)
for item in items:
    if isinstance(item, str):
        url, mode, referer = item, "auto", item
    elif isinstance(item, dict):
        url = item.get("url", "")
        mode = item.get("mode", "auto")
        referer = item.get("referer", url)
    else:
        continue
    if not all(isinstance(v, str) for v in (url, mode, referer)):
        continue
    if any(ch in value for value in (url, mode, referer) for ch in ("\t", "\r", "\n")):
        continue
    parsed = urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        continue
    if mode not in ("auto", "xray"):
        mode = "auto"
    if not referer:
        referer = url
    print(f"{url}\t{mode}\t{referer}")
PY
    return $?
  fi
  local url mode referer
  while IFS=$'\t' read -r url mode referer || [ -n "${url:-}" ]; do
    url="${url%$'\r'}"; mode="${mode%$'\r'}"; referer="${referer%$'\r'}"
    case "$url" in ''|'#'*) continue;; esac
    valid_url "$url" || continue
    case "$mode" in auto|xray) ;; *) mode=auto;; esac
    printf '%s\t%s\t%s\n' "$url" "$mode" "${referer:-$url}" >> "$dest"
  done < "$file"
}
queue_run(){
  local q="$1"
  [ -f "$q" ] || { red 'Không tìm thấy queue.'; return 1; }
  parse_queue "$q" "$CACHE/queue.tsv" || return 1
  local fingerprint qhash state_file u m r ok=0 fail=0 skipped=0 idx=0 start_idx=0 resume_idx=0 item_ok
  fingerprint="$(sha256sum "$q" | awk '{print $1}')"
  qhash="$(printf '%s' "$fingerprint" | sha256sum | awk '{print substr($1,1,20)}')"
  state_file="$CACHE/queue_state_$qhash.tsv"
  if [ "$CLI_RESUME" = 0 ]; then rm -f "$state_file" "$state_file.tmp"; fi
  if [ "$CLI_RESUME" = 1 ] && [ -f "$state_file" ]; then
    start_idx="$(awk -F '\t' -v fp="$fingerprint" '$1=="fingerprint" && $2==fp {valid=1} $1=="idx" && valid {print $2; exit}' "$state_file")"
    case "$start_idx" in ''|*[!0-9]*) start_idx=0;; esac
    [ "$start_idx" -gt 0 ] && yellow "Resume: tiếp tục từ mục $((start_idx+1))."
  fi
  resume_idx="$start_idx"
  if [ "$CLI_JOBS" -gt 1 ]; then
    yellow "Termux: queue vẫn chạy tuần tự để tránh xung đột tệp (jobs=$CLI_JOBS)."
  fi
  while IFS=$'\t' read -r u m r || [ -n "${u:-}" ]; do
    [ -n "$u" ] || continue
    idx=$((idx+1))
    if [ "$idx" -le "$start_idx" ]; then skipped=$((skipped+1)); continue; fi
    printf '[%s] %s\n' "$idx" "$u"
    item_ok=0
    if [ "$m" = xray ]; then
      if analyze_url "$u"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    else
      if auto_download "$u" "$r"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    fi
    if [ "$CLI_RESUME" = 1 ]; then
      if [ "$item_ok" = 1 ] && [ "$idx" -eq $((resume_idx+1)) ]; then resume_idx="$idx"; fi
      { printf 'fingerprint\t%s\n' "$fingerprint"; printf 'idx\t%s\n' "$resume_idx"; } > "$state_file.tmp"
      mv "$state_file.tmp" "$state_file"
    fi
  done < "$CACHE/queue.tsv"
  if [ "$CLI_RESUME" = 1 ] && [ "$fail" -eq 0 ]; then rm -f "$state_file"; fi
  echo "Queue: $ok thành công, $fail lỗi, $skipped đã bỏ qua."
  [ "$fail" -eq 0 ]
}
report_success(){
  local url="$1" output="$2"
  if [ "$CLI_JSON" = 1 ]; then
    python - "$url" "$output" <<'PY'
import sys,json,datetime
print(json.dumps({"time":datetime.datetime.now().astimezone().isoformat(),"status":"ok","url":sys.argv[1],"output":sys.argv[2]},ensure_ascii=False))
PY
  fi
  if [ "$CLI_NOTIFY" = 1 ] && command -v termux-notification >/dev/null 2>&1; then
    termux-notification --title "dowvideo V16.0.0" --content "$(basename "$output")" 2>/dev/null || true
  fi
}
doctor(){
  echo "dowvideo V16.0.0 doctor"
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
  echo '=== DOWVIDEO V14 SETUP ==='
  printf 'Output folder [%s]: ' "$OUT"; IFS= read -r v; [ -n "$v" ] && OUT="$v"
  printf 'HLS fragments 4..16 [%s]: ' "$CONCURRENT_FRAGS"; IFS= read -r v
  if [[ "$v" =~ ^[0-9]+$ ]]; then [ "$v" -lt 4 ] && v=4; [ "$v" -gt 16 ] && v=16; CONCURRENT_FRAGS="$v"; fi
  printf 'Adaptive fragments y/N [%s]: ' "$ADAPTIVE_FRAGS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) ADAPTIVE_FRAGS=1;; n|N|no|NO) ADAPTIVE_FRAGS=0;; esac
  printf 'Minimum free MB [%s]: ' "$MIN_FREE_MB"; IFS= read -r v; [[ "$v" =~ ^[0-9]+$ ]] && MIN_FREE_MB="$v"
  printf 'Preset [best/1080p/720p/480p/worst/audio] [%s]: ' "$CLI_PRESET"; IFS= read -r v
  case "$v" in best|1080p|720p|480p|worst|audio) CLI_PRESET="$v";; esac
  printf 'Subtitles y/N [%s]: ' "$CLI_SUBS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_SUBS=1;; n|N|no|NO) CLI_SUBS=0;; esac
  printf 'Split chapters y/N [%s]: ' "$CLI_CHAPTERS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_CHAPTERS=1;; n|N|no|NO) CLI_CHAPTERS=0;; esac
  printf 'Resume partial downloads y/N [%s]: ' "$CLI_RESUME"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_RESUME=1;; n|N|no|NO) CLI_RESUME=0;; esac
  mkdir -p "$OUT" "$CACHE" "$(dirname "$CONF")"; tmp="$CONF.tmp.$$"
  {
    printf '# dowvideo V16.0.0 config\n'
    printf 'DOWVIDEO_OUT=%q\n' "$OUT"
    printf 'DOWVIDEO_CONCURRENT_FRAGMENTS=%q\n' "$CONCURRENT_FRAGS"
    printf 'DOWVIDEO_ADAPTIVE_FRAGS=%q\n' "$ADAPTIVE_FRAGS"
    printf 'DOWVIDEO_MIN_FREE_MB=%q\n' "$MIN_FREE_MB"
    printf 'DOWVIDEO_DEFAULT_PRESET=%q\n' "$CLI_PRESET"
    printf 'DOWVIDEO_AUDIO=%q\n' "$CLI_AUDIO"
    printf 'DOWVIDEO_META=%q\n' "$CLI_META"
    printf 'DOWVIDEO_NOTIFY=%q\n' "$CLI_NOTIFY"
    printf 'DOWVIDEO_SUBS=%q\n' "$CLI_SUBS"
    printf 'DOWVIDEO_CHAPTERS=%q\n' "$CLI_CHAPTERS"
    printf 'DOWVIDEO_RESUME=%q\n' "$CLI_RESUME"
  } > "$tmp"
  chmod 600 "$tmp" && mv "$tmp" "$CONF" && green "Đã lưu cấu hình: $CONF"
}
show_current_settings(){
  printf 'APP=%s\nOUT=%s\nCACHE=%s\nCONF=%s\n' "$APP" "$OUT" "$CACHE" "$CONF"
  printf 'PRESET=%s AUDIO=%s META=%s NOTIFY=%s JSON=%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_META" "$CLI_NOTIFY" "$CLI_JSON"
  printf 'HLS_FRAGMENTS=%s ADAPTIVE=%s SUBS=%s CHAPTERS=%s RESUME=%s MIN_FREE_MB=%s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$CLI_SUBS" "$CLI_CHAPTERS" "$CLI_RESUME" "$MIN_FREE_MB"
  [ -f "$CONF" ] && { echo '--- config ---'; cat "$CONF"; } || echo 'Config chưa có.'
}
self_test(){
  local fail=0 tmp
  for x in bash python curl; do command -v "$x" >/dev/null 2>&1 && green "[OK] $x" || { red "[FAIL] $x"; fail=1; }; done
  tmp="$CACHE/selftest.$$"; mkdir -p "$tmp"
  printf '%s\n' '<video src="https://cdn.example.test/v.mp4"></video>' > "$tmp/test.html"
  _extract "$tmp/test.html" "https://example.test/watch" "$tmp/out.tsv" >/dev/null 2>&1 && grep -q 'v.mp4' "$tmp/out.tsv" && green '[OK] X-RAY' || { red '[FAIL] X-RAY'; fail=1; }
  printf abc > "$tmp/bad.mp4"
  if command -v ffprobe >/dev/null 2>&1; then validate_file "$tmp/bad.mp4" && { red '[FAIL] validator accepted junk'; fail=1; } || green '[OK] validator rejects junk'; else yellow '[SKIP] ffprobe unavailable'; fi

  printf '%s\\n' 'Please complete CAPTCHA verification' > "$tmp/captcha.html"
  if classify_access_block "$tmp/captcha.html" '' ''; then
    [ "$BLOCK_KIND" = CAPTCHA ] && green '[OK] access guard detects CAPTCHA' || { red '[FAIL] CAPTCHA classification'; fail=1; }
  else red '[FAIL] CAPTCHA not detected'; fail=1; fi
  printf '%s\\n' 'Content protection: Widevine DRM' > "$tmp/drm.html"
  if classify_access_block "$tmp/drm.html" '' ''; then
    [ "$BLOCK_KIND" = DRM ] && green '[OK] access guard detects DRM' || { red '[FAIL] DRM classification'; fail=1; }
  else red '[FAIL] DRM not detected'; fail=1; fi
  printf '%s\\n' 'Sign in required' > "$tmp/login.html"
  if classify_access_block "$tmp/login.html" '' ''; then
    [ "$BLOCK_KIND" = LOGIN ] && green '[OK] access guard detects login wall' || { red '[FAIL] login classification'; fail=1; }
  else red '[FAIL] login wall not detected'; fail=1; fi
  if classify_access_block '' '' 403; then
    [ "$BLOCK_KIND" = ACCESS ] && green '[OK] access guard detects HTTP 403' || { red '[FAIL] HTTP 403 classification'; fail=1; }
  else red '[FAIL] HTTP 403 not detected'; fail=1; fi
  rm -rf "$tmp"
  [ "$fail" -eq 0 ] && green 'SELF-TEST PASS' || red 'SELF-TEST FAIL'
  return "$fail"
}
trace_redirects(){
  local url="$1" response code next hop=0
  echo "=== Redirect chain ==="
  while [ "$hop" -lt 8 ]; do
    response="$(curl -sS -o /dev/null -w '%{http_code}|%{redirect_url}' --max-time 15 "$url" 2>/dev/null)" || response='ERR|'
    code="${response%%|*}"; next="${response#*|}"
    printf '  [%s] %s\n' "$code" "$url"
    [ -n "$next" ] || break
    url="$next"; hop=$((hop+1))
  done
}
print_plan(){
  local url="$1"
  echo "=== DOWVIDEO V16.0.0 PLAN ==="
  printf 'URL: %s\nOutput: %s\nPreset: %s\nAudio-only: %s\nSubs: %s\nChapters: %s\n' "$url" "$OUT" "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  printf 'Fragments: %s (adaptive=%s)\nRetries: %s\nResume: %s\nRate: %s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$MAX_RETRIES" "$CLI_RESUME" "${CLI_RATE:-unlimited}"
  echo 'Flow: yt-dlp direct -> X-RAY HTML/iframe -> verified source -> yt-dlp/FFmpeg.'
  echo 'Plan only: no page request or media download is performed.'
}
watch_url(){
  local url="$1" interval="$WATCH_INTERVAL" count="$WATCH_COUNT" attempt=0 old_suppress="$SUPPRESS_FAILED"
  SUPPRESS_FAILED=1
  printf 'Watch: interval=%ss, attempts=%s (0 = vô hạn)\n' "$interval" "$count"
  while :; do
    attempt=$((attempt+1))
    printf '\n[WATCH %s] %s\n' "$attempt" "$(date -Iseconds 2>/dev/null)"
    if auto_download "$url"; then
      SUPPRESS_FAILED="$old_suppress"
      green 'Tải thành công; dừng watch.'
      return 0
    fi
    if [ "$count" -gt 0 ] && [ "$attempt" -ge "$count" ]; then
      SUPPRESS_FAILED="$old_suppress"
      record_failed "$url" "watch_exhausted"
      yellow 'Đã hết số lần thử.'
      return 1
    fi
    echo "Thử lại sau $interval giây. Ctrl-C để dừng."
    sleep "$interval" || { SUPPRESS_FAILED="$old_suppress"; return 130; }
  done
}
resume_queue(){
  local found=0 file
  echo 'Các phiên queue có trạng thái:'
  for file in "$CACHE"/queue_state_*.tsv; do
    [ -f "$file" ] || continue
    found=1
    printf '  %s\n' "$file"
  done
  [ "$found" = 1 ] || echo 'Không có queue đang dở. Chạy lại: batch FILE.'
}
# Run commands only after their functions have been declared.
if [ -n "$SUBCMD" ]; then
  case "$SUBCMD" in
    inspect) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; analyze_url "$CLI_URL"; exit $?;;
    fetch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; auto_download "$CLI_URL" "$CLI_URL"; exit $?;;
    batch) [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }; need_tools || exit 1; queue_run "$CLI_QUEUE"; exit $?;;
    queue-check)
      [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }
      parse_queue "$CLI_QUEUE" "$CACHE/queue-check.tsv" || exit 2
      printf 'Queue hợp lệ: %s mục. Không tải nội dung.\n' "$(wc -l < "$CACHE/queue-check.tsv" | tr -d ' ')"
      exit 0;;
    doctor) doctor; exit $?;;
    validate-all) need_tools || exit 1; validate_all; exit $?;;
    retry-failed) need_tools || exit 1; retry_failed; exit $?;;
    url-type) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; url_type "$CLI_URL"; exit 0;;
    stats) show_stats; exit 0;;
    cleanup) cleanup_cache; exit $?;;
    wizard) run_wizard; exit $?;;
    self-test) self_test; exit $?;;
    watch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; watch_url "$CLI_URL"; exit $?;;
    plan) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; print_plan "$CLI_URL"; exit 0;;
    resume) resume_queue; exit 0;;
    install-optional) install_optional_tools; exit $?;;
  esac
fi
if [ "$NON_INTERACTIVE" = 1 ]; then
  [ "$CLI_STATS" = 1 ] && { show_stats; exit 0; }
  [ "$CLI_CLEANUP" = 1 ] && { cleanup_cache; exit 0; }
  if [ "$PLAN_ONLY" = 1 ]; then
    valid_url "$CLI_URL" || { red 'Cần URL hợp lệ cho --plan.'; exit 2; }
    print_plan "$CLI_URL"; exit 0
  fi
  need_tools || exit 1
  [ -n "$CLI_QUEUE" ] && { queue_run "$CLI_QUEUE"; exit $?; }
  [ -n "$CLI_URL" ] || { usage; exit 2; }
  valid_url "$CLI_URL" || { red 'URL không hợp lệ.'; exit 2; }
  if [ "$CLI_AUTO" = 1 ]; then auto_download "$CLI_URL" "$CLI_URL"; else analyze_url "$CLI_URL"; fi
  exit $?
fi

disk_free_mb(){
  local k
  k="$(df -Pk "$OUT" 2>/dev/null | awk 'NR==2 {print $4; exit}')"
  case "$k" in ''|*[!0-9]*) printf '?';; *) awk -v k="$k" 'BEGIN{printf "%.0f",k/1024}';; esac
}
paint(){
  local code="$1"; shift
  if [ "$NO_COLOR" != 1 ] && [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then
    printf '\033[%sm%s\033[0m' "$code" "$*"
  else
    printf '%s' "$*"
  fi
}
term_width(){
  local dims w
  dims="$(stty size 2>/dev/null || true)"
  w="${dims##* }"
  case "$w" in ''|*[!0-9]*) w="$(tput cols 2>/dev/null || true)";; esac
  case "$w" in ''|*[!0-9]*) w=40;; esac
  [ "$w" -gt 44 ] && w=44
  [ "$w" -lt 32 ] && w=32
  TERM_WIDTH="$w"
}
rule(){ printf '%*s\n' "$TERM_WIDTH" '' | tr ' ' '='; }
heading(){ printf '\n'; paint '1;36' "== $1 =="; printf '\n'; }
menu_item(){ printf '  '; paint '1;33' "$(printf '%02d' "$1")"; printf '  %s\n' "$2"; }
menu_stats(){
  local free n=0 ok=0 fail=0 bytes=0 failed=0
  free="$(disk_free_mb)"
  if [ -s "$HISTORY" ]; then
    read -r n ok fail bytes < <(awk -F '\t' '{n++;b+=$5;if($4=="ok")o++;else f++}END{printf "%d %d %d %.2f",n+0,o+0,f+0,b/1073741824}' "$HISTORY")
  fi
  [ -f "$FAILED_Q" ] && failed="$(wc -l < "$FAILED_Q" | tr -d ' ')"
  printf '  '; paint '36' '[*]'; printf '  '; paint '1' 'SYSTEM STATUS'; printf '\n'
  printf '  Storage: %s MB free\n' "$free"
  printf '  Downloads: %s  OK:%s  ERR:%s\n' "$n" "$ok" "$fail"
  printf '  Failed queue: %s  HLS fragments: %s\n' "$failed" "$CONCURRENT_FRAGS"
  printf '  Preset: %s  Audio:%s  Subs:%s  Chapters:%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  local short_out="$OUT"
  short_out="${short_out/#$HOME/~}"
  [ "${#short_out}" -gt 29 ] && short_out="...${short_out: -26}"
  printf '  Save: %s\n' "$short_out"
  printf '  Adaptive: %s  Resume: %s  Meta: %s\n' "$ADAPTIVE_FRAGS" "$CLI_RESUME" "$CLI_META"
  printf '  Downloaded: %s GB\n' "$bytes"
}
render_menu(){
  term_width
  if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then printf '\033[H\033[2J'; fi
  printf '\n'; rule; printf '\n'
  paint '1;36' '       D O W V I D E O'; printf '\n'
  paint '2;37' '          V16.0.0 / TERMUX'; printf '\n\n'
  menu_stats; rule
  heading '01 PHAN TICH'
  menu_item 1 'X-RAY scan page'; menu_item 2 'Verify media candidate'; menu_item 10 'HTTP diagnostics'; menu_item 18 'URL type detector'; menu_item 26 'Redirect chain'
  heading '02 DOWNLOAD'
  menu_item 3 'AUTO analyze + download'; menu_item 4 'Verified HLS / DASH'; menu_item 5 'yt-dlp formats'; menu_item 11 'Batch queue (resume)'
  menu_item 27 'Plan only'; menu_item 28 'Resume queue status'; menu_item 29 'Watch URL'
  heading '03 LIBRARY & MAINTENANCE'
  menu_item 8 'URL candidate report'; menu_item 12 'Download history'; menu_item 13 'Statistics'; menu_item 14 'Clean old cache'; menu_item 16 'Validate files'; menu_item 17 'Retry failed URLs'
  heading '04 TOOLS & DIAGNOSTICS'
  menu_item 6 'Check required tools'; menu_item 7 'Update Termux tools'; menu_item 9 'Optional tools'; menu_item 15 'System doctor'; menu_item 24 'Self-test'
  heading '05 PREFERENCES'
  menu_item 19 'Quality preset'; menu_item 20 'Audio-only toggle'; menu_item 21 'Metadata toggle'; menu_item 22 'Android notification'; menu_item 23 'Setup wizard'; menu_item 25 'View configuration'
  menu_item 30 'Subtitles toggle'; menu_item 31 'Chapters toggle'; menu_item 32 'Resume toggle'; menu_item 33 'Adaptive fragments toggle'; menu_item 34 'Install missing optional tools'
  rule; printf '  '; paint '1;32' '00'; printf '  Exit\n'; rule
  printf '\n  '; paint '1;36' 'SELECT'; printf '  [00-34] > '
}

analyze_page(){ need_tools || return; ask_url && analyze_url "$INPUT_URL"; }
show_menu(){
  local choice
  while true; do
    render_menu
    IFS= read -r choice || exit 0
    case "$choice" in
      1) analyze_page; pause;; 2) verify_candidate; pause;; 3) download_direct; pause;;
      4) hls_download; pause;; 5) show_formats; pause;; 6) check_tools; pause;;
      7) update_tools; pause;; 8) show_report; pause;; 9) check_optional_tools; pause;; 10) http_diag; pause;;
      11) printf 'Queue file: '; IFS= read -r q; queue_run "$q"; pause;;
      12) show_history; pause;; 13) show_stats; pause;; 14) cleanup_cache; pause;;
      15) doctor; pause;; 16) validate_all; pause;; 17) retry_failed; pause;;
      18) printf 'URL: '; IFS= read -r u; url_type "$u"; pause;;
      19) printf 'Preset [best/1080p/720p/480p/worst/audio]: '; IFS= read -r p; case "$p" in best|1080p|720p|480p|worst) CLI_PRESET="$p"; CLI_AUDIO=0;; audio) CLI_PRESET=audio; CLI_AUDIO=1;; *) red 'Preset không hợp lệ.';; esac; pause;;
      20) if [ "$CLI_AUDIO" = 1 ]; then CLI_AUDIO=0; [ "$CLI_PRESET" = audio ] && CLI_PRESET=best; else CLI_AUDIO=1; fi; echo "Audio-only=$CLI_AUDIO"; pause;;
      21) [ "$CLI_META" = 1 ] && CLI_META=0 || CLI_META=1; echo "Metadata=$CLI_META"; pause;;
      22) [ "$CLI_NOTIFY" = 1 ] && CLI_NOTIFY=0 || CLI_NOTIFY=1; echo "Notify=$CLI_NOTIFY"; pause;;
      23) run_wizard; pause;; 24) self_test; pause;; 25) show_current_settings; pause;;
      26) printf 'URL: '; IFS= read -r u; trace_redirects "$u"; pause;;
      27) printf 'URL: '; IFS= read -r u; print_plan "$u"; pause;;
      28) resume_queue; pause;;
      29) printf 'URL: '; IFS= read -r u; printf 'Interval seconds [%s]: ' "$WATCH_INTERVAL"; IFS= read -r iv; case "$iv" in ''|*[!0-9]*) iv="$WATCH_INTERVAL";; esac; [ "$iv" -lt 30 ] && iv=30; printf 'Attempts (0=infinite): '; IFS= read -r cnt; case "$cnt" in ''|*[!0-9]*) cnt=0;; esac; WATCH_INTERVAL="$iv"; WATCH_COUNT="$cnt"; watch_url "$u"; pause;;
      30) [ "$CLI_SUBS" = 1 ] && CLI_SUBS=0 || CLI_SUBS=1; echo "Subs=$CLI_SUBS"; pause;;
      31) [ "$CLI_CHAPTERS" = 1 ] && CLI_CHAPTERS=0 || CLI_CHAPTERS=1; echo "Chapters=$CLI_CHAPTERS"; pause;;
      32) [ "$CLI_RESUME" = 1 ] && CLI_RESUME=0 || CLI_RESUME=1; echo "Resume=$CLI_RESUME"; pause;;
      33) [ "$ADAPTIVE_FRAGS" = 1 ] && ADAPTIVE_FRAGS=0 || ADAPTIVE_FRAGS=1; echo "Adaptive=$ADAPTIVE_FRAGS"; pause;;
      34) install_optional_tools; pause;;
      00|0) exit 0;; *) red 'Lựa chọn không hợp lệ.'; sleep 1;;
    esac
  done
}
show_menu

\t'/ }" "$3" "${4:-0}" "${5:-0}")" || { red 'Không khóa được history.'; return 1; }; }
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
analyze_url(){
  local page="$1" code
  save_page "$page"
  [ "$TRACE_REDIRECTS" = 1 ] && trace_redirects "$page"
  echo '[1/3] Đọc HTML công khai...'
  code="$(curl -LsS --compressed --max-time 30 -A "$(get_ua)" -D "$CACHE/page_headers.txt" -o "$HTML" -w '%{http_code}' "$page" 2>/dev/null)" || code=ERR
  if classify_access_block "$HTML" "$CACHE/page_headers.txt" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    record_failed "$page" "blocked_$BLOCK_KIND"
    return 3
  fi
  case "$code" in 2*) ;; *) red "Không lấy được HTML (HTTP $code)."; return 1;; esac
  echo '[2/3] Trích xuất ứng viên media...'
  _extract "$HTML" "$page" "$CANDIDATES" || return 1
  echo '[3/3] Hoàn tất: '"$CANDIDATES"
}
probe(){ local url="$1" ref="$2" kind="$3" body="$CACHE/probe.body" hdr="$CACHE/probe.hdr" code ctype; : > "$body"; : > "$hdr"; if [[ "$kind" == HLS || "$kind" == DASH ]]; then code=$(curl -LsS --compressed --max-time 20 --range 0-65535 -A "$(get_ua)" -e "$ref" -D "$hdr" -o "$body" -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; else code=$(curl -ILsS --max-time 15 -A "$(get_ua)" -e "$ref" -D "$hdr" -o /dev/null -w '%{http_code}' "$url" 2>/dev/null) || code=ERR; fi; ctype=$(grep -i '^content-type:' "$hdr" | tail -1 | tr -d '\r'); echo "HTTP $code ${ctype:-}";
  if classify_access_block "$body" "$hdr" "$code"; then
    show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
    return 3
  fi
  if [ "$VERIFY_TYPES" = 1 ] && [[ "$code" == 2* ]]; then
    case "$kind" in
      MEDIA) [[ "$ctype" =~ ^(video/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải video: ${ctype:-unknown}"; return 1; };;
      AUDIO) [[ "$ctype" =~ ^(audio/|application/octet-stream|binary/octet-stream) ]] || { yellow "Content-Type không phải audio: ${ctype:-unknown}"; return 1; };;
    esac
  fi
  if head -c 8192 "$body" | grep -q '^#EXTM3U'; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if grep -Eqi '<MPD([ >])' "$body"; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; if [[ "$code" == 2* ]] && [[ "$ctype" =~ (video/|octet-stream) ]]; then printf '%s\n' "$url" > "$VERIFIED"; printf '%s\n' "$ref" > "$VERIFIED_REF"; return 0; fi; return 1; }
verify_candidate(){ [ -s "$CANDIDATES" ] || { red 'Chạy mục 1 trước.'; return 1; }; awk -F '\t' '{printf "%2d. %-24s %-7s %s\n",NR,$1,$2,$4}' "$CANDIDATES"; printf 'Chọn số: '; read -r n; [[ "$n" =~ ^[0-9]+$ ]] || return 1; IFS=$'\t' read -r status kind where url < <(sed -n "${n}p" "$CANDIDATES"); [[ "$status" == PLACEHOLDER* ]] && { red 'Placeholder.'; return 1; }; probe "$url" "${PAGE_URL:-}" "$kind"; }
fingerprint(){ local f="$1" s h t; s=$(wc -c < "$f"|tr -d ' '); h=$(head -c 1048576 "$f"|sha256sum|awk '{print $1}'); t=$(tail -c 1048576 "$f"|sha256sum|awk '{print $1}'); printf '%s:%s:%s' "$s" "$h" "$t"; }
validate_file(){ local f="$1" s d v; [ -s "$f" ] || return 1; s=$(wc -c < "$f"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null|head -1); if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then v=$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); else v=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_type -of csv=p=0 "$f" 2>/dev/null|head -1); fi; [ -n "$v" ] && [ -n "$d" ] && [ "$s" -ge "$MIN_SIZE" ] && awk -v d="$d" -v m="$MIN_DURATION" 'BEGIN{exit !(d>=m)}'; }
unique_dest(){ local stem="$1" ext="$2" n=0 p; while :; do p="$OUT/$stem${n:+_$n}.$ext"; [ -e "$p" ] || { printf '%s' "$p"; return; }; n=$((n+1)); done; }
move_valid(){ local work="$1" src="$2" f dest fp; while IFS= read -r -d '' f; do if validate_file "$f"; then fp=$(fingerprint "$f"); if grep -Fq "$fp" "$FP_FILE" 2>/dev/null; then yellow 'Fingerprint đã từng xuất hiện; vẫn giữ bản tải mới để tránh xóa nhầm.'; fi; dest=$(unique_dest "$(basename "${f%.*}")" "${f##*.}"); mv "$f" "$dest" || return 1; append_locked "$FP_FILE" "$(printf '%s\t%s' "$fp" "$dest")" || yellow 'Không ghi được fingerprint.'; local s d; s=$(wc -c < "$dest"|tr -d ' '); d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dest" 2>/dev/null|head -1); record "$src" "$dest" ok "$s" "$d"; if [ "$CLI_META" = 1 ]; then local info="${f%.*}.info.json" target="${dest%.*}.info.json"; [ -f "$info" ] && mv "$info" "$target"; fi; green "Đã lưu video hợp lệ: $dest"; report_success "$src" "$dest"; return 0; fi; yellow "Loại tệp không hợp lệ: $(basename "$f")"; rm -f "$f"; done < <(find "$work" -type f \( -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.m4v' -o -iname '*.ts' -o -iname '*.m4a' -o -iname '*.mp3' \) -print0); return 1; }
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
adaptive_fragments(){
  local url="$1" elapsed
  [ "$ADAPTIVE_FRAGS" = 1 ] || { printf '%s' "$CONCURRENT_FRAGS"; return 0; }
  # Measure time-to-first-byte against the actual source, not an unrelated host.
  elapsed="$(curl -L -sS --range 0-4095 --max-filesize 65536 -o /dev/null -w '%{time_starttransfer}' --max-time 8 "$url" 2>/dev/null)" || elapsed=''
  case "$elapsed" in ''|*[!0-9.]*) printf '%s' "$CONCURRENT_FRAGS"; return 0;; esac
  if awk -v t="$elapsed" 'BEGIN{exit !(t>4.0)}'; then
    printf '4'
  elif awk -v t="$elapsed" 'BEGIN{exit !(t>2.0)}'; then
    local half=$((CONCURRENT_FRAGS/2)); [ "$half" -lt 4 ] && half=4; printf '%s' "$half"
  else
    printf '%s' "$CONCURRENT_FRAGS"
  fi
}
ytdlp_download(){
  local url="$1" ref="$2" key work rc try=1 tmpl fmt frags
  key=$(printf '%s' "$url"|sha256sum|awk '{print substr($1,1,20)}')
  work="$CACHE/jobs/$key"; mkdir -p "$work"
  [ "$DRY_RUN" = 1 ] && { echo "[DRY-RUN] yt-dlp $url"; return 0; }
  check_disk || return 1
  tmpl="$CLI_TEMPLATE"; [ -n "$tmpl" ] || tmpl='%(title).150B [%(id)s].%(ext)s'
  case "$tmpl" in *'/'*) red 'Template cannot contain path separators'; return 1;; esac
  fmt=$(format_selector)
  frags="$(adaptive_fragments "$url")"
  local -a a
  a=(--no-warnings --no-playlist --no-overwrites --progress
     --retries "$MAX_RETRIES" --fragment-retries "$MAX_RETRIES"
     --retry-sleep 1 --socket-timeout 25 --concurrent-fragments "$frags"
     --buffer-size 32K -f "$fmt" -o "$work/$tmpl")
  [ -n "$ref" ] && a+=(--referer "$ref")
  [ -n "$CLI_COOKIES" ] && [ -f "$CLI_COOKIES" ] && a+=(--cookies "$CLI_COOKIES")
  [ -n "$CLI_PROXY" ] && a+=(--proxy "$CLI_PROXY")
  [ -n "$CLI_RATE" ] && a+=(--limit-rate "$CLI_RATE")
  [ "$CLI_META" = 1 ] && a+=(--write-info-json)
  [ "$CLI_SUBS" = 1 ] && a+=(--write-subs --write-auto-subs --sub-langs 'vi,en' --embed-subs)
  [ "$CLI_CHAPTERS" = 1 ] && a+=(--split-chapters)
  [ "$CLI_RESUME" = 0 ] && a+=(--no-continue)
  if [ "$CLI_AUDIO" = 1 ] || [ "$CLI_PRESET" = audio ]; then
    a+=(-x --audio-format m4a --audio-quality 0)
  else
    a+=(--merge-output-format mp4)
  fi
  while [ "$try" -le 3 ]; do
    echo "[TURBO] lần $try/3 | fragments=$frags | preset=$CLI_PRESET | resume=$CLI_RESUME | subs=$CLI_SUBS | chapters=$CLI_CHAPTERS"
    yt-dlp "${a[@]}" "$url" 2>&1 | tee "$work/yt-dlp.log"
    rc=${PIPESTATUS[0]}
    if grep -Eiq 'captcha|verify you are human|hcaptcha|recaptcha|turnstile|widevine|playready|fairplay|drm|license acquisition|sign[ -]?in required|log[ -]?in required|authentication required|http error 401|http error 403|access denied|forbidden' "$work/yt-dlp.log"; then
      if classify_access_block "$work/yt-dlp.log" '' ''; then
        show_access_block "$BLOCK_KIND" "$BLOCK_MESSAGE"
      else
        red 'Nguồn có dấu hiệu bị giới hạn truy cập; đã dừng fallback/retry.'
      fi
      record_failed "$url" access_guard
      return 3
    fi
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
auto_download(){ local page="$1"; save_page "$page"; if [ "$DRY_RUN" = 1 ]; then analyze_url "$page"; return $?; fi; local work="$CACHE/plugin_$$"; mkdir -p "$work"; try_plugins "$page" "$page" "$work" && move_valid "$work" "$page" && return 0; ytdlp_download "$page" "$page" && return 0; auto_scan "$page"; local rc=$?; [ "$rc" -eq 0 ] || [ "$SUPPRESS_FAILED" = 1 ] || record_failed "$page" no_valid_media; return "$rc"; }
download_direct(){ need_tools || return; ask_url || return; auto_download "$INPUT_URL"; }
hls_download(){ need_tools || return; local u ref name; [ -s "$VERIFIED" ] || { ask_url || return; probe "$INPUT_URL" "${PAGE_URL:-}" AUTO || return 1; }; u=$(head -1 "$VERIFIED"); ref=''; [ -s "$VERIFIED_REF" ] && ref=$(head -1 "$VERIFIED_REF"); printf 'Tên file: '; read -r name; [ -n "$name" ] || name="media_$(date +%Y%m%d_%H%M%S)"; DRY_RUN=0; ffmpeg_download "$u" "$ref"; }
show_formats(){ need_tools || return; ask_url || return; yt-dlp -F "$INPUT_URL"; }
http_diag(){ ask_url || return; curl -ILsS --max-time 20 -A "$(get_ua)" "$INPUT_URL" | grep -Ei 'HTTP/|content-type:|content-length:|accept-ranges:|location:'|tail -12; }
check_tools(){
  local x missing=0
  echo '=== Công cụ BẮT BUỘC ==='
  for x in bash curl python yt-dlp ffmpeg ffprobe sha256sum; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[OK] $x: $(command -v "$x")"
    else
      red "[THIẾU] $x"
      missing=1
    fi
  done
  [ "$missing" -eq 0 ] && green 'Đã đủ công cụ bắt buộc.' || yellow 'Chọn mục 07 để cài/cập nhật các gói cơ bản.'
}
check_optional_tools(){
  local found=0 browser=''
  echo '=== Công cụ TÙY CHỌN (không bắt buộc) ==='
  for x in aria2c node N_m3u8DL-RE termux-notification; do
    if command -v "$x" >/dev/null 2>&1; then
      green "[CÓ] $x: $(command -v "$x")"; found=1
    else
      yellow "[CHƯA CÀI] $x"
    fi
  done
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  if [ -n "$browser" ]; then
    green "[CÓ] Chromium: $browser (chromium/chromium-browser dùng chung)"
    found=1
  else
    yellow '[CHƯA CÀI] Chromium (cung cấp lệnh chromium-browser)'
  fi
  [ "$found" -gt 0 ] || yellow 'Các công cụ tùy chọn còn thiếu sẽ được cài ở mục 34.'
}
install_nodejs(){
  command -v node >/dev/null 2>&1 && { green "Node.js đã có: $(node --version 2>/dev/null)"; return 0; }
  pkg install -y nodejs-lts || return 1
  command -v node >/dev/null 2>&1 || { red 'Cài Node.js xong nhưng không tìm thấy lệnh node.'; return 1; }
  green "Node.js: $(node --version 2>/dev/null)"
}
install_chromium(){
  local browser
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] && { green "Chromium đã có: $browser"; return 0; }
  yellow 'Chromium cần kho X11 của Termux và dung lượng cài đặt lớn.'
  pkg install -y x11-repo || return 1
  pkg update -y || return 1
  pkg install -y chromium || return 1
  browser="$(command -v chromium-browser 2>/dev/null || command -v chromium 2>/dev/null || true)"
  [ -n "$browser" ] || { red 'Gói Chromium cài xong nhưng chưa tìm thấy lệnh chạy.'; return 1; }
  green "Chromium: $browser"
}
install_nm3u8dlre(){
  local machine asset_key api_json asset_url work archive found install_dir wrapper
  command -v N_m3u8DL-RE >/dev/null 2>&1 && {
    green 'N_m3u8DL-RE đã có.'
    return 0
  }
  machine="$(uname -m 2>/dev/null || true)"
  case "$machine" in
    aarch64|arm64) asset_key='android-bionic-arm64';;
    x86_64|amd64) asset_key='android-bionic-x64';;
    *) red "N_m3u8DL-RE không có gói Android Bionic cho kiến trúc: $machine"; return 1;;
  esac
  pkg install -y openssl || return 1
  api_json="$CACHE/nm3u8-release.json"
  curl -fLsS --retry 3 --connect-timeout 15 --max-time 60 \
    -H 'Accept: application/vnd.github+json' \
    'https://api.github.com/repos/nilaoda/N_m3u8DL-RE/releases/latest' -o "$api_json" || {
      red 'Không lấy được danh sách release N_m3u8DL-RE từ GitHub.'
      return 1
    }
  asset_url="$(python - "$api_json" "$asset_key" <<'PY'
import json,sys
try:
    data=json.load(open(sys.argv[1],encoding='utf-8'))
    key=sys.argv[2]
    assets=data.get('assets',[])
    candidates=[a for a in assets if key in a.get('name','') and a.get('name','').endswith(('.tar.gz','.tgz','.zip'))]
    candidates.sort(key=lambda a: (not a['name'].endswith(('.tar.gz','.tgz')), a['name']))
    print(candidates[0]['browser_download_url'] if candidates else '')
except Exception:
    print('')
PY
)"
  [ -n "$asset_url" ] || { red "Release mới nhất không có asset $asset_key."; return 1; }
  work="$(mktemp -d "$CACHE/nm3u8.XXXXXX")" || return 1
  mkdir -p "$work/extract"
  archive="$work/$(basename "$asset_url")"
  if ! curl -fL --retry 3 --connect-timeout 15 --max-time 300 "$asset_url" -o "$archive"; then
    rm -rf "$work"; red 'Tải N_m3u8DL-RE thất bại.'; return 1
  fi
  case "$archive" in
    *.tar.gz|*.tgz) tar -xzf "$archive" -C "$work/extract" || { rm -rf "$work"; return 1; };;
    *.zip)
      command -v unzip >/dev/null 2>&1 || pkg install -y unzip || { rm -rf "$work"; return 1; }
      unzip -q "$archive" -d "$work/extract" || { rm -rf "$work"; return 1; };;
    *) rm -rf "$work"; red 'Định dạng N_m3u8DL-RE không được hỗ trợ.'; return 1;;
  esac
  found="$(find "$work/extract" -type f -name N_m3u8DL-RE -print -quit)"
  [ -n "$found" ] || { rm -rf "$work"; red 'Không tìm thấy binary N_m3u8DL-RE trong gói.'; return 1; }
  install_dir="$PREFIX/lib/dowvideo-nm3u8dlre"
  mkdir -p "$install_dir" "$PREFIX/bin" || { rm -rf "$work"; return 1; }
  cp -a "$(dirname "$found")/." "$install_dir/" || { rm -rf "$work"; return 1; }
  install -m 755 "$found" "$install_dir/N_m3u8DL-RE" || { rm -rf "$work"; return 1; }
  wrapper="$PREFIX/bin/N_m3u8DL-RE"
  cat > "$wrapper" <<'SH'
#!/data/data/com.termux/files/usr/bin/sh
PFX="${PREFIX:-/data/data/com.termux/files/usr}"
export LD_LIBRARY_PATH="$PFX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$PFX/lib/dowvideo-nm3u8dlre/N_m3u8DL-RE" "$@"
SH
  chmod 755 "$wrapper"
  rm -rf "$work"
  if "$wrapper" --help >/dev/null 2>&1; then
    green 'N_m3u8DL-RE đã cài và chạy thử --help thành công.'
  else
    red 'Binary đã cài nhưng kiểm tra khởi động thất bại; xem mục 15 Doctor và lỗi thư viện.'
    return 1
  fi
}
install_optional_tools(){
  command -v pkg >/dev/null 2>&1 || { red 'Chỉ hỗ trợ cài công cụ tự động trong Termux.'; return 1; }
  [ -n "${PREFIX:-}" ] || { red 'Không xác định được PREFIX của Termux.'; return 1; }
  local failed=0
  echo '=== CÀI TOÀN BỘ CÔNG CỤ TÙY CHỌN CÒN THIẾU ==='
  echo 'Node.js LTS + Chromium (X11) + N_m3u8DL-RE Android Bionic'
  pkg update -y || return 1
  install_nodejs || failed=1
  install_chromium || failed=1
  install_nm3u8dlre || failed=1
  echo
  check_optional_tools
  if [ "$failed" = 0 ]; then
    green 'Hoàn tất cài đặt các công cụ còn thiếu.'
    return 0
  fi
  yellow 'Một số công cụ chưa cài được. Công cụ đã cài thành công vẫn được giữ lại; xem lỗi phía trên.'
  return 1
}
update_tools(){ pkg update -y && pkg upgrade -y && pkg install -y curl python ffmpeg yt-dlp; }
show_report(){ [ -s "$CANDIDATES" ] && cat "$CANDIDATES" || yellow 'Chưa có báo cáo.'; }
show_history(){ [ -s "$HISTORY" ] && tail -n30 "$HISTORY" || yellow 'Chưa có lịch sử.'; }
parse_queue(){
  local file="$1" dest="$2"
  : > "$dest"
  if [[ "$file" == *.json ]]; then
    python - "$file" > "$dest" <<'PY'
import json, sys
from urllib.parse import urlparse
try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        data = json.load(stream)
except Exception as exc:
    print(f"Queue JSON lỗi: {exc}", file=sys.stderr)
    sys.exit(2)
items = data.get("items", []) if isinstance(data, dict) else data
if not isinstance(items, list):
    print("Queue JSON phải là mảng URL hoặc object có items.", file=sys.stderr)
    sys.exit(2)
for item in items:
    if isinstance(item, str):
        url, mode, referer = item, "auto", item
    elif isinstance(item, dict):
        url = item.get("url", "")
        mode = item.get("mode", "auto")
        referer = item.get("referer", url)
    else:
        continue
    if not all(isinstance(v, str) for v in (url, mode, referer)):
        continue
    if any(ch in value for value in (url, mode, referer) for ch in ("\t", "\r", "\n")):
        continue
    parsed = urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.netloc:
        continue
    if mode not in ("auto", "xray"):
        mode = "auto"
    if not referer:
        referer = url
    print(f"{url}\t{mode}\t{referer}")
PY
    return $?
  fi
  local url mode referer
  while IFS=$'\t' read -r url mode referer || [ -n "${url:-}" ]; do
    url="${url%$'\r'}"; mode="${mode%$'\r'}"; referer="${referer%$'\r'}"
    case "$url" in ''|'#'*) continue;; esac
    valid_url "$url" || continue
    case "$mode" in auto|xray) ;; *) mode=auto;; esac
    printf '%s\t%s\t%s\n' "$url" "$mode" "${referer:-$url}" >> "$dest"
  done < "$file"
}
queue_run(){
  local q="$1"
  [ -f "$q" ] || { red 'Không tìm thấy queue.'; return 1; }
  parse_queue "$q" "$CACHE/queue.tsv" || return 1
  local fingerprint qhash state_file u m r ok=0 fail=0 skipped=0 idx=0 start_idx=0 resume_idx=0 item_ok
  fingerprint="$(sha256sum "$q" | awk '{print $1}')"
  qhash="$(printf '%s' "$fingerprint" | sha256sum | awk '{print substr($1,1,20)}')"
  state_file="$CACHE/queue_state_$qhash.tsv"
  if [ "$CLI_RESUME" = 0 ]; then rm -f "$state_file" "$state_file.tmp"; fi
  if [ "$CLI_RESUME" = 1 ] && [ -f "$state_file" ]; then
    start_idx="$(awk -F '\t' -v fp="$fingerprint" '$1=="fingerprint" && $2==fp {valid=1} $1=="idx" && valid {print $2; exit}' "$state_file")"
    case "$start_idx" in ''|*[!0-9]*) start_idx=0;; esac
    [ "$start_idx" -gt 0 ] && yellow "Resume: tiếp tục từ mục $((start_idx+1))."
  fi
  resume_idx="$start_idx"
  if [ "$CLI_JOBS" -gt 1 ]; then
    yellow "Termux: queue vẫn chạy tuần tự để tránh xung đột tệp (jobs=$CLI_JOBS)."
  fi
  while IFS=$'\t' read -r u m r || [ -n "${u:-}" ]; do
    [ -n "$u" ] || continue
    idx=$((idx+1))
    if [ "$idx" -le "$start_idx" ]; then skipped=$((skipped+1)); continue; fi
    printf '[%s] %s\n' "$idx" "$u"
    item_ok=0
    if [ "$m" = xray ]; then
      if analyze_url "$u"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    else
      if auto_download "$u" "$r"; then ok=$((ok+1)); item_ok=1; else fail=$((fail+1)); fi
    fi
    if [ "$CLI_RESUME" = 1 ]; then
      if [ "$item_ok" = 1 ] && [ "$idx" -eq $((resume_idx+1)) ]; then resume_idx="$idx"; fi
      { printf 'fingerprint\t%s\n' "$fingerprint"; printf 'idx\t%s\n' "$resume_idx"; } > "$state_file.tmp"
      mv "$state_file.tmp" "$state_file"
    fi
  done < "$CACHE/queue.tsv"
  if [ "$CLI_RESUME" = 1 ] && [ "$fail" -eq 0 ]; then rm -f "$state_file"; fi
  echo "Queue: $ok thành công, $fail lỗi, $skipped đã bỏ qua."
  [ "$fail" -eq 0 ]
}
report_success(){
  local url="$1" output="$2"
  if [ "$CLI_JSON" = 1 ]; then
    python - "$url" "$output" <<'PY'
import sys,json,datetime
print(json.dumps({"time":datetime.datetime.now().astimezone().isoformat(),"status":"ok","url":sys.argv[1],"output":sys.argv[2]},ensure_ascii=False))
PY
  fi
  if [ "$CLI_NOTIFY" = 1 ] && command -v termux-notification >/dev/null 2>&1; then
    termux-notification --title "dowvideo V16.0.0" --content "$(basename "$output")" 2>/dev/null || true
  fi
}
doctor(){
  echo "dowvideo V16.0.0 doctor"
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
  echo '=== DOWVIDEO V14 SETUP ==='
  printf 'Output folder [%s]: ' "$OUT"; IFS= read -r v; [ -n "$v" ] && OUT="$v"
  printf 'HLS fragments 4..16 [%s]: ' "$CONCURRENT_FRAGS"; IFS= read -r v
  if [[ "$v" =~ ^[0-9]+$ ]]; then [ "$v" -lt 4 ] && v=4; [ "$v" -gt 16 ] && v=16; CONCURRENT_FRAGS="$v"; fi
  printf 'Adaptive fragments y/N [%s]: ' "$ADAPTIVE_FRAGS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) ADAPTIVE_FRAGS=1;; n|N|no|NO) ADAPTIVE_FRAGS=0;; esac
  printf 'Minimum free MB [%s]: ' "$MIN_FREE_MB"; IFS= read -r v; [[ "$v" =~ ^[0-9]+$ ]] && MIN_FREE_MB="$v"
  printf 'Preset [best/1080p/720p/480p/worst/audio] [%s]: ' "$CLI_PRESET"; IFS= read -r v
  case "$v" in best|1080p|720p|480p|worst|audio) CLI_PRESET="$v";; esac
  printf 'Subtitles y/N [%s]: ' "$CLI_SUBS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_SUBS=1;; n|N|no|NO) CLI_SUBS=0;; esac
  printf 'Split chapters y/N [%s]: ' "$CLI_CHAPTERS"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_CHAPTERS=1;; n|N|no|NO) CLI_CHAPTERS=0;; esac
  printf 'Resume partial downloads y/N [%s]: ' "$CLI_RESUME"; IFS= read -r v
  case "$v" in y|Y|yes|YES) CLI_RESUME=1;; n|N|no|NO) CLI_RESUME=0;; esac
  mkdir -p "$OUT" "$CACHE" "$(dirname "$CONF")"; tmp="$CONF.tmp.$$"
  {
    printf '# dowvideo V16.0.0 config\n'
    printf 'DOWVIDEO_OUT=%q\n' "$OUT"
    printf 'DOWVIDEO_CONCURRENT_FRAGMENTS=%q\n' "$CONCURRENT_FRAGS"
    printf 'DOWVIDEO_ADAPTIVE_FRAGS=%q\n' "$ADAPTIVE_FRAGS"
    printf 'DOWVIDEO_MIN_FREE_MB=%q\n' "$MIN_FREE_MB"
    printf 'DOWVIDEO_DEFAULT_PRESET=%q\n' "$CLI_PRESET"
    printf 'DOWVIDEO_AUDIO=%q\n' "$CLI_AUDIO"
    printf 'DOWVIDEO_META=%q\n' "$CLI_META"
    printf 'DOWVIDEO_NOTIFY=%q\n' "$CLI_NOTIFY"
    printf 'DOWVIDEO_SUBS=%q\n' "$CLI_SUBS"
    printf 'DOWVIDEO_CHAPTERS=%q\n' "$CLI_CHAPTERS"
    printf 'DOWVIDEO_RESUME=%q\n' "$CLI_RESUME"
  } > "$tmp"
  chmod 600 "$tmp" && mv "$tmp" "$CONF" && green "Đã lưu cấu hình: $CONF"
}
show_current_settings(){
  printf 'APP=%s\nOUT=%s\nCACHE=%s\nCONF=%s\n' "$APP" "$OUT" "$CACHE" "$CONF"
  printf 'PRESET=%s AUDIO=%s META=%s NOTIFY=%s JSON=%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_META" "$CLI_NOTIFY" "$CLI_JSON"
  printf 'HLS_FRAGMENTS=%s ADAPTIVE=%s SUBS=%s CHAPTERS=%s RESUME=%s MIN_FREE_MB=%s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$CLI_SUBS" "$CLI_CHAPTERS" "$CLI_RESUME" "$MIN_FREE_MB"
  [ -f "$CONF" ] && { echo '--- config ---'; cat "$CONF"; } || echo 'Config chưa có.'
}
self_test(){
  local fail=0 tmp
  for x in bash python curl; do command -v "$x" >/dev/null 2>&1 && green "[OK] $x" || { red "[FAIL] $x"; fail=1; }; done
  tmp="$CACHE/selftest.$$"; mkdir -p "$tmp"
  printf '%s\n' '<video src="https://cdn.example.test/v.mp4"></video>' > "$tmp/test.html"
  _extract "$tmp/test.html" "https://example.test/watch" "$tmp/out.tsv" >/dev/null 2>&1 && grep -q 'v.mp4' "$tmp/out.tsv" && green '[OK] X-RAY' || { red '[FAIL] X-RAY'; fail=1; }
  printf abc > "$tmp/bad.mp4"
  if command -v ffprobe >/dev/null 2>&1; then validate_file "$tmp/bad.mp4" && { red '[FAIL] validator accepted junk'; fail=1; } || green '[OK] validator rejects junk'; else yellow '[SKIP] ffprobe unavailable'; fi

  printf '%s\\n' 'Please complete CAPTCHA verification' > "$tmp/captcha.html"
  if classify_access_block "$tmp/captcha.html" '' ''; then
    [ "$BLOCK_KIND" = CAPTCHA ] && green '[OK] access guard detects CAPTCHA' || { red '[FAIL] CAPTCHA classification'; fail=1; }
  else red '[FAIL] CAPTCHA not detected'; fail=1; fi
  printf '%s\\n' 'Content protection: Widevine DRM' > "$tmp/drm.html"
  if classify_access_block "$tmp/drm.html" '' ''; then
    [ "$BLOCK_KIND" = DRM ] && green '[OK] access guard detects DRM' || { red '[FAIL] DRM classification'; fail=1; }
  else red '[FAIL] DRM not detected'; fail=1; fi
  printf '%s\\n' 'Sign in required' > "$tmp/login.html"
  if classify_access_block "$tmp/login.html" '' ''; then
    [ "$BLOCK_KIND" = LOGIN ] && green '[OK] access guard detects login wall' || { red '[FAIL] login classification'; fail=1; }
  else red '[FAIL] login wall not detected'; fail=1; fi
  if classify_access_block '' '' 403; then
    [ "$BLOCK_KIND" = ACCESS ] && green '[OK] access guard detects HTTP 403' || { red '[FAIL] HTTP 403 classification'; fail=1; }
  else red '[FAIL] HTTP 403 not detected'; fail=1; fi
  rm -rf "$tmp"
  [ "$fail" -eq 0 ] && green 'SELF-TEST PASS' || red 'SELF-TEST FAIL'
  return "$fail"
}
trace_redirects(){
  local url="$1" response code next hop=0
  echo "=== Redirect chain ==="
  while [ "$hop" -lt 8 ]; do
    response="$(curl -sS -o /dev/null -w '%{http_code}|%{redirect_url}' --max-time 15 "$url" 2>/dev/null)" || response='ERR|'
    code="${response%%|*}"; next="${response#*|}"
    printf '  [%s] %s\n' "$code" "$url"
    [ -n "$next" ] || break
    url="$next"; hop=$((hop+1))
  done
}
print_plan(){
  local url="$1"
  echo "=== DOWVIDEO V16.0.0 PLAN ==="
  printf 'URL: %s\nOutput: %s\nPreset: %s\nAudio-only: %s\nSubs: %s\nChapters: %s\n' "$url" "$OUT" "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  printf 'Fragments: %s (adaptive=%s)\nRetries: %s\nResume: %s\nRate: %s\n' "$CONCURRENT_FRAGS" "$ADAPTIVE_FRAGS" "$MAX_RETRIES" "$CLI_RESUME" "${CLI_RATE:-unlimited}"
  echo 'Flow: yt-dlp direct -> X-RAY HTML/iframe -> verified source -> yt-dlp/FFmpeg.'
  echo 'Plan only: no page request or media download is performed.'
}
watch_url(){
  local url="$1" interval="$WATCH_INTERVAL" count="$WATCH_COUNT" attempt=0 old_suppress="$SUPPRESS_FAILED"
  SUPPRESS_FAILED=1
  printf 'Watch: interval=%ss, attempts=%s (0 = vô hạn)\n' "$interval" "$count"
  while :; do
    attempt=$((attempt+1))
    printf '\n[WATCH %s] %s\n' "$attempt" "$(date -Iseconds 2>/dev/null)"
    if auto_download "$url"; then
      SUPPRESS_FAILED="$old_suppress"
      green 'Tải thành công; dừng watch.'
      return 0
    fi
    if [ "$count" -gt 0 ] && [ "$attempt" -ge "$count" ]; then
      SUPPRESS_FAILED="$old_suppress"
      record_failed "$url" "watch_exhausted"
      yellow 'Đã hết số lần thử.'
      return 1
    fi
    echo "Thử lại sau $interval giây. Ctrl-C để dừng."
    sleep "$interval" || { SUPPRESS_FAILED="$old_suppress"; return 130; }
  done
}
resume_queue(){
  local found=0 file
  echo 'Các phiên queue có trạng thái:'
  for file in "$CACHE"/queue_state_*.tsv; do
    [ -f "$file" ] || continue
    found=1
    printf '  %s\n' "$file"
  done
  [ "$found" = 1 ] || echo 'Không có queue đang dở. Chạy lại: batch FILE.'
}
# Run commands only after their functions have been declared.
if [ -n "$SUBCMD" ]; then
  case "$SUBCMD" in
    inspect) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; analyze_url "$CLI_URL"; exit $?;;
    fetch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; auto_download "$CLI_URL" "$CLI_URL"; exit $?;;
    batch) [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }; need_tools || exit 1; queue_run "$CLI_QUEUE"; exit $?;;
    queue-check)
      [ -n "$CLI_QUEUE" ] || { red 'Cần file queue.'; exit 2; }
      parse_queue "$CLI_QUEUE" "$CACHE/queue-check.tsv" || exit 2
      printf 'Queue hợp lệ: %s mục. Không tải nội dung.\n' "$(wc -l < "$CACHE/queue-check.tsv" | tr -d ' ')"
      exit 0;;
    doctor) doctor; exit $?;;
    validate-all) need_tools || exit 1; validate_all; exit $?;;
    retry-failed) need_tools || exit 1; retry_failed; exit $?;;
    url-type) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; url_type "$CLI_URL"; exit 0;;
    stats) show_stats; exit 0;;
    cleanup) cleanup_cache; exit $?;;
    wizard) run_wizard; exit $?;;
    self-test) self_test; exit $?;;
    watch) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; need_tools || exit 1; watch_url "$CLI_URL"; exit $?;;
    plan) valid_url "$CLI_URL" || { red 'Cần URL hợp lệ.'; exit 2; }; print_plan "$CLI_URL"; exit 0;;
    resume) resume_queue; exit 0;;
    install-optional) install_optional_tools; exit $?;;
  esac
fi
if [ "$NON_INTERACTIVE" = 1 ]; then
  [ "$CLI_STATS" = 1 ] && { show_stats; exit 0; }
  [ "$CLI_CLEANUP" = 1 ] && { cleanup_cache; exit 0; }
  if [ "$PLAN_ONLY" = 1 ]; then
    valid_url "$CLI_URL" || { red 'Cần URL hợp lệ cho --plan.'; exit 2; }
    print_plan "$CLI_URL"; exit 0
  fi
  need_tools || exit 1
  [ -n "$CLI_QUEUE" ] && { queue_run "$CLI_QUEUE"; exit $?; }
  [ -n "$CLI_URL" ] || { usage; exit 2; }
  valid_url "$CLI_URL" || { red 'URL không hợp lệ.'; exit 2; }
  if [ "$CLI_AUTO" = 1 ]; then auto_download "$CLI_URL" "$CLI_URL"; else analyze_url "$CLI_URL"; fi
  exit $?
fi

disk_free_mb(){
  local k
  k="$(df -Pk "$OUT" 2>/dev/null | awk 'NR==2 {print $4; exit}')"
  case "$k" in ''|*[!0-9]*) printf '?';; *) awk -v k="$k" 'BEGIN{printf "%.0f",k/1024}';; esac
}
paint(){
  local code="$1"; shift
  if [ "$NO_COLOR" != 1 ] && [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then
    printf '\033[%sm%s\033[0m' "$code" "$*"
  else
    printf '%s' "$*"
  fi
}
term_width(){
  local dims w
  dims="$(stty size 2>/dev/null || true)"
  w="${dims##* }"
  case "$w" in ''|*[!0-9]*) w="$(tput cols 2>/dev/null || true)";; esac
  case "$w" in ''|*[!0-9]*) w=40;; esac
  [ "$w" -gt 44 ] && w=44
  [ "$w" -lt 32 ] && w=32
  TERM_WIDTH="$w"
}
rule(){ printf '%*s\n' "$TERM_WIDTH" '' | tr ' ' '='; }
heading(){ printf '\n'; paint '1;36' "== $1 =="; printf '\n'; }
menu_item(){ printf '  '; paint '1;33' "$(printf '%02d' "$1")"; printf '  %s\n' "$2"; }
menu_stats(){
  local free n=0 ok=0 fail=0 bytes=0 failed=0
  free="$(disk_free_mb)"
  if [ -s "$HISTORY" ]; then
    read -r n ok fail bytes < <(awk -F '\t' '{n++;b+=$5;if($4=="ok")o++;else f++}END{printf "%d %d %d %.2f",n+0,o+0,f+0,b/1073741824}' "$HISTORY")
  fi
  [ -f "$FAILED_Q" ] && failed="$(wc -l < "$FAILED_Q" | tr -d ' ')"
  printf '  '; paint '36' '[*]'; printf '  '; paint '1' 'SYSTEM STATUS'; printf '\n'
  printf '  Storage: %s MB free\n' "$free"
  printf '  Downloads: %s  OK:%s  ERR:%s\n' "$n" "$ok" "$fail"
  printf '  Failed queue: %s  HLS fragments: %s\n' "$failed" "$CONCURRENT_FRAGS"
  printf '  Preset: %s  Audio:%s  Subs:%s  Chapters:%s\n' "$CLI_PRESET" "$CLI_AUDIO" "$CLI_SUBS" "$CLI_CHAPTERS"
  local short_out="$OUT"
  short_out="${short_out/#$HOME/~}"
  [ "${#short_out}" -gt 29 ] && short_out="...${short_out: -26}"
  printf '  Save: %s\n' "$short_out"
  printf '  Adaptive: %s  Resume: %s  Meta: %s\n' "$ADAPTIVE_FRAGS" "$CLI_RESUME" "$CLI_META"
  printf '  Downloaded: %s GB\n' "$bytes"
}
render_menu(){
  term_width
  if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then printf '\033[H\033[2J'; fi
  printf '\n'; rule; printf '\n'
  paint '1;36' '       D O W V I D E O'; printf '\n'
  paint '2;37' '          V16.0.0 / TERMUX'; printf '\n\n'
  menu_stats; rule
  heading '01 PHAN TICH'
  menu_item 1 'X-RAY scan page'; menu_item 2 'Verify media candidate'; menu_item 10 'HTTP diagnostics'; menu_item 18 'URL type detector'; menu_item 26 'Redirect chain'
  heading '02 DOWNLOAD'
  menu_item 3 'AUTO analyze + download'; menu_item 4 'Verified HLS / DASH'; menu_item 5 'yt-dlp formats'; menu_item 11 'Batch queue (resume)'
  menu_item 27 'Plan only'; menu_item 28 'Resume queue status'; menu_item 29 'Watch URL'
  heading '03 LIBRARY & MAINTENANCE'
  menu_item 8 'URL candidate report'; menu_item 12 'Download history'; menu_item 13 'Statistics'; menu_item 14 'Clean old cache'; menu_item 16 'Validate files'; menu_item 17 'Retry failed URLs'
  heading '04 TOOLS & DIAGNOSTICS'
  menu_item 6 'Check required tools'; menu_item 7 'Update Termux tools'; menu_item 9 'Optional tools'; menu_item 15 'System doctor'; menu_item 24 'Self-test'
  heading '05 PREFERENCES'
  menu_item 19 'Quality preset'; menu_item 20 'Audio-only toggle'; menu_item 21 'Metadata toggle'; menu_item 22 'Android notification'; menu_item 23 'Setup wizard'; menu_item 25 'View configuration'
  menu_item 30 'Subtitles toggle'; menu_item 31 'Chapters toggle'; menu_item 32 'Resume toggle'; menu_item 33 'Adaptive fragments toggle'; menu_item 34 'Install missing optional tools'
  rule; printf '  '; paint '1;32' '00'; printf '  Exit\n'; rule
  printf '\n  '; paint '1;36' 'SELECT'; printf '  [00-34] > '
}

analyze_page(){ need_tools || return; ask_url && analyze_url "$INPUT_URL"; }
show_menu(){
  local choice
  while true; do
    render_menu
    IFS= read -r choice || exit 0
    case "$choice" in
      1) analyze_page; pause;; 2) verify_candidate; pause;; 3) download_direct; pause;;
      4) hls_download; pause;; 5) show_formats; pause;; 6) check_tools; pause;;
      7) update_tools; pause;; 8) show_report; pause;; 9) check_optional_tools; pause;; 10) http_diag; pause;;
      11) printf 'Queue file: '; IFS= read -r q; queue_run "$q"; pause;;
      12) show_history; pause;; 13) show_stats; pause;; 14) cleanup_cache; pause;;
      15) doctor; pause;; 16) validate_all; pause;; 17) retry_failed; pause;;
      18) printf 'URL: '; IFS= read -r u; url_type "$u"; pause;;
      19) printf 'Preset [best/1080p/720p/480p/worst/audio]: '; IFS= read -r p; case "$p" in best|1080p|720p|480p|worst) CLI_PRESET="$p"; CLI_AUDIO=0;; audio) CLI_PRESET=audio; CLI_AUDIO=1;; *) red 'Preset không hợp lệ.';; esac; pause;;
      20) if [ "$CLI_AUDIO" = 1 ]; then CLI_AUDIO=0; [ "$CLI_PRESET" = audio ] && CLI_PRESET=best; else CLI_AUDIO=1; fi; echo "Audio-only=$CLI_AUDIO"; pause;;
      21) [ "$CLI_META" = 1 ] && CLI_META=0 || CLI_META=1; echo "Metadata=$CLI_META"; pause;;
      22) [ "$CLI_NOTIFY" = 1 ] && CLI_NOTIFY=0 || CLI_NOTIFY=1; echo "Notify=$CLI_NOTIFY"; pause;;
      23) run_wizard; pause;; 24) self_test; pause;; 25) show_current_settings; pause;;
      26) printf 'URL: '; IFS= read -r u; trace_redirects "$u"; pause;;
      27) printf 'URL: '; IFS= read -r u; print_plan "$u"; pause;;
      28) resume_queue; pause;;
      29) printf 'URL: '; IFS= read -r u; printf 'Interval seconds [%s]: ' "$WATCH_INTERVAL"; IFS= read -r iv; case "$iv" in ''|*[!0-9]*) iv="$WATCH_INTERVAL";; esac; [ "$iv" -lt 30 ] && iv=30; printf 'Attempts (0=infinite): '; IFS= read -r cnt; case "$cnt" in ''|*[!0-9]*) cnt=0;; esac; WATCH_INTERVAL="$iv"; WATCH_COUNT="$cnt"; watch_url "$u"; pause;;
      30) [ "$CLI_SUBS" = 1 ] && CLI_SUBS=0 || CLI_SUBS=1; echo "Subs=$CLI_SUBS"; pause;;
      31) [ "$CLI_CHAPTERS" = 1 ] && CLI_CHAPTERS=0 || CLI_CHAPTERS=1; echo "Chapters=$CLI_CHAPTERS"; pause;;
      32) [ "$CLI_RESUME" = 1 ] && CLI_RESUME=0 || CLI_RESUME=1; echo "Resume=$CLI_RESUME"; pause;;
      33) [ "$ADAPTIVE_FRAGS" = 1 ] && ADAPTIVE_FRAGS=0 || ADAPTIVE_FRAGS=1; echo "Adaptive=$ADAPTIVE_FRAGS"; pause;;
      34) install_optional_tools; pause;;
      00|0) exit 0;; *) red 'Lựa chọn không hợp lệ.'; sleep 1;;
    esac
  done
}
show_menu

