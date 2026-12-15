#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist build
name="Keep Screen On - Apps Schedule.app"
app="build/$name"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp apps/macos/Info.plist "$app/Contents/"
# Each CI run has a monotonically increasing numeric build, even without a Release.
if [[ "${GITHUB_RUN_NUMBER:-}" =~ ^[0-9]+$ ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $((100000+GITHUB_RUN_NUMBER))" "$app/Contents/Info.plist"
fi
bash -n scripts/UPDATE_MAC.sh
cp assets/icon.icns LICENSE scripts/UPDATE_MAC.sh "$app/Contents/Resources/"
for arch in arm64 x86_64; do
 swiftc -swift-version 5 -O -target "$arch-apple-macos13.0" apps/macos/main.swift -o "build/KeepScreenOn-$arch"
done
lipo -create build/KeepScreenOn-arm64 build/KeepScreenOn-x86_64 -output "$app/Contents/MacOS/KeepScreenOn"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" dist/Keep-Screen-On-2.0.10-mac-universal.zip
mkdir -p build/dmg
ditto "$app" "build/dmg/$name"
ln -s /Applications build/dmg/Applications
# DiskImages can temporarily report Resource busy on hosted macOS runners.
# Retry only that transient error; never publish an unverified image.
dmg=dist/Keep-Screen-On-2.0.10-mac-universal.dmg
log=$(mktemp)
trap 'rm -f "$log"' EXIT
for attempt in 1 2 3; do
  if hdiutil create -volname "Keep Screen On" -srcfolder build/dmg -ov -format UDZO "$dmg" >"$log" 2>&1; then
    cat "$log"
    hdiutil verify "$dmg"
    exit 0
  fi
  cat "$log" >&2
  if ! grep -qi 'Resource busy' "$log" || [ "$attempt" -eq 3 ]; then
    exit 1
  fi
  rm -f "$dmg"
  sleep "$((attempt * 5))"
done
exit 1
