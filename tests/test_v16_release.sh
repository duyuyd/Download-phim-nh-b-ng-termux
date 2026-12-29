#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
mkdir -p "$HOME"

echo "[1/10] Bash syntax"
bash -n dowvideo_v9_1.sh
bash -n dowvideo_v10_1.sh
bash -n dowvideo_v12_0.sh
bash -n dowvideo_v16_0.sh

echo "[2/10] Version and help"
[[ "$(bash dowvideo_v16_0.sh --version)" == "dowvideo V16.0.2" ]]
bash dowvideo_v16_0.sh --help | grep -q "queue-check"
bash dowvideo_v16_0.sh --help | grep -q "install-optional"
bash dowvideo_v16_0.sh --help | grep -q -- "--nm3u8dl"
bash dowvideo_v16_0.sh --help | grep -q -- "--aria2"
bash dowvideo_v16_0.sh --help | grep -q -- "--adaptive-probe"
engine_flags="$(bash dowvideo_v16_0.sh --nm3u8dl --aria2 --embed-metadata --flock --adaptive-probe --version)"
[[ "$engine_flags" == "dowvideo V16.0.2" ]]

echo "[3/10] URL classifier"
[[ "$(bash dowvideo_v16_0.sh url-type https://cdn.example/video.m3u8)" == "HLS" ]]
[[ "$(bash dowvideo_v16_0.sh url-type https://cdn.example/video.mpd)" == "DASH" ]]
[[ "$(bash dowvideo_v16_0.sh url-type https://cdn.example/video.mp4)" == "VIDEO_FILE" ]]
[[ "$(bash dowvideo_v16_0.sh url-type https://cdn.example/audio.m4a)" == "AUDIO_FILE" ]]

echo "[4/10] Plan command performs no download"
plan="$(bash dowvideo_v16_0.sh plan https://example.test/movie)"
grep -q "DOWVIDEO V16.0.2 PLAN" <<< "$plan"
grep -q "Plan only: no page request" <<< "$plan"
plan_flag="$(bash dowvideo_v16_0.sh --plan --url https://example.test/movie)"
grep -q "Plan only: no page request" <<< "$plan_flag"

echo "[5/10] Watch interval validation"
if bash dowvideo_v16_0.sh watch https://example.test/movie 10 2 >"$TMP/watch-short.log" 2>&1; then
  echo "watch accepted an interval below 30s" >&2; exit 1
fi
grep -q "tối thiểu 30 giây" "$TMP/watch-short.log"
if bash dowvideo_v16_0.sh watch https://example.test/movie 30 nope >"$TMP/watch-count.log" 2>&1; then
  echo "watch accepted a non-numeric attempt count" >&2; exit 1
fi
grep -q "Watch count phải là số nguyên" "$TMP/watch-count.log"

echo "[6/10] TSV queue validation"
printf 'https://example.test/one.mp4\tauto\thttps://example.test\n# comment\nnot-a-url\n' > "$TMP/list.tsv"
tsv_result="$(bash dowvideo_v16_0.sh queue-check "$TMP/list.tsv")"
grep -q "Queue hợp lệ: 1 mục" <<< "$tsv_result"

echo "[7/10] JSON queue validation and injection rejection"
python - "$TMP/list.json" <<'PY'
import json,sys
json.dump({"items":[
  {"url":"https://example.test/a.mp4","mode":"auto"},
  {"url":"javascript:alert(1)","mode":"auto"},
  {"url":"https://example.test/b.mp4\ninjected","mode":"auto"}
]},open(sys.argv[1],"w"))
PY
json_result="$(bash dowvideo_v16_0.sh queue-check "$TMP/list.json")"
grep -q "Queue hợp lệ: 1 mục" <<< "$json_result"

echo "[8/10] Setup wizard writes config"
printf '\n\n\n\n\n\n\n\n\n\n\n\n' | bash dowvideo_v16_0.sh wizard >"$TMP/wizard.log"
test -s "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_ADAPTIVE_FRAGS=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_SUBS=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_CHAPTERS=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_RESUME=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_USE_NM3U8=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_USE_ARIA2=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_EMBED_META=' "$HOME/.config/dowvideo/config"
grep -q '^DOWVIDEO_USE_FLOCK=' "$HOME/.config/dowvideo/config"

echo "[9/10] Self-test and safe access-block classifier"
selftest_log="$(bash dowvideo_v16_0.sh self-test 2>&1)"
printf '%s\n' "$selftest_log"
grep -q "access guard detects CAPTCHA" <<< "$selftest_log"
grep -q "access guard detects DRM" <<< "$selftest_log"
grep -q "access guard detects login wall" <<< "$selftest_log"
grep -q "access guard detects HTTP 403" <<< "$selftest_log"
grep -q "timestamp helper" <<< "$selftest_log"
grep -q "Android flock ENOSYS fallback" <<< "$selftest_log"
! grep -q "now_iso: command not found" <<< "$selftest_log"
! grep -q "flock: Function not implemented" <<< "$selftest_log"
grep -q "invalid media preserved in rejected/" <<< "$selftest_log"
grep -q "rejection reason recorded" <<< "$selftest_log"
grep -q "invalid_media_preserved" dowvideo_v16_0.sh
grep -q "Dừng AUTO, không quét lại trang" dowvideo_v16_0.sh
! grep -q 'rm -f "$f"' dowvideo_v16_0.sh


echo "[10/10] Dashboard renders and exits"
menu="$(printf '0\n' | TERM=xterm bash dowvideo_v16_0.sh 2>&1)"
grep -q "D O W V I D E O" <<< "$menu"
grep -q "SYSTEM STATUS" <<< "$menu"
grep -q "Watch URL" <<< "$menu"
grep -q "Adaptive fragments toggle" <<< "$menu"
grep -q "Install missing optional tools" <<< "$menu"
grep -q "N_m3u8DL-RE HLS/DASH engine" <<< "$menu"
grep -q "aria2 direct-file engine" <<< "$menu"
grep -q "Embed metadata" <<< "$menu"
grep -q "Lock output writes" <<< "$menu"
grep -q "Adaptive probe mode" <<< "$menu"
grep -q "\\[00-39\\]" <<< "$menu"
if grep -Eq "render_menu: command not found|watch_url: command not found|print_plan: command not found|No such file or directory" <<< "$menu"; then
  printf '%s\n' "$menu"; exit 1
fi
if grep -q $'\033\[' <<< "$menu"; then
  echo "unexpected ANSI escape in non-TTY smoke test" >&2; exit 1
fi

echo "[11/11] Optional tools menu item 09"
required_menu="$(printf '6\n\n0\n' | TERM=xterm bash dowvideo_v16_0.sh 2>&1)"
optional_menu="$(printf '9\n\n0\n' | TERM=xterm bash dowvideo_v16_0.sh 2>&1)"
grep -q "Công cụ BẮT BUỘC" <<< "$required_menu"
if grep -q "aria2c:" <<< "$required_menu"; then
  echo "menu item 06 incorrectly includes optional tools" >&2; exit 1
fi
grep -q "Công cụ TÙY CHỌN" <<< "$optional_menu"
grep -q "aria2c:" <<< "$optional_menu"
if grep -q "Lựa chọn không hợp lệ" <<< "$optional_menu"; then
  echo "menu item 09 is not wired" >&2; exit 1
fi

echo "[12/12] Optional tool installer and V16 engines are wired"
grep -q '^nm3u8dl_download(){' dowvideo_v16_0.sh
grep -q '^aria2_download(){' dowvideo_v16_0.sh
grep -q '^append_row(){' dowvideo_v16_0.sh
grep -q '^move_valid_unlocked(){' dowvideo_v16_0.sh
grep -q 'install_aria2(){' dowvideo_v16_0.sh
grep -q 'install_flock(){' dowvideo_v16_0.sh
grep -q -- '--embed-metadata' dowvideo_v16_0.sh
grep -q 'classify_access_block' dowvideo_v16_0.sh
grep -q 'visited_iframes.txt' dowvideo_v16_0.sh
[[ "$(grep -c '^watch_url(){' dowvideo_v16_0.sh)" -eq 1 ]]
[[ "$(grep -c '^render_menu(){' dowvideo_v16_0.sh)" -eq 1 ]]
grep -q '^install_optional_tools(){' dowvideo_v16_0.sh
grep -q '^install_nodejs(){' dowvideo_v16_0.sh
grep -q '^install_chromium(){' dowvideo_v16_0.sh
grep -q '^install_nm3u8dlre(){' dowvideo_v16_0.sh
grep -q 'pkg install -y nodejs-lts' dowvideo_v16_0.sh
grep -q 'pkg install -y x11-repo' dowvideo_v16_0.sh
grep -q 'pkg install -y chromium' dowvideo_v16_0.sh
grep -q 'android-bionic-arm64' dowvideo_v16_0.sh
grep -q 'android-bionic-x64' dowvideo_v16_0.sh
grep -q 'LD_LIBRARY_PATH' dowvideo_v16_0.sh
grep -q 'install-optional) install_optional_tools' dowvideo_v16_0.sh
grep -q '34) install_optional_tools; pause' dowvideo_v16_0.sh
grep -q '39) ADAPTIVE_FRAGS' dowvideo_v16_0.sh
grep -q 'pkg install -y aria2' dowvideo_v16_0.sh
grep -q 'pkg install -y util-linux' dowvideo_v16_0.sh

echo "V16 RELEASE CHECKS PASSED"
