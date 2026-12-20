# Repository architecture

The project remains a Termux-first command-line downloader.

- `dowvideo_v9_1.sh`: interactive menu, CLI arguments, download orchestration.
- `src/dowvideo/xray.py`: standard-library HTML candidate extraction, URL normalization, placeholder classification.
- `tests/test_xray.py`: unit tests for URL resolution, placeholder handling, deduplication, and unsafe URL schemes.
- `.github/workflows/ci.yml`: Bash syntax and Python unit-test checks.
- `README.md`: Vietnamese installation, update, and usage guide.

## Why Bash + Python?

Bash is the application entry point and coordinates Termux tools. Python handles structured HTML parsing and testable extraction logic. This keeps dependencies small and makes the analyzer reusable.

Java, JavaScript, CSS, and C++ are not included as decorative or empty files. They become appropriate if the project gains a real Android Java/Kotlin app, browser-side JavaScript, a CSS web interface, or a native C++ component.
