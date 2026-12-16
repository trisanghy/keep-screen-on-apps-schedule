#!/bin/bash
set -Eeuo pipefail
REPO=trisanghy/keep-screen-on-apps-schedule
ID=io.github.trisanghy.keepscreenon
NAME="Keep Screen On - Apps Schedule.app"
die(){ echo "$*" >&2; exit 1; }
plist(){ /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
valid(){ [[ -d "$1" && ! -L "$1" && "$(plist "$1" CFBundleIdentifier)" == "$ID" ]]; }
is_adhoc(){
  local details
  details="$(/usr/bin/codesign -dv --verbose=4 "$1" 2>&1)" || return 1
  printf '%s\n' "$details" | grep -Fx 'Signature=adhoc' >/dev/null
}
requirement(){
  /usr/bin/codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p'
}
same_identity(){
  local prior next
  prior="$(requirement "$1")"; next="$(requirement "$2")"
  [[ -n "$prior" && -n "$next" ]] &&
    /usr/bin/codesign --verify --strict -R="$prior" "$2" >/dev/null 2>&1 &&
    /usr/bin/codesign --verify --strict -R="$next" "$1" >/dev/null 2>&1
}
# A one-time, explicit Terminal update may migrate an old ad-hoc installation.
# Background updates never silently change its privacy identity.
prepare_signing(){
  local old="$1" new="$2" scratch="$3" mode="$4"
  local identity="" previous="" identities=""
  /usr/bin/codesign --verify --deep --strict "$old" || die "Chữ ký bản đang cài không hợp lệ; không thay thế."
  if same_identity "$old" "$new"; then return 0; fi
  if is_adhoc "$old"; then
    if [[ "$mode" == --prepare ]]; then
      echo "KSO_CONSENT_BUILD=$(plist "$new" CFBundleVersion)"
      die "KSO_SIGNING_CONSENT_REQUIRED"
    fi
    identity="$(printenv KSO_SIGN_IDENTITY || true)"
    if [[ -z "$identity" ]]; then
      # Reuse a unique existing Apple identity; never create or trust a new certificate.
      identities="$(/usr/bin/security find-identity -v -p codesigning)" || die "Không đọc được chứng chỉ ký mã."
      local candidates
      candidates="$(printf '%s\n' "$identities" | awk '/"(Apple Development|Developer ID Application|Apple Distribution|Mac Developer): / && length($2)==40 {print toupper($2)}' | sort -u)"
      if [[ "$(printf '%s\n' "$candidates" | awk 'NF{n++} END{print n+0}')" == 1 ]]; then identity="$candidates"; fi
    fi
    if [[ -z "$identity" ]]; then
      is_adhoc "$new" || die "Bản CI có chữ ký khác loại; không tự thay thế."
      echo "Cập nhật bản ad-hoc đã xác minh. macOS có thể yêu cầu cấp lại quyền."
      touch "$scratch/adhoc-migration"
      return 0
    fi
  else
    /usr/bin/codesign -d --extract-certificates="$scratch/prior-cert-" "$old" >/dev/null 2>&1 || die "Không đọc được chứng chỉ của bản đang cài."
    [[ -s "$scratch/prior-cert-0" ]] || die "Thiếu chứng chỉ ký cũ."
    previous="$(shasum -a 1 "$scratch/prior-cert-0" | awk '{print toupper($1)}')"
    identity="$previous"
    is_adhoc "$new" || die "Chữ ký nhà phát hành không tương thích."
  fi
  [[ "$identity" =~ ^[0-9A-Fa-f]{40}$ ]] || die "KSO_SIGN_IDENTITY phải là SHA-1 của chứng chỉ ký mã hợp lệ."
  identity="$(printf '%s' "$identity" | tr '[:lower:]' '[:upper:]')"
  identities="$(/usr/bin/security find-identity -v -p codesigning)" || die "Không đọc được chứng chỉ ký mã."
  printf '%s\n' "$identities" | awk -v wanted="$identity" '$2==wanted{ok=1} END{exit !ok}' || die "Không có khóa ký cũ trong Keychain. Giữ nguyên ứng dụng."
  /usr/bin/codesign --force --sign "$identity" "$new"
  /usr/bin/codesign --verify --deep --strict "$new"
  if [[ -n "$previous" ]]; then
    same_identity "$old" "$new" || die "Chứng chỉ không giữ được định danh cũ."
    echo "Đã giữ nguyên định danh ký mã."
  else
    echo "Đã chuyển sang chứng chỉ cố định. macOS có thể yêu cầu cấp quyền một lần."
    touch "$scratch/adhoc-migration"
  fi
}
compatible_for_apply(){
  if same_identity "$1" "$2"; then return 0; fi
  [[ -f "$3/adhoc-migration" ]] && is_adhoc "$1"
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
  compatible_for_apply "$target" "$stage/new.app" "$stage" || { open -a "$target" || true; die "Signing identity changed; existing app retained."; }
  [[ "$(plist "$stage/new.app" CFBundleVersion)" -gt "$(plist "$target" CFBundleVersion)" ]] || die "Not a newer build"
  mv "$target" "$previous"
  if ! mv "$stage/new.app" "$target"; then mv "$previous" "$target"; open -a "$target" || true; die "Update rolled back"; fi
  if ! codesign --verify --deep --strict "$target" || ! open -a "$target" --args --show-window; then mv "$target" "$stage/failed.app";mv "$previous" "$target";open -a "$target" || true;die "Update rolled back"; fi
  rm -rf -- "$stage"
  echo "Updated. Settings and schedules preserved."
}
if [[ "${1:-}" == --apply ]]; then apply "$2" "$3" "$4"; exit; fi
mode="${1:---manual}"
[[ "$mode" == --prepare || "$mode" == --prepare-confirmed || "$mode" == --manual || "$mode" == --manual-allow-signature-change || "$mode" == --list ]] || die "Unknown mode"
selected="${3:-latest}"
[[ "$selected" == latest || "$selected" =~ ^[1-9][0-9]*$ ]] || die "Invalid selected build"
if [[ "$mode" == --prepare-confirmed && "$selected" == latest ]]; then die "A specific confirmed build is required.";fi
target="${2:-}"
if [[ -z "$target" ]]; then
  for p in "/Applications/$NAME" "$HOME/Applications/$NAME"; do if [[ -d "$p" ]]; then target="$p";break;fi;done
fi
[[ "$(uname -s)" == Darwin && -n "$target" ]] && valid "$target" || die "Installed Keep Screen On not found."
if [[ "$mode" == --list ]]; then
  stage="$(mktemp -d "${TMPDIR:-/tmp}/kso-list.XXXXXX")"
else
  [[ -w "$(dirname "$target")" ]] || die "Applications folder is not writable."
  [[ "$(basename "$target")" == "$NAME" ]] || die "Use installed application, not temporary preview."
  stage="$(mktemp -d "$(dirname "$target")/.kso-update.XXXXXX")"
fi
keep=0
trap 'if [[ "$keep" == 0 ]]; then rm -rf -- "$stage"; fi' EXIT
api="https://api.github.com/repos/$REPO"
if [[ "$mode" != --list ]]; then echo "KSO_PROGRESS=checking"; fi
pub=""
http="$(curl -sSL --max-time 15 -H 'Cache-Control: no-cache' "$api/git/ref/heads/macos-builds" -o "$stage/ref.json" -w '%{http_code}')" || http=000
if [[ "$http" == 200 ]]; then
  pub="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){ObjC.import("Foundation");var r=JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null)));if(r.ref!=="refs/heads/macos-builds"||r.object.type!=="commit")throw Error("Invalid update ref");return r.object.sha;}
' "$stage/ref.json")" || die "Invalid update ref"
elif [[ "$http" == 403 || "$http" == 429 || "$http" == 000 ]]; then
  # The tested-build publisher maintains a static pointer to the immutable catalog.
  # It does not require Git, an API token, or Command Line Tools on the Mac.
  if curl -fsSL --connect-timeout 8 --max-time 20 --proto '=https' --proto-redir '=https' "https://raw.githubusercontent.com/$REPO/updates/kso-verified/verified-catalog.json" -o "$stage/pointer.json"; then
    pub="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){ObjC.import("Foundation");var r=JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null)));if(r.schema!==1||!Number.isSafeInteger(r.build)||r.build<1||!/^[0-9a-f]{40}$/.test(r.publication))throw Error("Invalid catalog pointer");return r.publication;}
' "$stage/pointer.json")" || pub=""
  fi
  # Git transport is a second fallback where the tools are already installed.
  if [[ ! "$pub" =~ ^[0-9a-f]{40}$ ]] && /usr/bin/xcode-select -p >/dev/null 2>&1; then
    pub="$(GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null /usr/bin/git -c credential.helper= -c http.followRedirects=false -c http.lowSpeedLimit=1024 -c http.lowSpeedTime=15 ls-remote --exit-code --heads "https://github.com/$REPO.git" refs/heads/macos-builds | awk '$2=="refs/heads/macos-builds"{print $1}')" || pub=""
  fi
  [[ "$pub" =~ ^[0-9a-f]{40}$ ]] || die "GitHub API HTTP $http; không thể xác minh nhánh tải xuống. Giữ nguyên ứng dụng hiện tại."
elif [[ "$http" == 404 ]]; then
  if [[ "$mode" == --list ]]; then echo "[]";else echo "Chưa có bản CI macOS mới đã kiểm thử. Giữ nguyên ứng dụng hiện tại.";fi; exit 0
else
  die "GitHub API HTTP $http. Giữ nguyên ứng dụng hiện tại."
fi
[[ "$pub" =~ ^[0-9a-f]{40}$ ]] || die "Invalid build publication"
raw="https://raw.githubusercontent.com/$REPO/$pub"
# The catalog and DMGs are pinned to the same immutable publication commit.
curl -fsSL --max-time 45 --retry 2 "$raw/catalog.json" -o "$stage/catalog.json" || die "Chưa có danh sách DMG đã kiểm thử."
info="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){
  ObjC.import("Foundation");
  var r=JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null)));
  if(r.schema!==1||r.bundle!=="io.github.trisanghy.keepscreenon"||!Array.isArray(r.builds))throw Error("Invalid DMG catalog");
  var ids={};
  for(var x of r.builds){
    if(!Number.isSafeInteger(x.build)||x.build<1||ids[x.build]||!/^\d+\.\d+\.\d+$/.test(x.version)||!/^[a-f0-9]{40}$/.test(x.source)||!/^[a-f0-9]{64}$/.test(x.sha256)||x.file!=="builds/"+x.build+".dmg")throw Error("Invalid DMG entry");
    ids[x.build]=true;
  }
  r.builds.sort(function(a,b){return b.build-a.build});
  if(argv[1]==="--list")return JSON.stringify(r.builds);
  var x=argv[2]==="latest"?r.builds[0]:r.builds.find(function(b){return String(b.build)===argv[2]});
  if(!x)throw Error("Selected build unavailable");
  return [x.build,x.version,x.sha256,x.source,x.file].join("|");
}
' "$stage/catalog.json" "$mode" "$selected")"
if [[ "$mode" == --list ]]; then printf '%s\n' "$info";exit 0;fi
IFS='|' read -r expectedBuild version hash source file <<< "$info"
old="$(plist "$target" CFBundleVersion)"
[[ "$old" =~ ^[0-9]+$ && "$expectedBuild" =~ ^[0-9]+$ && "$file" == "builds/$expectedBuild.dmg" && "$hash" =~ ^[a-f0-9]{64}$ ]] || die "Invalid build metadata"
if ((expectedBuild<=old)); then echo "Đã dùng bản mới nhất ($old).";echo "KSO_UP_TO_DATE";exit 0;fi
echo "Downloading verified DMG $expectedBuild ($version)..."
echo "KSO_PROGRESS=downloading"
curl -fL --progress-bar --show-error --connect-timeout 20 --max-time 180 --retry 2 "$raw/$file" -o "$stage/update.dmg"
echo "KSO_PROGRESS=verifying"
[[ "$(shasum -a 256 "$stage/update.dmg" | awk '{print $1}')" == "$hash" ]] || die "Checksum mismatch"
hdiutil verify "$stage/update.dmg"
echo "KSO_PROGRESS=mounting"
mkdir "$stage/mount"
mounted=1
trap 'if [[ "$mounted" == 1 ]]; then hdiutil detach "$stage/mount" >/dev/null 2>&1 || { echo "Không thể tháo DMG: $stage/mount" >&2; exit 1; }; fi; if [[ "$keep" == 0 ]]; then rm -rf -- "$stage"; fi' EXIT
hdiutil attach "$stage/update.dmg" -readonly -nobrowse -mountpoint "$stage/mount" >/dev/null || { mounted=0;die "Không mở được DMG"; }
valid "$stage/mount/$NAME" || die "Invalid DMG application"
ditto "$stage/mount/$NAME" "$stage/new.app"
hdiutil detach "$stage/mount" >/dev/null
mounted=0
valid "$stage/new.app" && codesign --verify --deep --strict "$stage/new.app" || die "Invalid update"
[[ "$(plist "$stage/new.app" CFBundleShortVersionString)" == "$version" && "$(plist "$stage/new.app" CFBundleVersion)" == "$expectedBuild" ]] || die "Wrong build"
old="$(plist "$target" CFBundleVersion)";new="$(plist "$stage/new.app" CFBundleVersion)"
[[ "$old" =~ ^[0-9]+$ && "$new" =~ ^[0-9]+$ ]] || die "Invalid build number"
if ((new<=old)); then echo "Đã dùng bản mới nhất ($old).";echo "KSO_UP_TO_DATE";exit 0;fi
echo "KSO_PROGRESS=signing"
prepare_signing "$target" "$stage/new.app" "$stage" "$mode"
# Staged app is independent of the mounted image; discard the verified download.
rm -f -- "$stage/update.dmg"
[[ ! -e "$stage/update.dmg" ]] || die "Cannot remove staged DMG"
if [[ "$mode" == --prepare || "$mode" == --prepare-confirmed ]]; then
  [[ -f "$0" ]] || die "Prepare mode requires the bundled updater file."
  cp "$0" "$stage/apply.sh"
  keep=1;echo "KSO_PROGRESS=ready";echo "KSO_READY=$stage";exit 0
fi
# Quit only the installed app whose bundle path was verified above.
# Never kill unrelated copies or force terminate.
pid="$(/usr/bin/osascript -l JavaScript -e '
function run(argv){
  ObjC.import("AppKit");
  var a=$.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon"));
  var n=Number(a.count);if(n===0)return "0";
  if(n!==1)throw Error("More than one instance running; update cancelled.");
  var x=a.objectAtIndex(0);
  var expected=ObjC.unwrap($.NSURL.fileURLWithPath($(argv[0])).URLByResolvingSymlinksInPath.path);
  var actual=ObjC.unwrap(x.bundleURL.URLByResolvingSymlinksInPath.path);
  if(expected!==actual)throw Error("Running app is not the selected installed copy.");
  if(!x.terminate)throw Error("Application did not accept quit.");
  return String(x.processIdentifier);
}' "$target")"
[[ "$pid" =~ ^[0-9]+$ ]] || die "Cannot identify running app"
keep=1
apply "$target" "$stage" "$pid"
