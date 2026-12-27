#!/usr/bin/env bash
# Checks the two builds in build/export/ and launches the Mac one.
#   tools/check_build.sh 0.1.0 [--signed]
# With --signed the Mac build must be the release made by tools/sign_mac.sh:
# signed with a Developer ID, accepted by Apple, the ticket stapled on. Without
# it, a build signed that way is still checked in full, and one that is not is
# only reported as such. MAC_DMG names another .dmg to check than the usual one.
# The Mac app is copied out of its .dmg and run four times in a window, muted
# and recording itself: three seconds of the title screen, the rota, the
# licences, then shift 1 played by its script. A window opens for each and
# closes by itself. Frames of all four go to build/shots/, the shift's clip
# to build/clips/. The .exe cannot be run on
# a Mac; its icon and version details are read out of the file instead.
set -euo pipefail
cd "$(dirname "$0")/.."

version="${1:?usage: tools/check_build.sh <version> [--signed]}"
need_signed=0; [ "${2:-}" = "--signed" ] && need_signed=1
root="$(pwd)"
dmg="${MAC_DMG:-$root/build/export/mac/HowHardCanItBe-$version.dmg}"
exe="$root/build/export/win/HowHardCanItBe-$version.exe"
work="$root/build/check"
[ -f "$dmg" ] || { echo "[check] no $dmg: run make export-mac" >&2; exit 1; }
[ -f "$exe" ] || { echo "[check] no $exe: run make export-win" >&2; exit 1; }

# Only the folders this script makes are emptied.
mkdir -p "$work/mount" "$work/app" "$root/build/shots" "$root/build/clips"
if [ -d "$work/app/How Hard Can It Be.app" ]; then rm -r "$work/app/How Hard Can It Be.app"; fi
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mount" "$dmg"
cp -R "$work/mount/How Hard Can It Be.app" "$work/app/"
hdiutil detach -quiet "$work/mount"
app="$work/app/How Hard Can It Be.app"
binary="$app/Contents/MacOS/How Hard Can It Be"
pack="$app/Contents/Resources/How Hard Can It Be.pck"
plist="$app/Contents/Info.plist"

fail=0
say() { printf '[check] %s\n' "$*"; }
want() {  # want <description> <actual> <expected>
  if [ "$2" = "$3" ]; then say "ok    $1: $2"; else say "WRONG $1: $2 (expected $3)"; fail=1; fi
}
# How many times a file's name appears in a pack. 0 means it is not in it.
packed() { grep -a -c "$1" "$2" || true; }

say "Mac: $(du -h "$dmg" | cut -f1) $(basename "$dmg")"
want "version" "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" "$version"
want "processors" "$(lipo -archs "$binary")" "x86_64 arm64"
if codesign --verify --deep --strict "$app" 2>/dev/null; then say "ok    signature holds"
else say "WRONG signature does not verify"; fail=1; fi
# Who signed it is shown by name in the signature; here only the kind is printed.
if codesign -dvv "$app" 2>&1 | grep -q '^Authority=Developer ID Application'; then
  # What a Mac decides about a copy that came from the internet.
  quarantined="$work/app/quarantined.app"
  if [ -d "$quarantined" ]; then rm -r "$quarantined"; fi
  cp -R "$app" "$quarantined"
  xattr -w com.apple.quarantine "0083;$(printf '%x' "$(date +%s)");Safari;" "$quarantined"
  verdict="$(spctl --assess --type execute -vv "$quarantined" 2>&1 || true)"
  rm -r "$quarantined"
  want "a downloaded copy of the app" "$(printf '%s' "$verdict" | sed -n 's/^source=//p')" "Notarized Developer ID"
  if xcrun stapler validate "$app" >/dev/null 2>&1; then say "ok    Apple's ticket is stapled to the app"
  else say "WRONG no ticket on the app: it would need the internet to open"; fail=1; fi
  if xcrun stapler validate "$dmg" >/dev/null 2>&1; then say "ok    Apple's ticket is stapled to the .dmg"
  else say "WRONG no ticket on the .dmg"; fail=1; fi
  if spctl --assess --type open --context context:primary-signature "$dmg" 2>/dev/null; then say "ok    a Mac accepts the .dmg"
  else say "WRONG a Mac would refuse the .dmg"; fail=1; fi
  if codesign -d --entitlements - "$app" 2>/dev/null | grep -q 'get-task-allow'; then
    say "WRONG the app allows a debugger to attach"; fail=1
  fi
elif [ "$need_signed" = 1 ]; then
  say "WRONG not signed with a Developer ID: run make release-mac"; fail=1
else
  say "note  not signed with a Developer ID: another Mac will refuse to open it. For a release: make release-mac"
fi
sips -s format png "$app/Contents/Resources/icon.icns" --out "$root/build/shots/build_icon.png" >/dev/null
want "icon size" "$(sips -g pixelWidth "$root/build/shots/build_icon.png" | awk '/pixelWidth/{print $2}')" "1024"
sips -Z 256 "$root/build/shots/build_icon.png" >/dev/null  # a small one is enough to look at

for pack_file in "$pack" "$exe"; do
  label="Mac"; [ "$pack_file" = "$exe" ] && label="Windows"
  for needed in level_up_1.mp3 level_up_2.mp3 fredoka-OFL.txt figtree-OFL.txt caveat-OFL.txt street.glb pause_menu.gd rota.gd credits.gd photos/server_room.jpg; do
    [ "$(packed "$needed" "$pack_file")" != "0" ] || { say "WRONG $label: $needed is missing"; fail=1; }
  done
  for unwanted in tests/test_ addons/gut dev/shot; do
    [ "$(packed "$unwanted" "$pack_file")" = "0" ] || { say "WRONG $label: $unwanted should not be in a build"; fail=1; }
  done
  say "ok    $label: music, fonts' licences and scenes are in; tests and tools are not"
done

say "Windows: $(du -h "$exe" | cut -f1) $(basename "$exe")"
uv run --quiet --with pefile python3 - "$exe" "$version" <<'PY' || fail=1
import sys, pefile
exe, version = sys.argv[1], sys.argv[2]
pe = pefile.PE(exe, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
icons = 0
for entry in pe.DIRECTORY_ENTRY_RESOURCE.entries:
    if entry.id == pefile.RESOURCE_TYPE["RT_ICON"]:
        icons = len(entry.directory.entries)
details = {}
for info in getattr(pe, "FileInfo", []):
    for item in info:
        for table in getattr(item, "StringTable", []):
            details.update({k.decode(): v.decode() for k, v in table.entries.items()})
ok = icons > 0 and details.get("ProductVersion", "").startswith(version)
print("[check] %s Windows: %d icon sizes, version %s, named %r" % (
    "ok   " if ok else "WRONG", icons, details.get("ProductVersion"), details.get("ProductName")))
sys.exit(0 if ok else 1)
PY

# Launch it. --write-movie makes the app record itself, which also means a
# frame can be looked at afterwards.
run() {  # run <name> <frames> [arguments for the game]
  local name="$1" frames="$2"; shift 2
  local raw="$work/$name.avi" log="$work/$name.log"
  if ! "$binary" --resolution 1280x720 --write-movie "$raw" --fixed-fps 30 --quit-after "$frames" \
      -- --windowed --mute "$@" >"$log" 2>&1; then
    cat "$log" >&2; say "WRONG the app did not run ($name)"; fail=1; return
  fi
  # Stopped in the middle of a scene, the engine says what was still loaded. That is not a fault.
  if grep "SCRIPT ERROR\|^ERROR" "$log" | grep -qv "still in use at exit"; then
    grep "SCRIPT ERROR\|^ERROR" "$log" | head -5 >&2; say "WRONG the app reported errors ($name)"; fail=1
  else
    say "ok    the app ran without errors ($name)"
  fi
}
run title 90
ffmpeg -y -loglevel error -ss 2.5 -i "$work/title.avi" -frames:v 1 "$root/build/shots/build_mac_title.png"
run rota 75 --screen=rota --done=2
ffmpeg -y -loglevel error -ss 2.0 -i "$work/rota.avi" -frames:v 1 "$root/build/shots/build_mac_rota.png"
run licences 75 --screen=credits --licences
ffmpeg -y -loglevel error -ss 2.0 -i "$work/licences.avi" -frames:v 1 "$root/build/shots/build_mac_licences.png"
run shift 1890 --shift=1 --demo
ffmpeg -y -loglevel error -i "$work/shift.avi" -an -c:v libx264 -pix_fmt yuv420p -crf 23 -movflags +faststart "$root/build/clips/build_mac_shift.mp4"
ffmpeg -y -loglevel error -ss 61 -i "$work/shift.avi" -frames:v 1 "$root/build/shots/build_mac_shift.png"
rm -f "$work/title.avi" "$work/rota.avi" "$work/licences.avi" "$work/shift.avi"
say "frames: build/shots/build_mac_title.png, build_mac_rota.png, build_mac_licences.png, build_mac_shift.png; clip: build/clips/build_mac_shift.mp4"
[ "$fail" = 0 ] && say "all checks passed" || { say "SOME CHECKS FAILED"; exit 1; }
