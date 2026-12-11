#!/usr/bin/env bash
# Screenshot or short clip of a Godot scene. A window opens briefly and closes by itself.
#   tools/capture.sh shot res://levels/test_room.tscn [seconds-before-shot]
#   tools/capture.sh clip res://levels/test_room.tscn [seconds]
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:?usage: tools/capture.sh shot|clip <scene> [seconds]}"
scene="${2:?scene path, e.g. res://levels/test_room.tscn}"
GODOT="${GODOT:-godot}"
name="$(basename "$scene" .tscn)"
root="$(pwd)"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

case "$mode" in
  shot)
    seconds="${3:-1.5}"
    out="$root/build/shots/$name.png"
    mkdir -p "$(dirname "$out")"
    if ! "$GODOT" --path game --resolution 1280x720 -s res://dev/shot.gd -- "$scene" "$out" "$seconds" >"$log" 2>&1; then
      cat "$log" >&2; exit 1
    fi
    [ -f "$out" ] || { cat "$log" >&2; echo "[shot] no image written" >&2; exit 1; }
    echo "[shot] $scene -> build/shots/$name.png"
    ;;
  clip)
    seconds="${3:-8}"
    fps=30
    frames=$(( seconds * fps ))
    raw="$root/build/clips/$name.avi"
    out="$root/build/clips/$name.mp4"
    mkdir -p "$(dirname "$out")"
    if ! "$GODOT" --path game --resolution 1280x720 --write-movie "$raw" --fixed-fps "$fps" \
        --quit-after "$frames" "$scene" >"$log" 2>&1; then
      cat "$log" >&2; exit 1
    fi
    ffmpeg -y -loglevel error -i "$raw" -an -c:v libx264 -pix_fmt yuv420p -crf 23 -movflags +faststart "$out"
    rm -f "$raw"
    echo "[clip] $scene -> build/clips/$name.mp4"
    ;;
  *)
    echo "unknown mode: $mode" >&2; exit 1 ;;
esac
