#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist build
name="Keep Screen On - Apps Schedule.app"
app="build/$name"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp apps/macos/Info.plist "$app/Contents/"
cp assets/icon.icns LICENSE "$app/Contents/Resources/"
for arch in arm64 x86_64; do
 swiftc -swift-version 5 -O -target "$arch-apple-macos13.0" apps/macos/main.swift -o "build/KeepScreenOn-$arch"
done
lipo -create build/KeepScreenOn-arm64 build/KeepScreenOn-x86_64 -output "$app/Contents/MacOS/KeepScreenOn"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" dist/Keep-Screen-On-2.0.0-beta.21-mac-universal.zip
mkdir -p build/dmg
ditto "$app" "build/dmg/$name"
ln -s /Applications build/dmg/Applications
hdiutil create -volname "Keep Screen On" -srcfolder build/dmg -ov -format UDZO dist/Keep-Screen-On-2.0.0-beta.21-mac-universal.dmg
