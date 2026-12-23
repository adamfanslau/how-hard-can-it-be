#!/usr/bin/env bash
# Builds the Mac release: an app signed with a Developer ID, checked by Apple
# (notarised), in a signed .dmg that carries Apple's ticket.
#   tools/sign_mac.sh 0.1.1
# A Mac then opens the downloaded game with a double click, on or off line.
#
# What has to be on this Mac first, once (docs/workflow.md, Release):
#   - a "Developer ID Application" certificate in the login keychain;
#   - a notarytool profile called hhcib-notary, made with
#       xcrun notarytool store-credentials hhcib-notary
# Neither a name, a team id nor a password is written in this repository: the
# certificate is found in the keychain, and the password stays in it.
#
#   SIGN_IDENTITY   which certificate, when the keychain has more than one
#                   Developer ID: its name or its 40-character hash.
#   SIGN_IDENTITY=- a rehearsal: signs without a certificate and sends nothing
#                   to Apple. The .dmg it makes is no better than an unsigned
#                   build and is named -rehearsal, so it cannot be released.
#   NOTARY_PROFILE  the notarytool profile, if not hhcib-notary.
set -euo pipefail
cd "$(dirname "$0")/.."

version="${1:?usage: tools/sign_mac.sh <version>}"
godot="${GODOT:-godot}"
profile="${NOTARY_PROFILE:-hhcib-notary}"
name="How Hard Can It Be"
root="$(pwd)"
work="$root/build/release/mac"
app="$work/$name.app"
out="$root/build/export/mac/HowHardCanItBe-$version.dmg"

say() { printf '[sign] %s\n' "$*"; }
die() { printf '[sign] %s\n' "$*" >&2; exit 1; }

# --- which certificate -------------------------------------------------------
identity="${SIGN_IDENTITY:-}"
if [ -z "$identity" ]; then
  found="$(security find-identity -v -p codesigning | grep 'Developer ID Application' || true)"
  count="$(printf '%s' "$found" | grep -c . || true)"
  if [ "$count" = 0 ]; then
    die "no Developer ID Application certificate in the keychain. Make one in Xcode:
       Settings, Accounts, Manage Certificates, +, Developer ID Application.
       (SIGN_IDENTITY=- rehearses the steps without one.)"
  elif [ "$count" != 1 ]; then
    die "$count Developer ID certificates in the keychain: set SIGN_IDENTITY to the one to use."
  fi
  identity="$(printf '%s' "$found" | awk '{print $2}')"
fi
rehearsal=0
if [ "$identity" = "-" ]; then
  rehearsal=1
  out="${out%.dmg}-rehearsal.dmg"
  say "REHEARSAL: no certificate, nothing is sent to Apple"
fi

# --- the app -----------------------------------------------------------------
# Only what this script makes is cleared away.
mkdir -p "$work" "$(dirname "$out")"
if [ -d "$app" ]; then rm -r "$app"; fi
if [ -d "$work/stage" ]; then rm -r "$work/stage"; fi
say "exporting the app"
"$godot" --headless --path game --import >/dev/null 2>&1 || true
"$godot" --headless --path game --export-release "macOS" "$app" >"$work/export.log" 2>&1 \
  || { cat "$work/export.log" >&2; die "the export failed"; }
[ -x "$app/Contents/MacOS/$name" ] || die "the export made no app: see $work/export.log"
built="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
[ "$built" = "$version" ] || die "the app says version $built, not $version"

# Godot signs the app itself, without a certificate. Sign again with the real
# one: with the hardened runtime, which Apple's check insists on, and Apple's
# timestamp. The game needs no entitlements (it is GDScript only).
sign() {  # sign <file or bundle>
  if [ "$rehearsal" = 1 ]; then codesign --force --options runtime --sign - "$1"
  else codesign --force --options runtime --timestamp --sign "$identity" "$1"; fi
}
# Anything executable inside is signed before the bundle that holds it.
while IFS= read -r inner; do sign "$inner"; done < <(
  find "$app/Contents" -type f \( -name '*.dylib' -o -name '*.so' \) 2>/dev/null)
say "signing the app"
sign "$app"
codesign --verify --deep --strict "$app" || die "the app's signature does not hold"

# --- Apple's check -----------------------------------------------------------
notarise() {  # notarise <file>
  local result id status
  say "sending $(basename "$1") to Apple (a few minutes)"
  result="$(xcrun notarytool submit "$1" --keychain-profile "$profile" --wait --output-format json)" \
    || die "could not reach Apple's notary service. Is the profile $profile stored?
       xcrun notarytool store-credentials $profile"
  id="$(printf '%s' "$result" | /usr/bin/python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("id",""))')"
  status="$(printf '%s' "$result" | /usr/bin/python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("status",""))')"
  if [ "$status" != "Accepted" ]; then
    [ -n "$id" ] && xcrun notarytool log "$id" --keychain-profile "$profile" >&2 || true
    die "Apple answered: ${status:-nothing}"
  fi
  say "Apple accepted $(basename "$1")"
}

if [ "$rehearsal" = 0 ]; then
  # The app first, so that its own ticket can be stapled to it: a copy dragged
  # out of the .dmg then opens without the internet.
  ditto -c -k --keepParent "$app" "$work/app.zip"
  notarise "$work/app.zip"
  rm "$work/app.zip"
  xcrun stapler staple "$app" >/dev/null || die "could not staple the ticket to the app"
fi

# --- the .dmg ----------------------------------------------------------------
say "packing the .dmg"
mkdir "$work/stage"
cp -R "$app" "$work/stage/"
ln -s /Applications "$work/stage/Applications"
if [ -f "$out" ]; then rm "$out"; fi
hdiutil create -quiet -volname "$name" -srcfolder "$work/stage" -format UDZO -ov "$out"
rm -r "$work/stage"
sign "$out"

if [ "$rehearsal" = 0 ]; then
  notarise "$out"
  xcrun stapler staple "$out" >/dev/null || die "could not staple the ticket to the .dmg"
  spctl --assess --type open --context context:primary-signature "$out" \
    || die "this Mac would still refuse the .dmg"
  say "done: $out"
  say "next: make check-builds SIGNED=1"
else
  say "rehearsal done: $out (not for release)"
fi
