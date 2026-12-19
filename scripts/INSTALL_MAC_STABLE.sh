#!/bin/bash
# Install the newest published stable native app; never select Beta/CI builds.
set -Eeuo pipefail
REPO="trisanghy/keep-screen-on-apps-schedule"
ID="io.github.trisanghy.keepscreenon"
NAME="Keep Screen On - Apps Schedule.app"
die(){ printf '%s\n' "$*" >&2; exit 1; }
[[ "$(uname -s)" == Darwin ]] || die "macOS required."
OS="$(sw_vers -productVersion)"; [[ "${OS%%.*}" -ge 13 ]] || die "macOS 13 or later is required."
TMP="$(mktemp -d "${TMPDIR:-/tmp}/kso-stable-install.XXXXXX")"
STAGE=""; TARGET=""; INSTALLED=0
cleanup(){
  if [[ -n "$STAGE" && -d "$STAGE" && ! -L "$STAGE" && "$STAGE" == */.kso-install.* ]]; then
    if [[ "$INSTALLED" == 0 && -d "$STAGE/previous.app" ]]; then
      if [[ ! -e "$TARGET" && ! -L "$TARGET" ]] && mv "$STAGE/previous.app" "$TARGET"; then
        echo "Previous installation restored."
      else
        printf 'Previous app preserved at: %s\n' "$STAGE/previous.app" >&2
        STAGE=""
      fi
    fi
    if [[ -n "$STAGE" ]]; then rm -rf -- "$STAGE"; fi
  fi
  if [[ -d "$TMP" && ! -L "$TMP" && "$TMP" == */kso-stable-install.* ]]; then rm -rf -- "$TMP"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
echo "Checking latest Stable release..."
curl -fsSL --retry 3 -H 'Accept: application/vnd.github+json' -H 'Cache-Control: no-cache' \
 "https://api.github.com/repos/$REPO/releases/latest?fresh=$(date +%s)" -o "$TMP/release.json"
INFO="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){
  ObjC.import("Foundation");
  var s=$.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null);
  if(!s) throw Error("Could not read release metadata");
  var r=JSON.parse(ObjC.unwrap(s));
  if(r.draft||r.prerelease||!/^v\d+\.\d+\.\d+$/.test(r.tag_name||""))throw Error("No stable release available");
  var name="Keep-Screen-On-"+r.tag_name.slice(1)+"-mac-universal.zip";
  var a=(r.assets||[]).filter(function(x){return x.name===name&&x.size>0;})[0];
  var sum=(r.assets||[]).filter(function(x){return x.name==="SHA256SUMS.txt"&&x.size>0;})[0];
  if(!a||!sum)throw Error("Stable release is missing required assets");
  return [r.tag_name,name,a.browser_download_url,sum.browser_download_url].join("|");
}' "$TMP/release.json")"
IFS='|' read -r TAG ZIP URL SUMS <<< "$INFO"
BASE="https://github.com/$REPO/releases/download/$TAG"
[[ "$ZIP" == "Keep-Screen-On-${TAG#v}-mac-universal.zip" && "$URL" == "$BASE/$ZIP" && "$SUMS" == "$BASE/SHA256SUMS.txt" ]] || die "Unexpected download URL."
echo "Downloading $TAG (Apple Silicon / Intel)..."
curl -fLsS --retry 3 "$URL" -o "$TMP/$ZIP"
curl -fLsS --retry 3 "$SUMS" -o "$TMP/SHA256SUMS.txt"
EXPECTED="$(awk -v f="$ZIP" '$2==f {print $1; exit}' "$TMP/SHA256SUMS.txt")"
[[ "$EXPECTED" =~ ^[a-fA-F0-9]{64}$ ]] || die "Missing SHA-256 checksum."
ACTUAL="$(shasum -a 256 "$TMP/$ZIP" | awk '{print $1}')"
[[ "$ACTUAL" == "$EXPECTED" ]] || die "SHA-256 mismatch. Installation stopped."
mkdir "$TMP/app"
ditto -x -k "$TMP/$ZIP" "$TMP/app"
APP="$TMP/app/$NAME"
PLIST="$APP/Contents/Info.plist"
[[ -x "$APP/Contents/MacOS/KeepScreenOn" && -f "$PLIST" ]] || die "Invalid application bundle."
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST")" == "$ID" ]] || die "Unexpected bundle identifier."
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")" == "${TAG#v}" ]] || die "Version mismatch."
codesign --verify --deep --strict "$APP"
# Request a normal quit before replacing the bundle, then fall back to TERM if needed.
RUNNING="$(/usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon")).count')"
[[ "$RUNNING" =~ ^[0-9]+$ ]] || die "Could not verify running applications."
if (( RUNNING > 0 )); then
  /usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); const a=$.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon")); for(let i=0;i<Number(a.count);i++) a.objectAtIndex(i).terminate;' >/dev/null 2>&1 || true
  for _ in {1..48}; do
    RUNNING="$(/usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon")).count')"
    (( RUNNING == 0 )) && break
    sleep .25
  done
  if (( RUNNING > 0 )); then
    pkill -TERM -x KeepScreenOn 2>/dev/null || true
    for _ in {1..20}; do
      RUNNING="$(/usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon")).count')"
      (( RUNNING == 0 )) && break
      sleep .25
    done
  fi
  (( RUNNING == 0 )) || die "Keep Screen On could not be closed for the update."
fi
# Update the existing installation in place; otherwise prefer /Applications.
if [[ -e "/Applications/$NAME" || -L "/Applications/$NAME" ]]; then
  DEST="/Applications"
elif [[ -e "$HOME/Applications/$NAME" || -L "$HOME/Applications/$NAME" ]]; then
  DEST="$HOME/Applications"
elif [[ -w /Applications ]]; then
  DEST="/Applications"
else
  DEST="$HOME/Applications"; mkdir -p "$DEST"
fi
[[ -d "$DEST" && -w "$DEST" ]] || die "Applications folder is not writable. Use the official DMG to update it manually."
TARGET="$DEST/$NAME"
[[ ! -L "$TARGET" ]] || die "Refusing to replace a symbolic link."
if [[ -e "$TARGET" ]]; then
  [[ -d "$TARGET" && -f "$TARGET/Contents/Info.plist" ]] || die "Existing path is not an application."
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$TARGET/Contents/Info.plist")" == "$ID" ]] || die "Refusing to replace an unrelated application."
fi
STAGE="$(mktemp -d "$DEST/.kso-install.XXXXXX")"
ditto "$APP" "$STAGE/new.app"
codesign --verify --deep --strict "$STAGE/new.app"
if [[ -e "$TARGET" ]]; then mv "$TARGET" "$STAGE/previous.app"; fi
mv "$STAGE/new.app" "$TARGET"
INSTALLED=1
echo "Installed Stable $TAG: $TARGET"
echo "Existing schedules and settings have been preserved."
shortcut="$HOME/Desktop/$NAME"
if [[ -d "$HOME/Desktop" && ! -e "$shortcut" && ! -L "$shortcut" ]]; then
  ln -s "$TARGET" "$shortcut" || echo "Could not create desktop shortcut."
fi
open -a "$TARGET" || echo "Installation succeeded. Open the application from Finder."
echo "Approve only the permissions required by your scheduled tasks in Privacy & Security."
open 'x-apple.systempreferences:com.apple.preference.security?Privacy' 2>/dev/null || true

