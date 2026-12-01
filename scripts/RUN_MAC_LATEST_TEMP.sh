#!/bin/bash
# Run the newest published macOS release once; remove only the temporary copy.
set -Eeuo pipefail
REPO="trisanghy/keep-screen-on-apps-schedule"
[[ "$(uname -s)" == Darwin ]] || { echo "Yêu cầu macOS." >&2; exit 1; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/kso-mac-once.XXXXXX")"
cleanup() {
  if [[ "$TMP" == */kso-mac-once.* && -d "$TMP" && ! -L "$TMP" ]]; then
    rm -rf -- "$TMP"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
echo "Đang tìm phiên bản macOS mới nhất..."
INFO=""
for PAGE in 1 2 3; do
  curl -fsSL --retry 2 -H 'Accept: application/vnd.github+json' -H 'User-Agent: KeepScreenOn-Mac-RunOnce' \
    "https://api.github.com/repos/$REPO/releases?per_page=100&page=$PAGE" -o "$TMP/releases.json"
  INFO="$(/usr/bin/osascript -l JavaScript -e '
function run(argv) {
  ObjC.import("Foundation");
  var data=$.NSString.stringWithContentsOfFileEncodingError($(argv[0]),4,null);
  if (!data) throw new Error("Cannot read releases");
  var rs=JSON.parse(ObjC.unwrap(data));
  for(var i=0;i<rs.length;i++){
    var r=rs[i];
    if(r.draft || !/^v[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9.]+)?$/.test(r.tag_name))continue;
    var name="Keep-Screen-On-"+r.tag_name.substring(1)+"-mac-universal.zip";
    var a=(r.assets||[]).filter(function(x){return x.name===name && x.size>0;})[0];
    var s=(r.assets||[]).filter(function(x){return x.name==="SHA256SUMS.txt";})[0];
    if(a&&s)return [r.tag_name,name,a.browser_download_url,s.browser_download_url].join("|");
  }
  return "";
}' "$TMP/releases.json")"
  [[ -n "$INFO" ]] && break
done
[[ -n "$INFO" ]] || { echo "Không tìm thấy bản macOS đã phát hành kèm SHA-256." >&2; exit 1; }
IFS='|' read -r TAG ZIP URL SUMS <<< "$INFO"
BASE="https://github.com/$REPO/releases/download/$TAG"
[[ "$ZIP" == "Keep-Screen-On-${TAG#v}-mac-universal.zip" && "$URL" == "$BASE/$ZIP" && "$SUMS" == "$BASE/SHA256SUMS.txt" ]] || { echo "Release không hợp lệ." >&2; exit 1; }
echo "Đang tải $TAG ..."
curl -fLsS --retry 3 "$URL" -o "$TMP/$ZIP"
curl -fLsS --retry 3 "$SUMS" -o "$TMP/SHA256SUMS.txt"
EXPECTED="$(awk -v f="$ZIP" '$2==f {print $1; exit}' "$TMP/SHA256SUMS.txt")"
[[ "$EXPECTED" =~ ^[a-fA-F0-9]{64}$ ]] || { echo "Thiếu SHA-256 hợp lệ." >&2; exit 1; }
ACTUAL="$(shasum -a 256 "$TMP/$ZIP" | awk '{print $1}')"
[[ "$ACTUAL" == "$EXPECTED" ]] || { echo "SHA-256 không khớp; từ chối chạy." >&2; exit 1; }
mkdir "$TMP/app"
ditto -x -k "$TMP/$ZIP" "$TMP/app"
APP="$TMP/app/Keep Screen On - Apps Schedule.app"
[[ -x "$APP/Contents/MacOS/KeepScreenOn" ]] || { echo "Thiếu ứng dụng hợp lệ." >&2; exit 1; }
codesign --verify --deep --strict "$APP"
echo "Đã xác minh $TAG. Nhấn Cmd+Q hoặc chọn Thoát để tự dọn tệp tạm."
open -n -W -a "$APP"
echo "Đã thoát. Đang dọn bản tạm; giữ nguyên cấu hình và lịch tác vụ."
