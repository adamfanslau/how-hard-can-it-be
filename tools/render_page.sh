#!/usr/bin/env bash
# Renders a local HTML page to a PNG with headless Chrome, at twice the size.
#   tools/render_page.sh <page.html?query> <output.png> [width] [height]
set -euo pipefail
cd "$(dirname "$0")/.."
page="${1:?page, e.g. art/concepts/ui/directions.html?d=a&v=game}"
out="${2:?output file}"
width="${3:-1280}"
height="${4:-720}"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
[ -x "$CHROME" ] || { echo "Chrome not found; set CHROME to a Chrome or Chromium binary" >&2; exit 1; }
mkdir -p "$(dirname "$out")"
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
  --window-size="$width,$height" --virtual-time-budget=6000 \
  --screenshot="$(pwd)/$out" "file://$(pwd)/$page" >/dev/null 2>&1
[ -f "$out" ] || { echo "[page] no image written for $page" >&2; exit 1; }
echo "[page] $page -> $out"
