#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$SCRIPT_DIR"
export HOME="$RUNNER_TEMP/dowvideo-v12-home"
mkdir -p "$HOME"
echo "[1/8] Syntax"
bash -n dowvideo_v9_1.sh
bash -n dowvideo_v10_1.sh
bash -n dowvideo_v12_0.sh
echo "[2/8] Version"
[[ "$(bash dowvideo_v12_0.sh --version)" == "dowvideo V12.0.0" ]]
echo "[3/8] Help"
bash dowvideo_v12_0.sh --help >/dev/null
echo "[4/8] URL classification"
[[ "$(bash dowvideo_v12_0.sh url-type https://cdn.example/video.m3u8)" == "HLS" ]]
[[ "$(bash dowvideo_v12_0.sh url-type https://cdn.example/video.mpd)" == "DASH" ]]
[[ "$(bash dowvideo_v12_0.sh url-type https://cdn.example/video.mp4)" == "VIDEO_FILE" ]]
[[ "$(bash dowvideo_v12_0.sh url-type https://cdn.example/audio.m4a)" == "AUDIO_FILE" ]]
echo "[5/8] X-RAY CLI"
python src/dowvideo/xray.py --help >/dev/null
echo "[6/8] Built-in self test"
bash dowvideo_v12_0.sh self-test
echo "[7/8] Menu launch and exit"
menu="$(printf '0\n' | TERM=xterm bash dowvideo_v12_0.sh 2>&1)"
grep -q "D O W V I D E O" <<< "$menu"
grep -q "SYSTEM STATUS" <<< "$menu"
grep -q "LIBRARY & MAINTENANCE" <<< "$menu"
if grep -Eq "─|◆|·|›" <<< "$menu"; then echo "Unsupported terminal glyph found"; exit 1; fi
if grep -Eq "command not found|No such file or directory" <<< "$menu"; then
  printf '%s\n' "$menu"
  exit 1
fi
echo "[8/9] Setup wizard writes a valid config"
printf "\\n\\n\\n\\n" | bash dowvideo_v12_0.sh wizard >/dev/null
test -s "$HOME/.config/dowvideo/config"
grep -q "^DOWVIDEO_OUT=" "$HOME/.config/dowvideo/config"
grep -q "^DOWVIDEO_CONCURRENT_FRAGMENTS=" "$HOME/.config/dowvideo/config"
echo "[9/9] Menu handler completeness"
for fn in analyze_page verify_candidate download_direct hls_download show_formats check_tools update_tools show_report http_diag queue_run show_history show_stats cleanup_cache doctor validate_all retry_failed url_type run_wizard self_test show_current_settings; do
  grep -q "^$fn(){" dowvideo_v12_0.sh
done
echo "V12.0.0 CI TESTS PASSED"
