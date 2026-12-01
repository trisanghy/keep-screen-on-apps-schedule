#!/bin/bash
# Select newest verified macOS build, including artifacts before GitHub Release.
set -Eeuo pipefail
REPO="trisanghy/keep-screen-on-apps-schedule"
RAW="https://raw.githubusercontent.com/$REPO"
[[ "$(uname -s)" == Darwin ]] || { echo "Yêu cầu macOS." >&2; exit 1; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/kso-mac-once.XXXXXX")"
cleanup() {
  if [[ "$TMP" == */kso-mac-once.* && -d "$TMP" && ! -L "$TMP" ]]; then rm -rf -- "$TMP"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
die(){ echo "$*" >&2; exit 1; }
NONCE="$(date +%s)-$$"
api(){
  curl -fsSL --retry 2 -H 'Accept: application/vnd.github+json' -H 'User-Agent: KeepScreenOn-Mac-RunOnce' -H 'Cache-Control: no-cache' -H 'Pragma: no-cache' "https://api.github.com/repos/$REPO/$1" -o "$2"
}
cat > "$TMP/select.js" <<'JXA'
function run(argv){
  ObjC.import("Foundation");
  var data=$.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null);
  if(!data)throw new Error("Cannot read API response");
  var d=JSON.parse(ObjC.unwrap(data)), mode=argv[1], repo=argv[2];
  if(mode==="release"){
    if(!Array.isArray(d))throw new Error("Invalid release list");
    d.sort(function(a,b){
      function version(r){var m=String(r.tag_name).match(/^v(\d+)\.(\d+)\.(\d+)(?:-beta\.(\d+))?$/);return m?[+m[1],+m[2],+m[3],m[4]?+m[4]:999999999]:[-1,-1,-1,-1];}
      var x=version(a),y=version(b);
      for(var i=0;i<4;i++)if(x[i]!==y[i])return y[i]-x[i];
      return String(b.published_at||"").localeCompare(String(a.published_at||""));
    });
    for(var i=0;i<d.length;i++){
      var r=d[i];
      if(r.draft||!/^v\d+\.\d+\.\d+(?:-beta\.\d+)?$/.test(r.tag_name||""))continue;
      var name="Keep-Screen-On-"+r.tag_name.substring(1)+"-mac-universal.zip";
      var a=(r.assets||[]).filter(function(x){return x.name===name&&x.size>0;})[0];
      var s=(r.assets||[]).filter(function(x){return x.name==="SHA256SUMS.txt";})[0];
      if(a&&s)return [r.tag_name,name,a.browser_download_url,s.browser_download_url].join("|");
    }
    return "";
  }
  if(mode==="runs"){
    if(!Array.isArray(d.workflow_runs))throw new Error("Invalid Actions list");
    return d.workflow_runs.filter(function(r){
      return r.name==="Native builds and beta release"&&r.head_branch==="main"&&
      (r.event==="push"||r.event==="workflow_dispatch")&&
      (!r.head_repository||r.head_repository.full_name===repo)&&/^[a-f0-9]{40}$/.test(r.head_sha);
    }).sort(function(a,b){return b.run_number-a.run_number;}).map(function(r){return [r.id,r.head_sha].join("|");}).join("\n");
  }
  if(mode==="artifact"){
    if(!Array.isArray(d.artifacts))throw new Error("Invalid artifact list");
    var a=d.artifacts.filter(function(x){return x.name==="macos-universal"&&!x.expired&&x.size_in_bytes>0;})[0];
    return a?String(a.id):"";
  }
  throw new Error("Unknown query");
}
JXA
select_json(){ /usr/bin/osascript -l JavaScript "$TMP/select.js" "$1" "$2" "$REPO"; }
echo "Launcher 3: tìm bản macOS mới nhất, kể cả chưa Release..."
api "releases?per_page=100&fresh=$NONCE" "$TMP/releases.json"
INFO="$(select_json "$TMP/releases.json" release)"
TAG=""; RELEASE_BUILD=0; ZIP=""; URL=""; SUMS=""
if [[ -n "$INFO" ]]; then
  IFS='|' read -r TAG ZIP URL SUMS <<< "$INFO"
  BASE="https://github.com/$REPO/releases/download/$TAG"
  [[ "$ZIP" == "Keep-Screen-On-${TAG#v}-mac-universal.zip" && "$URL" == "$BASE/$ZIP" && "$SUMS" == "$BASE/SHA256SUMS.txt" ]] || die "Release không hợp lệ."
  if [[ "$TAG" =~ -beta\.([0-9]+)$ ]]; then
    RELEASE_BUILD="${BASH_REMATCH[1]}"
  else
    curl -fsSL --retry 2 "$RAW/$TAG/apps/macos/Info.plist" -o "$TMP/release.plist"
    RELEASE_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$TMP/release.plist")"
  fi
fi
[[ "$RELEASE_BUILD" =~ ^[0-9]+$ ]] || die "Không xác định được số build của Release."
# The macos-universal artifact is uploaded only after macOS tests in the native workflow.
# Inspect runs even if Windows is still running or the Release step failed.
api "actions/runs?branch=main&per_page=50&fresh=$NONCE" "$TMP/runs.json"
select_json "$TMP/runs.json" runs > "$TMP/runs.txt"
RUN_ID=""; ART_ID=""; CI_SHA=""; CI_BUILD=0
while IFS='|' read -r rid sha; do
  [[ "$rid" =~ ^[0-9]+$ && "$sha" =~ ^[a-f0-9]{40}$ ]] || continue
  api "actions/runs/$rid/artifacts?per_page=100&fresh=$NONCE" "$TMP/artifacts.json"
  aid="$(select_json "$TMP/artifacts.json" artifact)"
  [[ "$aid" =~ ^[0-9]+$ ]] || continue
  curl -fsSL --retry 2 "$RAW/$sha/apps/macos/Info.plist" -o "$TMP/ci.plist"
  b="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$TMP/ci.plist")"
  [[ "$b" =~ ^[0-9]+$ ]] || die "Artifact có số build không hợp lệ."
  RUN_ID="$rid"; ART_ID="$aid"; CI_SHA="$sha"; CI_BUILD="$b"
  break
done < "$TMP/runs.txt"
download_release(){
  [[ -n "$TAG" ]] || die "Không có Release để tải."
  echo "Tải Release $TAG..."
  curl -fLsS --retry 3 "$URL" -o "$TMP/$ZIP"
  curl -fLsS --retry 3 "$SUMS" -o "$TMP/SHA256SUMS.txt"
  local expected actual
  expected="$(awk -v f="$ZIP" '$2==f {print $1; exit}' "$TMP/SHA256SUMS.txt")"
  [[ "$expected" =~ ^[a-fA-F0-9]{64}$ ]] || die "Thiếu SHA-256 hợp lệ."
  actual="$(shasum -a 256 "$TMP/$ZIP" | awk '{print $1}')"
  [[ "$actual" == "$expected" ]] || die "SHA-256 không khớp."
  ditto -x -k "$TMP/$ZIP" "$TMP/app"
}
mkdir "$TMP/app"
APP="$TMP/app/Keep Screen On - Apps Schedule.app"
EXPECTED_BUILD="$RELEASE_BUILD"
if (( CI_BUILD > RELEASE_BUILD )); then
  EXPECTED_BUILD="$CI_BUILD"
  echo "Có build $CI_BUILD từ Actions (run $RUN_ID), mới hơn Release $RELEASE_BUILD."
  mkdir "$TMP/ci"
  if command -v gh >/dev/null 2>&1 && gh run download "$RUN_ID" -R "$REPO" -n macos-universal -D "$TMP/ci"; then
    CI_ZIP="$(find "$TMP/ci" -type f -name "Keep-Screen-On-*-mac-universal.zip" -print -quit)"
    [[ -n "$CI_ZIP" ]] || die "Artifact thiếu ZIP macOS."
    ditto -x -k "$CI_ZIP" "$TMP/app"
    echo "Nguồn: artifact CI đã kiểm thử."
  else
    # Public GitHub artifact downloads require authentication. Compile the exact
    # tested commit locally instead of silently launching an older Release.
    echo "Không tải được artifact qua gh; thử build đúng commit $CI_SHA trên Mac."
    xcrun --find swiftc >/dev/null 2>&1 || die "Cần GitHub CLI đã đăng nhập (gh auth login), hoặc Xcode Command Line Tools (xcode-select --install). Không chạy bản cũ."
    [[ -n "$TAG" ]] || die "Không có Release làm nguồn icon; hãy đăng nhập gh để tải artifact."
    download_release
    codesign --verify --deep --strict "$APP"
    curl -fsSL --retry 2 "https://codeload.github.com/$REPO/zip/$CI_SHA" -o "$TMP/source.zip"
    ditto -x -k "$TMP/source.zip" "$TMP/source"
    SRC="$TMP/source/keep-screen-on-apps-schedule-$CI_SHA"
    [[ -f "$SRC/apps/macos/main.swift" && -f "$SRC/apps/macos/Info.plist" ]] || die "Thiếu mã nguồn."
    cp "$SRC/apps/macos/Info.plist" "$APP/Contents/Info.plist"
    cp "$SRC/LICENSE" "$APP/Contents/Resources/LICENSE"
    # Reuse the verified Release icon only if its source SVG matches the CI commit.
    curl -fsSL --retry 2 "$RAW/$TAG/assets/icon.svg" -o "$TMP/release-icon.svg"
    cmp -s "$TMP/release-icon.svg" "$SRC/assets/icon.svg" || die "Icon nguồn đã thay đổi; dùng gh để tải đúng artifact."
    mkdir -p "$TMP/module-cache"
    xcrun swiftc -swift-version 5 -O -module-cache-path "$TMP/module-cache" -target "$(uname -m)-apple-macos13.0" "$SRC/apps/macos/main.swift" -o "$APP/Contents/MacOS/KeepScreenOn"
    codesign --force --sign - "$APP"
    echo "Nguồn: build cục bộ đúng commit CI, kiến trúc $(uname -m)."
  fi
else
  download_release
  if [[ -n "$RUN_ID" ]]; then echo "Release đã có build mới nhất ($RELEASE_BUILD)."; else echo "Không tìm thấy artifact mới trong 50 lượt chạy gần nhất."; fi
fi
[[ -x "$APP/Contents/MacOS/KeepScreenOn" ]] || die "Thiếu ứng dụng hợp lệ."
codesign --verify --deep --strict "$APP"
BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
[[ "$BUILD" == "$EXPECTED_BUILD" ]] || die "Sai phiên bản: cần $EXPECTED_BUILD nhưng bundle là $BUILD."
RUNNING="$(/usr/bin/osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSRunningApplication.runningApplicationsWithBundleIdentifier($("io.github.trisanghy.keepscreenon")).count' 2>/dev/null || true)"
if [[ "$RUNNING" =~ ^[0-9]+$ ]] && (( RUNNING > 0 )); then die "Keep Screen On đang chạy. Thoát app cũ bằng Cmd+Q rồi chạy lại."; fi
echo "Phiên bản trong bundle: $BUILD"
echo "Nhấn Cmd+Q hoặc chọn Thoát để tự dọn tệp tạm."
open -n -W -a "$APP"
echo "Đã thoát. Giữ nguyên cấu hình và lịch tác vụ."
