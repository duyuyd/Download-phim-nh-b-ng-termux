#!/usr/bin/env python3
"""Public-page X-RAY extractor for dowvideo.

Extracts media candidates from HTML already fetched by the Bash frontend.
Uses only Python's standard library; does not execute page JavaScript.
"""
from __future__ import annotations

import argparse
import html
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlparse

PLACEHOLDER_RE = re.compile(
    r"1s[_-]?blank|blank[_-]?video|placeholder|p2p-media-loader.*\.js",
    re.IGNORECASE,
)
MEDIA_SUFFIXES = (".mp4", ".webm", ".m4v", ".mov")


class CandidateParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.rows: list[tuple[str, str, str]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if tag in {"video", "source"}:
            for key in ("src", "data-src", "data-url", "data-video", "data-hls"):
                if values.get(key):
                    self.rows.append(("MEDIA", str(values[key]), tag))
        elif tag == "iframe":
            for key in ("src", "data-src", "data-lazy-src"):
                if values.get(key):
                    self.rows.append(("IFRAME", str(values[key]), tag))
        elif tag == "script" and values.get("src"):
            self.rows.append(("SCRIPT", str(values["src"]), "script-src"))
        elif tag == "meta" and values.get("content"):
            key = (values.get("property") or values.get("name") or "").lower()
            if key in {
                "og:video", "og:video:url", "og:video:secure_url",
                "twitter:player:stream",
            }:
                self.rows.append(("MEDIA", str(values["content"]), key))
        elif tag in {"a", "link"}:
            for key in ("href", "data-href", "data-src"):
                value = values.get(key)
                if value and re.search(
                    r"(?i)(\.m3u8|\.mpd|\.mp4|\.webm|/player/|/embed/)", value
                ):
                    self.rows.append(("LINK", str(value), tag))


def extract_candidates(document: str, base_url: str) -> list[dict[str, str]]:
    """Return unique, classified candidate URLs found in a public HTML document."""
    text = html.unescape(document.replace(r"\/", "/").replace(r"\\/", "/"))
    parser = CandidateParser()
    parser.feed(text)
    rows = list(parser.rows)

    patterns = (
        ("HLS", r"""(?i)(?:https?:)?//[^\s"'<>\\]+?\.m3u8(?:\?[^\s"'<>\\]*)?"""),
        ("DASH", r"""(?i)(?:https?:)?//[^\s"'<>\\]+?\.mpd(?:\?[^\s"'<>\\]*)?"""),
        ("MEDIA", r"""(?i)(?:https?:)?//[^\s"'<>\\]+?\.(?:mp4|webm|m4v|mov)(?:\?[^\s"'<>\\]*)?"""),
        ("PLAYER", r"""(?i)(?:https?:)?//[^\s"'<>\\]+?/(?:player|embed)/[^\s"'<>\\]*"""),
    )
    for kind, pattern in patterns:
        rows.extend((kind, value, "inline-reference") for value in re.findall(pattern, text))

    seen: set[tuple[str, str]] = set()
    candidates: list[dict[str, str]] = []
    for kind, raw, source in rows:
        raw = raw.strip().strip(" \t\r\n'\\";,)]}")
        if not raw or raw.startswith(("javascript:", "data:", "#")):
            continue
        url = urljoin(base_url, raw)
        parsed = urlparse(url)
        if parsed.scheme not in {"http", "https"} or not parsed.netloc:
            continue

        path = parsed.path.lower()
        lowered = url.lower()
        if PLACEHOLDER_RE.search(lowered):
            status = "PLACEHOLDER - LOAI BO"
        elif path.endswith(".m3u8"):
            status, kind = "HLS - CAN XAC MINH", "HLS"
        elif path.endswith(".mpd"):
            status, kind = "DASH - CAN XAC MINH", "DASH"
        elif path.endswith(MEDIA_SUFFIXES):
            status, kind = "MEDIA - CAN XAC MINH", "MEDIA"
        elif "/player/" in path and not parsed.query:
            status = "PLAYER CO THE THIEU THAM SO"
        else:
            status = "CANDIDATE"

        key = (kind, url)
        if key in seen:
            continue
        seen.add(key)
        candidates.append({
            "status": status,
            "kind": kind,
            "source": source,
            "url": url,
        })

    priority = {"HLS": 0, "DASH": 1, "MEDIA": 2, "LINK": 3,
                "IFRAME": 4, "PLAYER": 5, "SCRIPT": 6}
    candidates.sort(key=lambda item: priority.get(item["kind"], 7))
    return candidates


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input_html", type=Path)
    parser.add_argument("base_url")
    parser.add_argument("output_tsv", type=Path)
    args = parser.parse_args()

    try:
        document = args.input_html.read_text(encoding="utf-8", errors="replace")
        candidates = extract_candidates(document, args.base_url)
        args.output_tsv.parent.mkdir(parents=True, exist_ok=True)
        with args.output_tsv.open("w", encoding="utf-8", newline="") as output:
            for item in candidates:
                fields = (item["status"], item["kind"], item["source"], item["url"])
                output.write("\t".join(value.replace("\t", " ").replace("\n", " ")
                                        for value in fields) + "\n")
    except OSError as exc:
        print(f"X-RAY error: {exc}", file=sys.stderr)
        return 2

    print(f"So URL tim thay: {len(candidates)}")
    for index, item in enumerate(candidates, 1):
        print(f'{index:2}. [{item["status"]}] {item["kind"]} ({item["source"]})')
        print(f'    {item["url"]}')
    if not candidates:
        print("Khong tim thay URL media/player trong HTML tinh.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
