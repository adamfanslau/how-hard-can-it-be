#!/usr/bin/env bash
# Build one model: run its Blender generator, validate the .glb, copy it into the game.
#   tools/build_asset.sh characters/blockout_man_b
set -euo pipefail
cd "$(dirname "$0")/.."

name="${1:?usage: tools/build_asset.sh <kind>/<name>}"
script="art/blender/${name}.py"
out="build/models/${name}.glb"
dest="game/assets/models/${name}.glb"
BLENDER="${BLENDER:-blender}"

[ -f "$script" ] || { echo "no generator at $script" >&2; exit 1; }
mkdir -p "$(dirname "$out")" "$(dirname "$dest")"

log="$(mktemp)"
if ! "$BLENDER" --background --python-exit-code 1 --python "$script" -- --out "$out" >"$log" 2>&1; then
  cat "$log" >&2
  rm -f "$log"
  echo "[asset] $name: generator failed" >&2
  exit 1
fi
grep -E '^\[export\]' "$log" || true
rm -f "$log"

node tools/validate_glb.mjs "$out"
cp "$out" "$dest"
echo "[asset] $name -> $dest"
