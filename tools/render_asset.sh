#!/usr/bin/env bash
# Render one built model as an 8-angle contact sheet and a single hero view.
#   tools/render_asset.sh characters/blockout_man_b [clip] [frame]
# Characters are posed with the Idle clip by default, so they are not in T-pose.
set -euo pipefail
cd "$(dirname "$0")/.."

name="${1:?usage: tools/render_asset.sh <kind>/<name> [clip] [frame]}"
glb="build/models/${name}.glb"
views="build/renders/${name}"
BLENDER="${BLENDER:-blender}"

clip="${2:-}"
frame="${3:-1}"
if [ -z "$clip" ] && [[ "$name" == characters/* ]]; then
  clip="Idle"
fi

[ -f "$glb" ] || { echo "no model at $glb; run: make asset NAME=$name" >&2; exit 1; }
rm -rf "$views"

log="$(mktemp)"
if ! "$BLENDER" --background --python-exit-code 1 --python tools/render_turntable.py -- \
    --in "$glb" --out "$views" --clip "$clip" --frame "$frame" >"$log" 2>&1; then
  cat "$log" >&2
  rm -f "$log"
  echo "[render] $name: failed" >&2
  exit 1
fi
rm -f "$log"

magick montage "$views"/view_*.png -tile 4x2 -geometry +0+0 "build/renders/${name}.png"
cp "$views/view_07.png" "build/renders/${name}_hero.png"
echo "[render] $name -> build/renders/${name}.png"
