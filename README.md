# 🎬 dowvideo V12.0 — Universal Video Downloader for Termux

<p align="center">
  <b>Tự động phân tích URL · X-RAY · HLS/DASH · yt-dlp · FFmpeg</b><br>
  Dành cho Android + Termux
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android%20%7C%20Termux-green">
  <img alt="Shell" src="https://img.shields.io/badge/shell-Bash-121011?logo=gnubash">
  <img alt="Analyzer" src="https://img.shields.io/badge/analyzer-Python-3776AB?logo=python&logoColor=white">
  <img alt="CI" src="https://github.com/duyuyd/Download-phim-nh-b-ng-termux/actions/workflows/ci.yml/badge.svg">
  <img alt="Version" src="https://img.shields.io/badge/version-10.1-blue">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-informational">
</p>

> **Phạm vi sử dụng:** Chỉ tải video/media công khai hoặc nội dung bạn có quyền truy cập. Công cụ không vượt CAPTCHA, DRM, đăng nhập hoặc cơ chế kiểm soát truy cập. Không có trình tải nào bảo đảm hoạt động với mọi website.

## DowVideo V16 MAX

**Current V16 line:** dowvideo_v16_0.sh · **Version:** 16.0.2

V16 is built on the V14 stable core and keeps the existing data locations: ~/.cache/dowvideo, ~/.config/dowvideo, and ~/storage/downloads. It adds selectable HLS/DASH and direct-file engines, bounded adaptive probing, output write locking, embedded metadata, and a protected-source guard. N_m3u8DL-RE and aria2 are optional and disabled by default; no CAPTCHA, DRM, login, or access-control bypass is provided.

### Install on Termux

Open Termux and run:

```bash
pkg update -y
pkg install -y git bash curl python ffmpeg yt-dlp coreutils

termux-setup-storage

cd "$HOME"
git clone --depth 1 https://github.com/duyuyd/Download-phim-nh-b-ng-termux.git dowvideo-v16
cd "$HOME/dowvideo-v16"

bash dowvideo_v16_0.sh --version
bash dowvideo_v16_0.sh self-test
bash dowvideo_v16_0.sh
```

Choose **34 — Install missing optional tools** to install/check Node.js LTS, Chromium, N_m3u8DL-RE, aria2 and util-linux/flock. This requires additional storage and the Termux X11 package repository for Chromium.

### V16 engine controls

| Menu | Setting | Purpose |
|---:|---|---|
| 35 | N_m3u8DL-RE | Prefer the installed engine for probed HLS/DASH |
| 36 | aria2 | Use aria2 for verified direct media files |
| 37 | Embed metadata | Ask yt-dlp to embed metadata |
| 38 | flock | Lock output moves and append-only records |
| 39 | Adaptive probe mode | 0 off, 1 source TTFB, 2 source throughput |

The same features can be selected with --nm3u8dl --aria2 --embed-metadata --flock --adaptive-probe. A V16.0.2 hotfix also restores ISO timestamps and adds an atomic directory-lock fallback for Android filesystems where `flock` returns `Function not implemented`. The V16.0.2 hotfix also preserves invalid or incomplete yt-dlp outputs under `~/.cache/dowvideo/rejected/`, writes a rejection reason to `rejected.tsv`, and stops AUTO instead of deleting the file or repeating X-RAY. The normal AUTO path now treats a validated yt-dlp result as complete instead of proceeding to X-RAY. Queue processing remains sequential on Android. All output is FFprobe-validated before being moved into the download folder.

## ✨ Tính năng

- **AUTO URL:** Dán URL trang hoặc URL media; thử yt-dlp trước, sau đó phân tích nguồn công khai.
- **X-RAY:** Module Python riêng tại `src/dowvideo/xray.py` phân tích HTML, thẻ video/source, iframe, script và URL media được nhúng tĩnh. Bash gọi module này từ repository.
- **HLS/DASH:** Nhận diện playlist HLS (`.m3u8`) và manifest DASH (`.mpd`), kiểm tra nội dung trước khi tải.
- **Kiểm định đầu ra:** Dùng FFprobe kiểm tra video stream, dung lượng và thời lượng để loại tệp rỗng/placeholder.
- **Tiếp tục và thử lại:** yt-dlp hỗ trợ resume, fragment retry và tải nhiều phân đoạn.
- **Proxy / cookies / rate limit:** Có thể truyền tùy chọn từ dòng lệnh khi bạn có quyền sử dụng.
- **Preset chất lượng:** best, 1080p, 720p, 480p, worst; có chế độ chỉ tách audio sang M4A.
- **Metadata:** Có thể lưu sidecar `.info.json` cùng video.
- **CLI V10.1:** inspect, fetch, batch, doctor, validate-all, retry-failed và url-type.
- **Log / thông báo:** Hỗ trợ JSON log, JSON event và thông báo Android khi hoàn tất.
- **Queue:** Hỗ trợ danh sách TSV hoặc JSON; xử lý tuần tự để giảm xung đột trên Android.
- **Lịch sử và báo cáo:** Lưu kết quả trong cache riêng của Termux.

## DowVideo V14.0.3 — Termux media manager

V14.0.3 is built on the V12 downloader core and incorporates the safe parts of the V13 proposal. The V13 snippet was not copied as-is: its positional watch parser, resume cursor, unbounded adaptive probe, and missing command wiring were corrected in V14.

### What is new in V14

- Reorganized mobile dashboard with numbered groups and ASCII-only borders for Termux compatibility.
- Fixed menu option 09: required tools (06) and optional tools (09) now have separate checks and handlers.
- Watch mode with a minimum 30-second interval and optional attempt count.
- Plan mode that prints the selected download path without requesting the page or media.
- Queue validation for TSV and JSON using `queue-check FILE`; invalid URLs and tab/newline injection are rejected.
- Queue resume is bound to the queue file's content hash. The cursor advances only across consecutive successful entries; a failed item is retried on the next batch run.
- yt-dlp subtitle and chapter options, true `--no-resume` behavior, and adaptive fragment count based on a small ranged response to the actual source URL.
- Optional Content-Type verification, redirect tracing, configuration wizard and self-test.
- V9.1, V10.1 and V12 files remain available and are not renamed or overwritten.

Adaptive fragment selection is a heuristic based on time-to-first-byte, not a guarantee of higher throughput. Queue execution remains sequential on Android; `--jobs` does not enable parallel downloads.

### Install on Android / Termux

Run the commands in Termux:

```bash
termux-setup-storage
pkg update -y && pkg upgrade -y
pkg install -y git bash curl python ffmpeg yt-dlp coreutils
cd "$HOME"
git clone --depth 1 https://github.com/duyuyd/Download-phim-nh-b-ng-termux.git dowvideo-v14
cd "$HOME/dowvideo-v14"
bash dowvideo_v14_0.sh --version
bash dowvideo_v14_0.sh self-test
bash dowvideo_v14_0.sh
```

Downloads go to `~/storage/downloads` after storage permission is granted. Without that folder, the script falls back to `~/downloads`.

### Protected-source handling (V14.0.3)

V14.0.3 adds an access guard that identifies common CAPTCHA, DRM, login-wall and HTTP 403/401 responses. When detected, the downloader reports the category and stops automatic retries/fallbacks instead of repeatedly requesting a protected endpoint.

- CAPTCHA: complete verification yourself on the official site; DowVideo does not solve or bypass it.
- DRM: use the service's official authorized player/app; DowVideo does not remove or decrypt DRM.
- Login: sign in directly with the provider. A user-supplied cookie file is supported only for content the account is entitled to access and only where the provider permits downloading. Never share cookie files; they contain session credentials.
- Access denied: check your entitlement or contact the content owner. Do not use proxy rotation or session spoofing to evade restrictions.

### Install all missing optional tools

The menu includes **34 — Install missing optional tools**. It skips tools already detected and installs the missing items:

- Node.js LTS from the Termux package repository.
- Chromium from the Termux X11 repository. This package is large and adds the X11 repository; it is not the same as installing a second `chromium-browser` application. That command is an alias/wrapper for Chromium.
- The latest N_m3u8DL-RE Android Bionic build matching `aarch64` or `x86_64`, plus OpenSSL library-path setup.

Run it from the app menu (choose 34), or use:

```bash
bash dowvideo_v14_0.sh install-optional
```

The installer reports each component separately and runs N_m3u8DL-RE `--help` as a startup check. If a package is unavailable for the installed Termux repository or device architecture, that component is reported instead of silently marked as installed. Chromium may use several hundred MB after installation; make sure the device has sufficient free storage.

### Updating V14

```bash
git -C "$HOME/dowvideo-v14" pull --ff-only
bash "$HOME/dowvideo-v14/dowvideo_v14_0.sh" --version
bash "$HOME/dowvideo-v14/dowvideo_v14_0.sh" self-test
```

### Main menu guide

| Number | Function | What it does |
|---:|---|---|
| 01 | X-RAY scan page | Extracts media candidates from public HTML |
| 02 | Verify media candidate | Checks a selected URL before download |
| 03 | AUTO analyze + download | Tries yt-dlp, then X-RAY and verified fallbacks |
| 04 | Verified HLS / DASH | Downloads a verified manifest using FFmpeg |
| 05 | yt-dlp formats | Lists available formats |
| 06–09 | Tools | Required tools, Termux update, optional tools |
| 10 | HTTP diagnostics | Shows response headers |
| 11 | Batch queue | Runs a TSV/JSON queue sequentially with resume |
| 12–14 | Library | History, statistics and old cache cleanup |
| 15–17 | Maintenance | Doctor, file validation and failed URL retry |
| 18 | URL type | Identifies HLS, DASH, video or audio URLs |
| 19–25 | Preferences | Preset, audio, metadata, notifications, wizard, self-test and settings |
| 26 | Redirect chain | Displays up to eight HTTP redirects |
| 27 | Plan only | Prints the planned engines/options; does not download |
| 28 | Resume queue | Lists queue state files that can be resumed |
| 29 | Watch URL | Rechecks a URL every 30 seconds or more |
| 30–33 | Advanced options | Subtitles, chapter splitting, resume and adaptive fragments |
| 34 | Install missing optional tools | Installs Node.js LTS, Chromium and the matching Android Bionic N_m3u8DL-RE build when missing |
| 00 | Exit | Closes the menu |

### Common commands

```bash
# Analyze and download a page
bash dowvideo_v14_0.sh fetch "https://example.com/video-page"

# Preview a plan without downloading
bash dowvideo_v14_0.sh plan "https://example.com/video-page"

# Watch a public source every five minutes, up to ten attempts
bash dowvideo_v14_0.sh watch "https://example.com/video-page" 300 10

# Validate a queue before starting it
bash dowvideo_v14_0.sh queue-check "$HOME/queue.tsv"

# Download a queue; re-run the same command to resume
bash dowvideo_v14_0.sh batch "$HOME/queue.tsv"

# Enable subtitles and split chapters for a single download
bash dowvideo_v14_0.sh fetch "https://example.com/video-page" --subs --chapters
```

### Queue file examples

TSV format (one URL per row; optional mode and referer):

```text
https://example.com/a.mp4    auto    https://example.com/
https://example.com/page-b   xray   https://example.com/
```

JSON format:

```json
{
  "items": [
    {"url": "https://example.com/a.mp4", "mode": "auto"},
    {"url": "https://example.com/page-b", "mode": "xray"}
  ]
}
```

Run `queue-check FILE` before `batch FILE` to count accepted entries without contacting media servers.

Only download public or authorized media. V14 does not bypass CAPTCHA, DRM, login requirements or access controls.

## DowVideo V12.0.0 — Mobile dashboard release

V12.0.0 is the current release candidate built from the stable V10.1 downloader core. It adds a redesigned Termux dashboard, live storage/download status, grouped actions, a setup wizard, configuration viewer, self-test, and audio/video validation. The V10.1 script remains available and unchanged.

### Install on Android / Termux

Open Termux and run these commands:

```bash
termux-setup-storage
pkg update -y && pkg upgrade -y
pkg install -y git bash curl python ffmpeg yt-dlp coreutils
cd "$HOME"
git clone --depth 1 https://github.com/duyuyd/Download-phim-nh-b-ng-termux.git dowvideo-v12
cd "$HOME/dowvideo-v12"
bash -n dowvideo_v12_0.sh
bash dowvideo_v12_0.sh self-test
bash dowvideo_v12_0.sh
```

Downloaded files are saved to `~/storage/downloads` after Termux storage permission is granted. If that location is not available, the program falls back to `~/downloads`.

### Update V12

Back up any local repository edits first. Then run:

```bash
git -C "$HOME/dowvideo-v12" pull --ff-only
bash "$HOME/dowvideo-v12/dowvideo_v12_0.sh" --version
bash "$HOME/dowvideo-v12/dowvideo_v12_0.sh" self-test
```

### Main menu

- **Analyze:** X-RAY, candidate verification, HTTP diagnostics, URL type.
- **Download:** AUTO, verified HLS/DASH, yt-dlp format browser, sequential queue.
- **Library:** candidate report, download history, statistics, cache cleanup, file validation, retry failures.
- **System:** dependency check, Termux package update, doctor, quality preset, audio-only, metadata, Android notification, setup wizard, self-test, configuration viewer.

Queue processing remains sequential to avoid cache and output-name collisions on Android. Download performance depends on the source host, network, storage, and device. The program only handles public or authorized media and does not bypass CAPTCHA, DRM, login, or access controls.

## 📱 Cài đặt trên Android / Termux

### 1. Chuẩn bị Termux

Cài Termux từ nguồn đáng tin cậy. Mở Termux và chạy:

```bash
termux-setup-storage
pkg update -y && pkg upgrade -y
pkg install -y bash curl python ffmpeg yt-dlp coreutils
```

Kiểm tra các công cụ:

```bash
bash --version
curl --version
yt-dlp --version
ffmpeg -version
ffprobe -version
```

### 2. Tải đầy đủ repository từ GitHub

V10.1 cần cả file Bash và module Python X-RAY. Vì vậy phải clone toàn bộ repository, không tải riêng file Bash.

```bash
pkg install -y git
cd "$HOME"
git clone https://github.com/duyuyd/Download-phim-nh-b-ng-termux.git dowvideo
cd "$HOME/dowvideo"
chmod +x dowvideo_v10_1.sh
bash -n dowvideo_v10_1.sh
python src/dowvideo/xray.py --help
```

### 3. Chạy chương trình

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh"
```

Lần đầu, thư mục lưu mặc định là:

```text
~/storage/downloads
```

Nếu chưa cấp quyền bộ nhớ hoặc thư mục chưa khả dụng, script dùng:

```text
~/downloads
```

## ⚡ Tối ưu tốc độ V10.1

V10.1 đặt mặc định 12 phân đoạn tải đồng thời cho nguồn HLS/DASH được yt-dlp hỗ trợ. Máy yếu hoặc mạng không ổn định có thể giảm xuống 4–8; máy và nguồn ổn định có thể thử 12–16:

```bash
DOWVIDEO_CONCURRENT_FRAGMENTS=8 bash "$HOME/dowvideo/dowvideo_v10_1.sh"
```

Tốc độ còn phụ thuộc máy chủ nguồn, mạng, CPU và dung lượng trống. Tăng số phân đoạn không bảo đảm nhanh hơn với mọi website. Queue hiện vẫn chạy tuần tự; `--jobs` chưa được bật.

## 🚀 Cách tải video

1. Mở dowvideo V10.1.
2. Chọn **3 — AUTO**.
3. Dán URL trang video hoặc URL media.
4. Chờ công cụ phân tích và thử tải.
5. Kiểm tra file trong thư mục Downloads.

Nếu AUTO không tìm thấy nguồn hợp lệ, chọn **1 — X-RAY** để xem báo cáo ứng viên. Chọn **2 — Xác minh URL** và nhập số thứ tự của ứng viên HLS/DASH cần kiểm tra. Chỉ dùng mục **4 — Tải HLS/DASH đã xác minh** sau khi URL được xác minh.

## 🔄 Cập nhật lên phiên bản mới

Sao lưu thư mục dự án trước, sau đó kéo toàn bộ thay đổi mới:

```bash
cp -r "$HOME/dowvideo" "$HOME/dowvideo-backup-$(date +%Y%m%d)"
git -C "$HOME/dowvideo" pull --ff-only
bash -n "$HOME/dowvideo/dowvideo_v10_1.sh"
python "$HOME/dowvideo/src/dowvideo/xray.py" --help
```

Nếu Git báo có thay đổi cục bộ, đừng dùng `git reset --hard`. Hãy sao lưu thay đổi trước rồi mới đồng bộ.

## ⌨️ Chạy bằng dòng lệnh (CLI)

Các lệnh mới:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" inspect "https://example.com/video"
bash "$HOME/dowvideo/dowvideo_v10_1.sh" fetch "https://example.com/video"
bash "$HOME/dowvideo/dowvideo_v10_1.sh" doctor
bash "$HOME/dowvideo/dowvideo_v10_1.sh" validate-all
bash "$HOME/dowvideo/dowvideo_v10_1.sh" retry-failed
bash "$HOME/dowvideo/dowvideo_v10_1.sh" url-type "https://cdn.example/video.m3u8"
bash "$HOME/dowvideo/dowvideo_v10_1.sh" stats
bash "$HOME/dowvideo/dowvideo_v10_1.sh" cleanup
```

Preset và metadata:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" --url "https://example.com/video" --auto --preset 720p
bash "$HOME/dowvideo/dowvideo_v10_1.sh" --url "https://example.com/video" --auto --audio-only
bash "$HOME/dowvideo/dowvideo_v10_1.sh" --url "https://example.com/video" --auto --meta
```


Phân tích URL:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" --url "https://example.com/video"
```

Tự động phân tích và tải:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --url "https://example.com/video" --auto
```

Chỉ chạy mô phỏng, không tải:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --url "https://example.com/video" --auto --dry-run
```

Giới hạn tốc độ và số lần thử lại:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --url "https://example.com/video" --auto \
  --rate 2M --retries 8
```

Dùng proxy hoặc file cookies hợp lệ do chính bạn cung cấp:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --url "https://example.com/video" --auto \
  --proxy "http://127.0.0.1:8080" \
  --cookies "$HOME/cookies.txt"
```

Chỉ dùng cookies của tài khoản bạn có quyền sử dụng. Không gửi file cookies cho người khác.

## 📚 Tải hàng loạt bằng Queue

### TSV

Tạo file:

```bash
cat > "$HOME/downloads/queue.tsv" <<'EOF'
# URL<TAB>mode<TAB>referer
https://example.com/video-1	auto	https://example.com/video-1
https://example.com/video-2	xray	https://example.com
EOF
```

Chạy queue:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --queue "$HOME/downloads/queue.tsv"
```

### JSON

```bash
cat > "$HOME/downloads/queue.json" <<'EOF'
{
  "items": [
    {
      "url": "https://example.com/video-1",
      "mode": "auto",
      "referer": "https://example.com"
    },
    {
      "url": "https://example.com/video-2",
      "mode": "xray"
    }
  ]
}
EOF
```

Chạy:

```bash
bash "$HOME/dowvideo/dowvideo_v10_1.sh" \
  --queue "$HOME/downloads/queue.json"
```

**Lưu ý:** Bản V10.1 hiện xử lý queue tuần tự để bảo toàn cache trên Android. Không dùng tùy chọn `--jobs` trong bản này.

## 🧰 Menu chức năng

| Mục | Chức năng |
|---:|---|
| 1 | X-RAY: phân tích HTML / iframe / media |
| 2 | Xác minh URL ứng viên |
| 3 | AUTO: dán URL để tự tải |
| 4 | Tải HLS/DASH đã xác minh bằng FFmpeg |
| 5 | Xem định dạng yt-dlp |
| 6 | Kiểm tra công cụ |
| 7 | Cập nhật Termux và yt-dlp |
| 8 | Xem báo cáo URL |
| 9 | Kiểm tra công cụ nâng cao |
| 10 | Chẩn đoán HTTP |
| 11 | Queue TSV/JSON |
| 12 | Xem lịch sử |
| 13 | Thống kê |
| 14 | Dọn cache |
| 15 | Doctor |
| 16 | Validate-all |
| 17 | Retry-failed |
| 18 | Nhận dạng URL type |
| 19–22 | Preset, audio-only, metadata, thông báo Android |

## 🧱 Cấu trúc repository

```text
.
├── dowvideo_v9_1.sh           # Bản cũ để tương thích
├── dowvideo_v10_1.sh          # Bản ổn định V10.1
├── dowvideo_v12_0.sh          # Dashboard V12.0.0
├── src/dowvideo/xray.py      # Python X-RAY analyzer
├── tests/test_xray.py        # Unit tests
├── docs/ARCHITECTURE.md      # Kiến trúc dự án
├── .github/workflows/ci.yml  # Kiểm tra tự động
├── .gitignore
├── README.md
└── LICENSE
```

Bash đảm nhiệm menu và điều phối công cụ Termux; Python đảm nhiệm phân tích HTML có kiểm thử. Java, JavaScript, CSS và C++ chưa được thêm vì hiện chưa có ứng dụng Android, giao diện web hoặc thành phần native tương ứng. Không thêm file giả chỉ để thay đổi thống kê ngôn ngữ GitHub.

## 📂 Vị trí dữ liệu

| Dữ liệu | Đường dẫn mặc định |
|---|---|
| Repository | `~/dowvideo/` |
| Script | `~/dowvideo-v12/dowvideo_v12_0.sh` (V12) / `~/dowvideo/dowvideo_v10_1.sh` (V10.1) |
| X-RAY Python | `~/dowvideo/src/dowvideo/xray.py` |
| Video | `~/storage/downloads` |
| Cache / báo cáo | `~/.cache/dowvideo` |
| Lịch sử | `~/.cache/dowvideo/history.tsv` |
| Fingerprint | `~/.cache/dowvideo/fingerprints.tsv` |
| Plugin | `~/.config/dowvideo/plugins.d` |
| Config | `~/.config/dowvideo/config` |

## 🛠️ Sự cố thường gặp

**Không tìm thấy yt-dlp / FFmpeg**

```bash
pkg update -y
pkg install -y curl python ffmpeg yt-dlp
```

**Không có quyền truy cập Downloads**

```bash
termux-setup-storage
```

**Kiểm tra lỗi cú pháp script**

```bash
bash -n "$HOME/dowvideo/dowvideo_v10_1.sh"
```

**Cập nhật yt-dlp**

```bash
pkg upgrade -y
pkg install -y yt-dlp
```

**Thiếu dung lượng**

Kiểm tra:

```bash
df -h "$HOME"
df -h "$HOME/storage/downloads"
```

## 🔐 An toàn và quyền sử dụng

- Chỉ tải nội dung bạn sở hữu, nội dung được cấp phép tải hoặc nội dung công khai mà điều khoản cho phép.
- Không dùng công cụ để vượt DRM, CAPTCHA, đăng nhập hoặc kiểm soát truy cập.
- Cookies là thông tin xác thực nhạy cảm; giữ file ở chế độ riêng tư, không commit lên GitHub.
- Plugin `.sh` có quyền thực thi lệnh Termux. Chỉ cài plugin từ nguồn bạn tin cậy.
- Kiểm tra URL, dung lượng và giấy phép trước khi tải hoặc phân phối lại nội dung.

## 📄 License

MIT. Xem file [LICENSE](LICENSE) nếu có trong repository.

---

<p align="center">
  <b>dowvideo V10.1</b><br>
  Built for Termux · Android · Bash
</p>
