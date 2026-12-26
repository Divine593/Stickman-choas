#!/usr/bin/env bash
set -euo pipefail

# Retribution by StudioKolomna — Pixabay track page.
# The track is downloaded only for inclusion inside the built game; it is
# deliberately not committed as a standalone MP3 because the Pixabay license
# prohibits redistributing the asset on a standalone basis.
PAGE="https://pixabay.com/music/main-title-retribution-136785/"
OUT="assets/music/retribution.mp3"
mkdir -p "$(dirname "$OUT")"

python3 - "$PAGE" "$OUT" <<'PY'
import html
import re
import sys
import urllib.request
from pathlib import Path

page_url, output = sys.argv[1], Path(sys.argv[2])
request = urllib.request.Request(
    page_url,
    headers={"User-Agent": "Mozilla/5.0 (compatible; StickmanChaosBuild/1.0)"}
)
with urllib.request.urlopen(request, timeout=45) as response:
    page = response.read().decode("utf-8", "replace")

page = html.unescape(page).replace(r"\\/", "/")
patterns = [
    r'https?://cdn\.pixabay\.com/audio/[^"\'<>\\\s]+?\.mp3(?:\?[^"\'<>\\\s]*)?',
    r'//cdn\.pixabay\.com/audio/[^"\'<>\\\s]+?\.mp3(?:\?[^"\'<>\\\s]*)?',
]
candidates = []
for pattern in patterns:
    candidates.extend(re.findall(pattern, page, flags=re.IGNORECASE))
urls = []
for candidate in candidates:
    candidate = candidate.replace(r"\\u0026", "&").replace("&amp;", "&")
    if candidate.startswith("//"):
        candidate = "https:" + candidate
    if candidate not in urls:
        urls.append(candidate)

if not urls:
    # Pixabay sometimes exposes the source as a JSON-escaped audio URL.
    decoded = page.replace(r"\\u002F", "/").replace(r"\\u003A", ":")
    candidates = re.findall(
        r'https?://cdn\.pixabay\.com/audio/[^"\'<>\\\s]+?\.mp3',
        decoded,
        flags=re.IGNORECASE,
    )
    urls = list(dict.fromkeys(candidates))

if not urls:
    raise SystemExit(
        "Could not find the official Pixabay MP3 URL in the track page. "
        "No substitute music was downloaded."
    )

last_error = None
for url in urls:
    try:
        req = urllib.request.Request(
            url,
            headers={"User-Agent": "Mozilla/5.0", "Referer": page_url}
        )
        with urllib.request.urlopen(req, timeout=90) as response:
            data = response.read()
            content_type = response.headers.get("Content-Type", "").lower()
        if len(data) < 20_000 or not (
            data[:3] == b"ID3" or data[:2] == b"\xff\xfb"
            or "audio" in content_type or "octet-stream" in content_type
        ):
            raise RuntimeError(
                f"Unexpected response ({len(data)} bytes, {content_type})"
            )
        output.write_bytes(data)
        print(f"Downloaded Retribution by StudioKolomna: {len(data)} bytes")
        break
    except Exception as exc:
        last_error = exc
else:
    raise SystemExit(f"Pixabay audio download failed: {last_error}")
PY

test -s "$OUT"
echo "Music asset ready for in-game packaging: $OUT"
