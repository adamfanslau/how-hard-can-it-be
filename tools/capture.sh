#!/usr/bin/env bash
# Screenshot or short clip of a Godot scene. A window opens briefly and closes by itself.
# The game itself starts in full screen; captures ask for a 1280x720 window.
#   tools/capture.sh shot res://levels/test_room.tscn
#   tools/capture.sh clip res://levels/test_room.tscn
# Optional environment:
#   NAME=style_toon          output file name (default: the scene's name)
#   SECONDS_ARG=8            clip length, or wait before a shot
#   SCENE_ARGS="--look=toon" passed to the scene (read with OS.get_cmdline_user_args)
#   SIZE_ARG=1920x1080       window size in pixels (default 1280x720)
#   GODOT_FLAGS="--rendering-method forward_plus"
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:?usage: tools/capture.sh shot|clip <scene>}"
scene="${2:?scene path, e.g. res://levels/test_room.tscn}"
GODOT="${GODOT:-godot}"
name="${NAME:-$(basename "$scene" .tscn)}"
root="$(pwd)"
size="${SIZE_ARG:-1280x720}"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
# shellcheck disable=SC2206
flags=(${GODOT_FLAGS:-})
# shellcheck disable=SC2206
scene_args=(${SCENE_ARGS:-})

case "$mode" in
  shot)
    seconds="${SECONDS_ARG:-1.5}"
    out="$root/build/shots/$name.png"
    mkdir -p "$(dirname "$out")"
    if ! "$GODOT" --path game ${flags[@]+"${flags[@]}"} --windowed --resolution "$size" -s res://dev/shot.gd -- \
        "$scene" "$out" "$seconds" ${scene_args[@]+"${scene_args[@]}"} >"$log" 2>&1; then
      cat "$log" >&2; exit 1
    fi
    [ -f "$out" ] || { cat "$log" >&2; echo "[shot] no image written" >&2; exit 1; }
    echo "[shot] $scene -> build/shots/$name.png"
    ;;
  clip)
    seconds="${SECONDS_ARG:-8}"
    fps=30
    frames=$(( seconds * fps ))
    raw="$root/build/clips/$name.avi"
    out="$root/build/clips/$name.mp4"
    mkdir -p "$(dirname "$out")"
    if ! "$GODOT" --path game ${flags[@]+"${flags[@]}"} --windowed --resolution "$size" --write-movie "$raw" --fixed-fps "$fps" \
        --quit-after "$frames" "$scene" -- ${scene_args[@]+"${scene_args[@]}"} >"$log" 2>&1; then
      cat "$log" >&2; exit 1
    fi
    ffmpeg -y -loglevel error -i "$raw" -c:a aac -b:a 128k -c:v libx264 -pix_fmt yuv420p -crf 23 -movflags +faststart "$out"
    rm -f "$raw"
    echo "[clip] $scene -> build/clips/$name.mp4"
    ;;
  *)
    echo "unknown mode: $mode" >&2; exit 1 ;;
esac
