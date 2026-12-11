#!/usr/bin/env bash
# Report which tools are installed. Exits 1 if a required one is missing.
cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
BLENDER="${BLENDER:-blender}"
missing=0

check() { # name, required(yes/no), version command…
  local name="$1" required="$2"
  shift 2
  local version
  if version="$("$@" 2>/dev/null | head -n 1)" && [ -n "$version" ]; then
    printf '  ok       %-14s %s\n' "$name" "$version"
  elif [ "$required" = yes ]; then
    printf '  MISSING  %-14s\n' "$name"
    missing=1
  else
    printf '  optional %-14s not installed\n' "$name"
  fi
}

echo "Game:"
check godot yes "$GODOT" --version
echo "Art pipeline:"
check blender yes "$BLENDER" --version
check node yes node --version
check imagemagick yes magick --version
check rsvg-convert yes rsvg-convert --version
check ffmpeg yes ffmpeg -version
echo "Code quality:"
check gdlint yes gdlint --version
check gdformat yes gdformat --version

if [ -d tools/node_modules/gltf-validator ]; then
  printf '  ok       %-14s installed\n' "npm packages"
else
  printf '  MISSING  %-14s run: npm install --prefix tools\n' "npm packages"
  missing=1
fi

templates="$HOME/Library/Application Support/Godot/export_templates"
if [ -d "$templates" ] && [ -n "$(ls -A "$templates" 2>/dev/null)" ]; then
  printf '  ok       %-14s %s\n' "export templates" "$(ls "$templates" | tr '\n' ' ')"
else
  printf '  optional %-14s not installed (needed for make export-*)\n' "export templates"
fi

exit $missing
