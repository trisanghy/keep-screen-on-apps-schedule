# Keep Screen On – Apps Schedule

[Tiếng Việt](README.md) · [English](docs/i18n/README.en.md) · [简体中文](docs/i18n/README.zh.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE) [![Native build](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml/badge.svg)](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml)

<p align="center"><img src="assets/icon.svg" alt="Keep Screen On" width="120"></p>

**Giữ màn hình sáng, lên lịch ứng dụng và quản lý nguồn trên Windows 11 và macOS 13+.** Native Go/Win32 và SwiftUI/AppKit, không Electron/Chromium, không cần tài khoản. Cấu hình lưu cục bộ.

## Tải và cài đặt

[Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues)

Chọn bản Stable mới nhất đã xuất hiện trên [Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest). Nếu chưa có Stable, xem [tất cả bản thử nghiệm](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases). Không dùng link bộ cài chưa được phát hành.

| Nền tảng | Tệp |
|---|---|
| Windows Intel/AMD x64 | amd64-Setup.exe hoặc amd64-Portable.exe |
| Windows ARM64 | arm64-Setup.exe hoặc arm64-Portable.exe |
| macOS Apple Silicon / Intel | mac-universal.dmg hoặc mac-universal.zip |

Kiểm tra SHA256SUMS.txt của chính Release. Windows có thể cảnh báo SmartScreen; Mac ký ad-hoc, chưa notarize. Không tắt cơ chế bảo vệ toàn hệ thống. Chỉ mở tệp đã xác minh từ dự án.

### Chạy nhanh Mac, tự dọn file tạm

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/RUN_MAC_LATEST_TEMP.sh?t=$(date +%s)" | bash'
```

Launcher chọn bản Mac mới nhất có sẵn (kể cả artifact CI đã kiểm thử, nếu mới hơn Release). Artifact cần GitHub CLI đã đăng nhập; nếu không có, launcher có thể build đúng commit với Xcode Command Line Tools. Khi thoát hoàn toàn bằng Cmd+Q hoặc menu Thoát, bản tạm được dọn; dữ liệu giữ nguyên. Nút X chỉ ẩn cửa sổ để chạy nền.

## Tính năng

- Giữ sáng 15/30/60/120 phút, tùy chỉnh 1–10.080 phút hoặc vô hạn; đồng hồ và tiến trình.
- Lịch mở/đóng ứng dụng, Sleep, Shutdown, Restart; một lần, hằng ngày, hằng tuần. Tác vụ đóng ứng dụng và nguồn cảnh báo từ 60 giây trước giờ hẹn, thực thi vào giờ hẹn; hủy chỉ bỏ lần đang chờ. Chạy ngay tác vụ đóng/nguồn có cảnh báo 60 giây.
- Tìm kiếm, sắp xếp, chọn nhiều lịch, sửa/xóa, chạy ngay, chọn ứng dụng đã cài/đang chạy, nhật ký, thống kê, sao chép debug.
- Xem/chỉnh thời gian tắt màn hình và sleep theo pin/sạc bằng API hệ thống; đọc lại giá trị sau khi áp dụng. macOS có thể yêu cầu quyền quản trị.
- Giao diện tối/sáng/theo hệ thống, 5 màu nhấn, 3 ngôn ngữ, tùy chỉnh tỷ lệ Windows hoặc kích thước cửa sổ Mac, thông báo tùy chọn và khởi động khi đăng nhập.
- Sao lưu/khôi phục JSON; sao lưu cấu hình hiện tại trước khi nhập và bỏ lịch quá giờ. Bản Native dùng dữ liệu riêng, không tự nhập lịch Electron đời cũ.
- Cửa sổ rộng từ 1180 × 710 điểm logic: điều hướng dọc, đồng hồ/điều khiển, lịch/trạng thái/nhật ký và cài đặt chia cột. Cửa sổ nhỏ giữ bố cục dọc.

## Hướng dẫn sử dụng

**Màn hình:** chọn preset hoặc nhập phút, bấm Bắt đầu. Bấm Dừng để trả quyền quản lý màn hình về hệ điều hành. Trên Mac, chuột trái vào biểu tượng menu bar bật/tắt giữ sáng theo cấu hình hiện tại; khi chạy hiện thời gian còn lại hoặc ∞. Chuột phải mở menu nhanh. Windows dùng khay hệ thống.

**Lịch tác vụ:** chọn hành động, chọn ứng dụng nếu cần, ngày giờ và kiểu lặp; bấm Thêm lịch. Dùng tìm kiếm, sắp xếp hoặc chọn nhiều để quản lý. Nhật ký ghi kết quả gửi yêu cầu, không bảo đảm hệ điều hành thực hiện thành công mọi tác vụ nguồn. Cần để app chạy trong phiên đăng nhập; lịch không tự đánh thức máy đang ngủ/tắt.

**Cài đặt:** đổi ngôn ngữ, theme, màu nhấn, khởi động khi đăng nhập, thông báo và xuất/nhập JSON. Dữ liệu: Windows `%APPDATA%/KeepScreenOnNative/settings.json`; macOS `~/Library/Application Support/KeepScreenOnNative/settings.json`. Chỉ chọn khởi động khi đăng nhập cho bản cài đặt cố định, không phải app chạy tạm.

## Ảnh thực tế và kiểm thử

Ảnh cửa sổ native và báo cáo integration đi kèm từng [Release](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases); ảnh cửa sổ rộng Mac được tạo từ harness chạy thật trên CI. Không sử dụng ảnh Electron cũ làm ảnh bản Native.

Stable chỉ phát hành khi build, kiểm thử mở/đóng ứng dụng theo lịch, kiểm thử chức năng native và harness giao diện Windows x64/macOS thành công. Các lệnh nguồn được chặn trước thực thi OS trong CI; chưa xác minh sleep/shutdown/restart vật lý, đăng nhập thật, thao tác chuột menu bar hay mọi tổ hợp thiết bị. Windows ARM64 và Intel Mac được build nhưng không đồng nghĩa đã kiểm thử runtime trên phần cứng tương ứng. [Kiểm thử nguồn](docs/POWER-TESTING.md).

## Build từ mã nguồn

Windows: Go 1.23+, `cd apps/windows && go test`, build bằng Go/Win32; NSIS tạo Setup. Mac: Xcode Command Line Tools, tạo icon bằng `scripts/icons.py` (Pillow, CairoSVG), chạy `bash scripts/build-mac.sh` để tạo Universal DMG/ZIP. [Workflow](.github/workflows/release.yml).

Lịch sử Electron: [v1.0.0-beta.1](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v1.0.0-beta.1). Giấy phép [MIT](LICENSE).
