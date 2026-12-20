#!/usr/bin/env bash
set -euo pipefail
echo "[TEST] Bash syntax"
bash -n dowvideo_v11_0.sh
echo "[TEST] CLI version"
[[ "$(bash dowvideo_v11_0.sh --version)" == "dowvideo V12.0.0" ]]
echo "[TEST] URL classifier"
[[ "$(bash dowvideo_v11_0.sh url-type https://cdn.example/video.m3u8)" == HLS ]]
[[ "$(bash dowvideo_v11_0.sh url-type https://cdn.example/video.mpd)" == DASH ]]
echo "[TEST] Help and X-RAY"
bash dowvideo_v11_0.sh --help >/dev/null
python src/dowvideo/xray.py --help >/dev/null
echo "[TEST] V12 self-test"
bash dowvideo_v11_0.sh self-test
echo "[TEST] Menu rendering and safe exit"
menu_output="$(printf "0\n" | HOME="$RUNNER_TEMP/dowvideo-test-home" TERM=xterm bash dowvideo_v11_0.sh 2>&1)"
grep -q "D O W V I D E O" <<< "$menu_output"
grep -q "SYSTEM OVERVIEW" <<< "$menu_output"
grep -q "TOOLS & PREFERENCES" <<< "$menu_output"
if grep -Eq "command not found|No such file or directory" <<< "$menu_output"; then printf "%s\n" "$menu_output"; exit 1; fi
echo "[TEST] No duplicate validate_all function"
[[ "$(grep -c "^validate_all(){" dowvideo_v11_0.sh)" == 1 ]]
echo "[TEST] Helpers for menu actions"
grep -q "^show_history(){" dowvideo_v11_0.sh
grep -q "^show_report(){" dowvideo_v11_0.sh
grep -q "^check_tools(){" dowvideo_v11_0.sh
grep -q "^install_dependencies(){" dowvideo_v11_0.sh
grep -q "^self_update(){" dowvideo_v11_0.sh
echo "ALL V12 CHECKS PASSED"
