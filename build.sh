#!/bin/bash
set -eu
cd "$(dirname "$0")"
app='HS Wire Restore.app'
mkdir -p "$app/Contents/MacOS"
swiftc -O -target arm64-apple-macos14.0 Restore.swift App.swift -o "$app/Contents/MacOS/Restore"
cat > "$app/Contents/Info.plist" <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Restore</string>
<key>CFBundleIdentifier</key><string>com.hs.wirerestore</string>
<key>CFBundleName</key><string>HS Wire Restore</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PL
codesign --force --sign - "$app"
codesign --verify "$app"
ditto "$app" "$HOME/Applications/$app"
