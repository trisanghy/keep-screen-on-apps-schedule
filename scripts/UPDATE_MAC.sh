#!/bin/bash
set -Eeuo pipefail
REPO=trisanghy/keep-screen-on-apps-schedule
ID=io.github.trisanghy.keepscreenon
NAME="Keep Screen On - Apps Schedule.app"
die(){ echo "$*" >&2; exit 1; }
plist(){ /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
valid(){ [[ -d "$1" && ! -L "$1" && "$(plist "$1" CFBundleIdentifier)" == "$ID" ]]; }
same_identity(){
  local req
  req="$(codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p')"
  [[ -n "$req" ]] && codesign -v --strict -R="$req" "$2" >/dev/null 2>&1
}
apply(){
  local target="$1" stage="$2" pid="$3" previous="$2/previous.app"
  [[ "$stage" == "$(dirname "$target")"/.kso-update.* && -d "$stage" && ! -L "$stage" ]] || die "Invalid stage"
  valid "$target" && valid "$stage/new.app" || die "Invalid bundle"
  if [[ "$pid" != 0 ]]; then
    for ((i=0;i<60;i++)); do if ! kill -0 "$pid" 2>/dev/null; then break; fi; sleep 1; done
    if kill -0 "$pid" 2>/dev/null; then die "App still running; update cancelled."; fi
  fi
  if pgrep -x KeepScreenOn >/dev/null; then die "Another instance is running; existing app retained."; fi
  codesign --verify --deep --strict "$stage/new.app"
  same_identity "$target" "$stage/new.app" || [[ -f "$stage/manual-signature-override" ]] || { open -a "$target" || true; die "Signing identity changed; existing app retained."; }
  [[ "$(plist "$stage/new.app" CFBundleVersion)" -gt "$(plist "$target" CFBundleVersion)" ]] || die "Not a newer build"
  mv "$target" "$previous"
  if ! mv "$stage/new.app" "$target"; then mv "$previous" "$target"; open -a "$target" || true; die "Update rolled back"; fi
  if ! codesign --verify --deep --strict "$target" || ! open -a "$target"; then mv "$target" "$stage/failed.app";mv "$previous" "$target";open -a "$target" || true;die "Update rolled back"; fi
  rm -rf -- "$stage"
  echo "Updated. Settings and schedules preserved."
}
if [[ "${1:-}" == --apply ]]; then apply "$2" "$3" "$4"; exit; fi
mode="${1:---manual}"
[[ "$mode" == --prepare || "$mode" == --manual || "$mode" == --manual-allow-signature-change ]] || die "Unknown mode"
target="${2:-}"
if [[ -z "$target" ]]; then
  for p in "/Applications/$NAME" "$HOME/Applications/$NAME"; do if [[ -d "$p" ]]; then target="$p";break;fi;done
fi
[[ "$(uname -s)" == Darwin && -n "$target" ]] && valid "$target" || die "Installed Keep Screen On not found."
[[ -w "$(dirname "$target")" ]] || die "Applications folder is not writable."
[[ "$(basename "$target")" == "$NAME" ]] || die "Use installed application, not temporary preview."
stage="$(mktemp -d "$(dirname "$target")/.kso-update.XXXXXX")"
keep=0
trap 'if [[ "$keep" == 0 ]]; then rm -rf -- "$stage"; fi' EXIT
curl -fsSL --max-time 45 --retry 2 "https://api.github.com/repos/$REPO/releases?per_page=100" -o "$stage/releases.json"
info="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){ObjC.import("Foundation");var r=JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null)));var a=r.filter(function(x){return !x.draft&&!x.prerelease&&/^mac-v\d+\.\d+\.\d+$/.test(x.tag_name)});a.sort(function(x,y){var p=x.tag_name.slice(5).split(".").map(Number),q=y.tag_name.slice(5).split(".").map(Number);return q[0]-p[0]||q[1]-p[1]||q[2]-p[2]});for(var x of a){var n="Keep-Screen-On-"+x.tag_name.slice(5)+"-mac-universal.zip";if(x.assets.some(y=>y.name===n)&&x.assets.some(y=>y.name==="SHA256SUMS.txt"))return x.tag_name+"|"+n;}return "";}
' "$stage/releases.json")"
[[ -n "$info" ]] || { echo "No verified macOS update published yet."; exit 0; }
IFS='|' read -r tag zip <<< "$info"
[[ "$tag" =~ ^mac-v[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Invalid release"
version="$(echo "$tag" | cut -c6-)"
[[ "$zip" == "Keep-Screen-On-$version-mac-universal.zip" ]] || die "Invalid asset"
if [[ "$(plist "$target" CFBundleShortVersionString)" == "$version" ]]; then echo "Already up to date.";exit 0;fi
base="https://github.com/$REPO/releases/download/$tag"
curl -fsSL --max-time 180 --retry 2 "$base/$zip" -o "$stage/$zip"
curl -fsSL --max-time 45 --retry 2 "$base/SHA256SUMS.txt" -o "$stage/SHA256SUMS.txt"
hash="$(awk -v n="$zip" '$2==n{print $1;exit}' "$stage/SHA256SUMS.txt")"
[[ "$hash" =~ ^[0-9a-fA-F]{64}$ && "$(shasum -a 256 "$stage/$zip" | awk '{print $1}')" == "$hash" ]] || die "Checksum mismatch"
mkdir "$stage/unzip";ditto -x -k "$stage/$zip" "$stage/unzip"
mv "$stage/unzip/$NAME" "$stage/new.app"
valid "$stage/new.app" && codesign --verify --deep --strict "$stage/new.app" || die "Invalid update"
[[ "$(plist "$stage/new.app" CFBundleShortVersionString)" == "$version" ]] || die "Wrong version"
old="$(plist "$target" CFBundleVersion)";new="$(plist "$stage/new.app" CFBundleVersion)"
[[ "$old" =~ ^[0-9]+$ && "$new" =~ ^[0-9]+$ ]] || die "Invalid build number"
if ((new<=old)); then echo "Already up to date.";exit 0;fi
if ! same_identity "$target" "$stage/new.app"; then
  [[ "$mode" == --manual-allow-signature-change ]] || die "Signing identity changed. Update blocked to protect macOS permissions."
  touch "$stage/manual-signature-override"
fi
cp "$0" "$stage/apply.sh"
if [[ "$mode" == --prepare ]]; then keep=1;echo "KSO_READY=$stage";exit 0;fi
if pgrep -x KeepScreenOn >/dev/null; then die "Quit Keep Screen On with Cmd+Q first.";fi
keep=1
apply "$target" "$stage" 0
