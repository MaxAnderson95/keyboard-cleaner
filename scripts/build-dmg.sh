#!/bin/bash
# Builds the drag-to-install disk image: the app and an Applications link at the root of an APFS volume named after
# the app, lzfse-compressed and read-only. It does not sign or notarize the image; the release does.
#
# Usage: build-dmg.sh <path to .app> <output .dmg>
set -euo pipefail

(( $# == 2 )) || { echo "usage: build-dmg.sh <path to .app> <output .dmg>" >&2; exit 2; }
app="${1%/}"
out="$2"
[[ "$app" == *.app && -d "$app" ]] || { echo "build-dmg.sh: $app is not an app bundle" >&2; exit 2; }
name="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$app/Contents/Info.plist")"

staging="$(mktemp -d "${TMPDIR:-/tmp}/build-dmg.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
# ditto keeps the framework symlinks and the signatures intact.
ditto "$app" "$staging/$(basename "$app")"
ln -s /Applications "$staging/Applications"

mkdir -p "$(dirname "$out")"
hdiutil create -volname "$name" -srcfolder "$staging" -fs APFS -format ULFO -ov "$out"
printf '%s\n' "$out"
