#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# The Command Line Tools' macOS 27 SDK makes SwiftUI's @State a macro whose plugin CLT does not ship.
clt_sdk="$(xcode-select -p)/SDKs/MacOSX26.sdk"
[[ -d "$clt_sdk" ]] && export SDKROOT="${SDKROOT:-$clt_sdk}"
swift build -c release --arch arm64
bin="$(swift build -c release --arch arm64 --show-bin-path)"

version="${APP_VERSION:-0.0.0}"
app="$PWD/build/Keyboard Cleaner.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp "$bin/KeyboardCleaner" "$app/Contents/MacOS/KeyboardCleaner"
cp assets/KeyboardCleaner.icns "$app/Contents/Resources/KeyboardCleaner.icns"
sparkle="$app/Contents/Frameworks/Sparkle.framework"
cp -R "$bin/Sparkle.framework" "$sparkle"
# Sparkle only needs its XPC services in sandboxed apps.
rm -rf "$sparkle/Versions/B/XPCServices" "$sparkle/XPCServices"
load_commands="$(otool -l "$app/Contents/MacOS/KeyboardCleaner")"
if [[ "$load_commands" != *'path @executable_path/../Frameworks '* ]]; then
    install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/KeyboardCleaner"
fi
cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>tech.maxanderson.keyboard-cleaner</string>
<key>CFBundleName</key><string>Keyboard Cleaner</string>
<key>CFBundleDisplayName</key><string>Keyboard Cleaner</string>
<key>CFBundleExecutable</key><string>KeyboardCleaner</string>
<key>CFBundleIconFile</key><string>KeyboardCleaner</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$(date -u +%Y%m%d%H%M%S)</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>NSHighResolutionCapable</key><true/>
<key>SUFeedURL</key><string>https://keyboard-cleaner.maxanderson.tech/updates/macos/appcast.xml</string>
<key>SUPublicEDKey</key><string>5E65lPsWGr/XatS/90R5gHIfOkRNhQ+q0M9mRuMpGVU=</string>
<key>SUEnableAutomaticChecks</key><true/>
</dict></plist>
EOF
identity="${CODESIGN_IDENTITY:--}"
sign=(codesign --force --options runtime --sign "$identity")
[[ "$identity" == - ]] || sign+=(--timestamp)
# Inside out: Sparkle's helpers, then the framework, then the app. --deep would sign them all alike.
"${sign[@]}" "$sparkle/Versions/B/Autoupdate"
"${sign[@]}" "$sparkle/Versions/B/Updater.app"
"${sign[@]}" "$sparkle"
# Library validation only loads a framework signed with the app's own Team ID, and an ad-hoc signature has none, so
# an ad-hoc app would fail in dyld before main. A Developer ID build signs both alike and keeps library validation.
app_sign=("${sign[@]}")
[[ "$identity" != - ]] || app_sign+=(--entitlements scripts/ad-hoc.entitlements)
"${app_sign[@]}" "$app"
codesign --verify --strict "$app"
printf '%s\n' "$app"
