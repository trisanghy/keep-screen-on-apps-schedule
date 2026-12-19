<p align="center"><img src="assets/icon.svg" alt="Keep Screen On logo" width="112"></p>

<h1 align="center">Keep Screen On – Apps Schedule</h1>

<p align="center"><strong>Giữ màn hình sáng khi cần, để máy tự chạy theo lịch của bạn</strong></p>

<p align="center">Windows 10/11 · Legacy Windows 7 SP1/8/8.1 (Preview) · macOS 13+ · Native Go / Swift · MIT</p>

[Tiếng Việt](README.md) · [English](docs/i18n/README.en.md) · [简体中文](docs/i18n/README.zh.md)

[![Stable v2.0.2](https://img.shields.io/badge/Stable-v2.0.2-7253c7)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE) [![Native CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml/badge.svg)](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml)

[⬇ Tải Stable mới nhất](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest) · [Tải Windows Legacy](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-legacy.1) · [Changelog](CHANGELOG.md) · [Báo lỗi](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues)

## 🌐 Languages / Ngôn ngữ

[**🇻🇳 Tiếng Việt**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/README.md) · [**🇬🇧 English**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.en.md) · [**🇨🇳 简体中文**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.zh.md)

## Cài/cập nhật bằng một lệnh

Trình cài tự đóng ứng dụng cũ, giữ lịch và cấu hình, cập nhật rồi mở bản mới. Không cài thêm công cụ. Tự tải Stable, kiểm tra SHA-256, cài, tạo shortcut Desktop và mở app. Quyền macOS xác nhận thủ công; Windows 32-bit dùng bản Legacy riêng.

**macOS — Terminal**

```bash
/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'
```

**Windows — CMD / PowerShell**

```bat
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))"
```

[Stable Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest)


## Giới thiệu

Có những lúc bạn cần máy tính tiếp tục hoạt động dù không chạm vào bàn phím hay chuột, chẳng hạn khi trình chiếu, tải dữ liệu hoặc theo dõi một tác vụ kéo dài. Keep Screen On giúp bạn giữ màn hình sáng trong những khoảng thời gian đó. Bạn cũng có thể đặt lịch mở hoặc đóng ứng dụng, đưa máy vào chế độ ngủ, tắt máy hay khởi động lại.

Từ bản **2.0.2 Stable**, ứng dụng sử dụng Go/Win32 trên Windows và SwiftUI/AppKit trên macOS, không còn đóng gói Electron, Chromium hay Node.js. Bạn không cần đăng ký tài khoản; mọi thiết lập và lịch hẹn được lưu ngay trên máy.

<p align="center"><a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="Keep Screen On 2.0.2 – dashboard macOS thực tế" width="1000"></a></p>

### Thẻ nguồn macOS — Stable 2.0.2

Tại đây, bạn có thể thiết lập riêng chế độ dùng pin hoặc cắm sạc, thời gian tắt màn hình, chế độ ngủ và lịch tắt máy. Ảnh được chụp trong quy trình CI phát hành, chưa phải kết quả kiểm thử trên máy Mac vật lý.

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-0.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-0.png" alt="Thẻ nguồn macOS — Stable 2.0.2" width="1000"></a>

[Tiếng Việt](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-0.png) · [Tiếng Anh](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-1.png) · [Tiếng Trung](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-2.png) · [Giao diện sáng](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-light.png) · [Cửa sổ nhỏ](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-compact.png)

[macOS visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-visual.json) · [Windows visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows-visual.json)


*Ảnh chụp cửa sổ native thật của Stable 2.0.2 trên GitHub Actions; không phải ảnh AI hoặc bản thiết kế.*

## Mục lục

[Tải & cài đặt](#tải-và-cài-đặt) · [Tính năng](#tính-năng) · [Ảnh giao diện](#ảnh-giao-diện-thực-tế) · [Hướng dẫn](#hướng-dẫn-sử-dụng) · [Dữ liệu & bảo mật](#dữ-liệu-và-bảo-mật) · [Kiểm thử](#kiểm-thử-và-giới-hạn) · [Build](#phát-triển-và-build)

## Tải và cài đặt

| Nền tảng | Bộ cài | Chạy trực tiếp |
|---|---|---|
| Windows 10/11 x64 (Intel / AMD) | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Setup.exe) | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.zip) |
| Windows 10/11 ARM64 | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Setup.exe) | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.zip) |
| macOS 13+ (Apple Silicon / Intel) | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.zip) |

[Toàn bộ tệp Stable 2.0.2](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/SHA256SUMS.txt) · [Tất cả phiên bản](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases)

### macOS – cài đặt bằng một lệnh

Mở Terminal, dán lệnh sau. Script tự chọn **Stable mới nhất** (không dùng Beta hay artifact CI), kiểm tra SHA-256, phiên bản và chữ ký ứng dụng, cài vào Applications rồi mở app.

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh?t=$(date +%s)" | bash'
```

Không cần Homebrew, GitHub CLI, Xcode hay tài khoản GitHub. Nếu không có quyền ghi vào /Applications, cài mới vào ~/Applications. Khi cập nhật, script giữ nguyên vị trí bản cài trước đó và yêu cầu thoát app nếu đang chạy. Không tự xóa ứng dụng khi đóng; chỉ dọn tệp tải/cài tạm. Nếu thư mục cài hiện có không cho phép ghi, dùng DMG chính thức.

**Cài thủ công:** tải Universal DMG, mở và kéo app vào Applications. Hoặc giải nén ZIP và chuyển app đến thư mục mong muốn. Universal hỗ trợ cả M1 trở lên và Intel, yêu cầu macOS 13+.

### Windows 10/11

1. Kiểm tra System type trong Settings → System → About: Intel/AMD chọn x64, thiết bị Windows on ARM chọn ARM64.
2. Chạy Setup EXE nếu muốn cài đặt và có shortcut Start Menu. Chọn Portable EXE để chạy trực tiếp.
3. Đóng cửa sổ bằng X để chạy nền. Chọn Thoát từ khay hệ thống nếu muốn dừng hẳn.

> Bộ cài Windows chưa có chữ ký nhà phát hành; macOS ký ad-hoc, chưa được Apple notarize. Hãy tải từ Release chính thức, đối chiếu SHA-256 và giữ bảo vệ hệ điều hành bật.

### Windows 7 SP1 / 8 / 8.1 / Windows 10 32-bit — Legacy

**Đã phát hành v2.0.0-legacy.1 (thử nghiệm tương thích).** Dùng Go 1.20.14 thay cho Go 1.23, giữ bộ chức năng Native, có API DPI dự phòng và chọn PowerShell đúng kiến trúc để điều khiển ứng dụng 32/64-bit. Bản Legacy không thay thế Stable.

| Kiến trúc | Cài đặt | Chạy trực tiếp | ZIP |
|---|---|---|---|
| **x86 / 32-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Setup.exe) · 1.25 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.exe) · 2.62 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.zip) · 1.21 MB |
| **x64 / 64-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Setup.exe) · 1.27 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.exe) · 2.71 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.zip) · 1.23 MB |

[Trang phát hành Legacy](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-legacy.1) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/SHA256SUMS.txt) · [CI Legacy](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382)

**Chọn đúng bản:** Windows 7 SP1, 8, 8.1 dùng x86 hoặc x64 tương ứng với System type (Control Panel → System); Windows 10 32-bit dùng x86 Legacy. Windows 10/11 x64 hoặc ARM64 ưu tiên Stable. Không hỗ trợ XP/Vista. Chức năng tự tìm ứng dụng cần PowerShell 3+ (khuyến nghị 5.1); vẫn có thể duyệt EXE thủ công. Windows cũ và Go 1.20 đã hết cập nhật bảo mật thường xuyên.

CI chạy trên Windows hiện hành, đã qua 98 bài kiểm thử giao diện/chức năng mỗi kiến trúc và cả bốn tổ hợp mở/đóng ứng dụng x86/x64. **Chưa xác minh trực tiếp trên Windows 7/8/8.1.**


**Theo dõi kiểm thử:** Stable v2.0.2 đã được phát hành; CI của main sau đó chỉ tạo artifact Preview, không tự phát hành Stable. Kiểm thử scheduler macOS và Windows x64 đã PASS; ARM64 mới được xác minh build. [CI native](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml) · [CI feature tests](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/native-feature-tests.yml).

## Tính năng

| Nhóm | Khả năng |
|---|---|
| Giữ màn hình sáng | 15, 30, 60, 120 phút; tùy chỉnh 1–10.080 phút; vô hạn; đồng hồ và thanh tiến trình. |
| Lịch ứng dụng | Mở và đóng ứng dụng đã chọn; tìm ứng dụng cài đặt hoặc đang chạy; một lần, hằng ngày, hằng tuần. |
| Tác vụ nguồn | Gửi yêu cầu Sleep, Shutdown, Restart; cảnh báo 60 giây trước giờ hẹn với tác vụ đóng/nguồn; cho phép hủy. |
| Quản lý lịch | Tìm kiếm không dấu, sắp xếp, sửa/xóa, chạy ngay, chọn nhiều lịch, thu gọn biểu mẫu. |
| Theo dõi | Nhật ký, trạng thái lịch và bộ đếm kết quả, sao chép debug. |
| Quản lý nguồn | Xem và chỉnh thời gian tắt màn hình / sleep khi dùng pin hoặc cắm sạc; kiểm tra lại giá trị. |
| Giao diện | Dark, Light, System; 5 màu nhấn; 3 ngôn ngữ; bố cục rộng tự thích ứng. |
| Tiện ích nền | Tray Windows, menu bar macOS, tùy chọn thông báo và khởi động khi đăng nhập. |
| Dữ liệu | Xuất/nhập JSON, sao lưu trước khi khôi phục, giữ lịch và cấu hình giữa các bản native. |

## Ảnh giao diện thực tế

**Stable 2.0.2 – cùng một phiên bản trên hai nền tảng.** Khi nội dung cửa sổ đạt 1180 × 710 điểm logic, ứng dụng chuyển sang bố cục rộng: thanh điều hướng dọc và các thẻ chức năng chia cột. Cửa sổ nhỏ trở lại bố cục dọc.

| Cửa sổ rộng | Windows | macOS |
|---|---|---|
| **Màn hình** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png" alt="Windows Màn hình" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="macOS Màn hình" width="480"></a> |
| **Lịch tác vụ** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png" alt="Windows Lịch tác vụ" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png" alt="macOS Lịch tác vụ" width="480"></a> |
| **Cài đặt** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png" alt="Windows Cài đặt" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png" alt="macOS Cài đặt" width="480"></a> |

<details>
<summary>Cửa sổ nhỏ · Windows / macOS</summary>

| | Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|---|
| Windows | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png" alt="Windows Màn hình" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png" alt="Windows Lịch tác vụ" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png" alt="Windows Cài đặt" width="300"></a> |
| macOS | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png" alt="macOS Màn hình" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png" alt="macOS Lịch tác vụ" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png" alt="macOS Cài đặt" width="300"></a> |

</details>

<details>
<summary>Thêm ảnh kiểm thử Windows: chọn ứng dụng, cấu hình nguồn, giao diện sáng</summary>

| Chọn ứng dụng | Cấu hình nguồn | Giao diện sáng |
|---|---|---|
| <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png" alt="Windows app picker" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png" alt="Windows power editor" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png" alt="Windows light theme" width="320"></a> |

</details>

Ảnh chụp thật được lưu kèm [Release Stable](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2). Ảnh toàn màn hình là cửa sổ rộng trong môi trường kiểm thử, không phải ảnh compositing menu bar vật lý.

### Windows Legacy — ảnh từ EXE đã phát hành

| | Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|---|
| **x86** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png" alt="Legacy 386 Màn hình" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png" alt="Legacy 386 Lịch tác vụ" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png" alt="Legacy 386 Cài đặt" width="320"></a> |
| **x64** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png" alt="Legacy amd64 Màn hình" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png" alt="Legacy amd64 Lịch tác vụ" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png" alt="Legacy amd64 Cài đặt" width="320"></a> |

Ảnh chụp trên Windows CI hiện hành, không phải ảnh Windows 7/8 thực tế.

## Hướng dẫn sử dụng

### 1. Giữ sáng màn hình

Chọn một preset hoặc nhập số phút. Bấm **Bắt đầu** để kích hoạt quyền giữ sáng native; đồng hồ đếm ngược và thanh tiến trình cập nhật theo thời gian. Bấm **Dừng** hoặc đợi hết giờ để trả quản lý màn hình về hệ điều hành. Chế độ vô hạn duy trì đến khi dừng hoặc thoát ứng dụng.

Trên Mac, nhấp trái icon menu bar để bắt đầu theo cấu hình đã lưu; nhấp lần nữa để dừng. Khi hoạt động, icon hiện thời gian còn lại hoặc ∞. Nhấp phải mở menu nhanh. Đóng cửa sổ chỉ chạy nền; Cmd+Q hoặc **Thoát** kết thúc ứng dụng.

### 2. Lập lịch mở / đóng ứng dụng

- Vào Lịch tác vụ, chọn Mở ứng dụng hoặc Đóng ứng dụng.
- Chọn app từ danh sách, tìm tên hoặc duyệt tệp thủ công.
- Chọn ngày giờ và kiểu lặp: Một lần, Hằng ngày, Hằng tuần.
- Bấm Thêm lịch. Tìm kiếm, sửa, xóa hoặc chạy ngay từ danh sách.

Ứng dụng gửi yêu cầu đóng bình thường để app đích có thể hỏi lưu tài liệu; không ép kết thúc tiến trình. Với tác vụ đóng và tác vụ nguồn, cảnh báo bắt đầu trước giờ hẹn 60 giây; đến giờ mới gửi yêu cầu thực thi. Hủy chỉ bỏ lần đang chờ. Chạy ngay tác vụ đóng/nguồn cũng có cảnh báo 60 giây.

### 3. Sleep, Shutdown và Restart

Chọn tác vụ nguồn, thời gian và kiểu lặp như với lịch ứng dụng. Hãy lưu công việc trước khi lên lịch. Tác vụ cần ứng dụng tiếp tục chạy trong phiên đăng nhập; không tự bật hoặc đánh thức máy đã ngủ/tắt. Hệ điều hành có thể yêu cầu quyền hoặc chặn thao tác. Xem nhật ký để kiểm tra kết quả yêu cầu.

### 4. Thiết lập nguồn

Tại thẻ nguồn trong tab Màn hình, chọn **Điều chỉnh** để chỉnh thời gian tắt màn hình và sleep khi dùng pin/cắm sạc. Giá trị 0 nghĩa là không bao giờ. Đọc lại và kiểm tra sau khi áp dụng; macOS có thể yêu cầu quyền quản trị. Tính năng giữ sáng tạm thời không cần sửa chính sách nguồn mặc định.

### 5. Cá nhân hóa và sao lưu

Chọn ngôn ngữ Việt/Anh/Trung, theme, màu nhấn, kích thước cửa sổ/tỷ lệ hiển thị, thông báo. Bật khởi động khi đăng nhập chỉ khi dùng bản cài cố định. Xuất cấu hình JSON để sao lưu; nhập cấu hình sẽ yêu cầu xác nhận và sao lưu dữ liệu hiện tại trước khi thay thế. Các lịch quá giờ được xử lý theo quy tắc của ứng dụng.

## Dữ liệu và bảo mật

| Hệ điều hành | Dữ liệu Native |
|---|---|
| Windows | `%APPDATA%\KeepScreenOnNative\settings.json` |
| macOS | `~/Library/Application Support/KeepScreenOnNative/settings.json` |

Không có tài khoản hoặc dịch vụ đồng bộ bắt buộc. Gỡ app không đồng nghĩa xóa cấu hình. Bản Electron đời cũ có dữ liệu riêng, không tự chuyển sang Native.

**Xác minh tệp trước khi chạy:** đối chiếu kết quả với đúng tên tệp trong [SHA256SUMS.txt](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/SHA256SUMS.txt).

Windows PowerShell:
```powershell
Get-FileHash .\Keep-Screen-On-2.0.2-amd64-Setup.exe -Algorithm SHA256
```
macOS:
```bash
shasum -a 256 ~/Downloads/Keep-Screen-On-2.0.2-mac-universal.dmg
```

Nếu Gatekeeper/SmartScreen cảnh báo, kiểm tra lại nguồn tải, hash và chữ ký. Không tắt bảo vệ toàn hệ thống. Nếu macOS chỉ báo nhà phát triển chưa xác minh, xem tùy chọn Open Anyway trong Privacy & Security sau khi tự xác minh và tin cậy nguồn; không bỏ qua cảnh báo mã độc hay chữ ký lỗi.

## Kiểm thử và giới hạn

Stable 2.0.2 đã hoàn tất [CI phát hành](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46895024855): build Mac Universal, Windows x64/ARM64, integration mở/đóng app theo lịch, kiểm thử chức năng native và harness giao diện Windows x64/macOS. [Windows integration JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows.json) · [macOS integration JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos.json).

- Kiểm thử nguồn chặn lệnh trước khi thực thi trên hệ điều hành; chưa xác minh sleep/tắt máy/restart vật lý hoặc mọi cấu hình quyền.
- Intel Mac và Windows ARM64 có binary nhưng chưa được kiểm thử runtime trên phần cứng tương ứng.
- Menu bar, đăng nhập thực tế và hành vi ngủ/đánh thức phụ thuộc macOS/Windows; cần kiểm thử thiết bị thực. [Hướng dẫn kiểm thử nguồn](docs/POWER-TESTING.md).

| Vấn đề | Xử lý |
|---|---|
| Đóng cửa sổ nhưng app còn chạy | Đây là thiết kế chạy nền. Chọn Thoát từ tray/menu bar. |
| Lịch không chạy | Kiểm tra giờ hẹn, trạng thái app, phiên đăng nhập và nhật ký; máy ngủ/tắt không tự chạy lịch. |
| App không đóng | Kiểm tra đúng app đích, quyền Automation, hộp thoại lưu dữ liệu. |
| Không áp dụng thiết lập nguồn | Kiểm tra quyền hệ thống, đọc lại giá trị; gửi debug nếu lỗi. |
| Cài đặt không thành công | Tải lại đúng kênh Stable/Legacy, kiểm tra hash; thoát bản đang chạy trước khi cập nhật. |
| Cần báo lỗi | Mở tab Lịch tác vụ → Sao chép debug; bỏ đường dẫn/tên riêng tư trước khi gửi issue. |

### Kiểm thử Legacy v2.0.0-legacy.1

[CI phát hành Legacy](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382) đã PASS: Go 1.20.14, x86/x64, kiểm tra PowerShell đúng kiến trúc, cài đặt Setup và hash EXE, 196 lượt kiểm thử giao diện/chức năng đạt (98 mỗi kiến trúc), không có FAIL trong bộ kiểm thử. Bốn tổ hợp scheduler chạy ứng dụng thật:

| Keep Screen On | Ứng dụng đích | Báo cáo CI |
|---|---|---|
| x86 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-386-integration.json) |
| x86 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-amd64-integration.json) |
| x64 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-386-integration.json) |
| x64 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-amd64-integration.json) |

| Kiểm thử Legacy | Báo cáo |
|---|---|
| x86 · 98/98 đạt | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-visual.json) |
| x64 · 98/98 đạt | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-visual.json) |

Các nhóm chưa kiểm thử trực tiếp: ngủ/tắt/khởi động lại vật lý (CI chặn lệnh trước thực thi), thời điểm màn hình thực sự tắt, đăng nhập sau reboot, hộp thoại chọn tệp/menu tray vật lý và hộp thoại thông báo lỗi. Windows 7/8/8.1 vẫn cần chạy trên máy/VM thực tế.

## Phát triển và build

| Thành phần | Công nghệ |
|---|---|
| Windows Stable | Go 1.23+, Win32/GDI, SetThreadExecutionState, API power plan; NSIS cho Setup. |
| Windows Legacy | Go 1.20.14, x86/x64; bản sao build riêng, API DPI/PowerShell dự phòng. |
| macOS | Swift 5 language mode, SwiftUI/AppKit, IOKit, Universal arm64/x86_64. |

Windows: chạy `go test` trong `apps/windows`. CI tạo resource icon và build portable/installer cho hai kiến trúc. Legacy: xem `docs/legacy/prepare.py` và `.github/workflows/windows-legacy.yml`. macOS: Xcode Command Line Tools, Python với Pillow/CairoSVG để tạo icon (`python scripts/icons.py`), rồi `bash scripts/build-mac.sh`. [Workflow](.github/workflows/release.yml) · [Mã nguồn Windows](apps/windows) · [Mã nguồn Mac](apps/macos).

Dự án phát hành theo [MIT License](LICENSE). Xem [Changelog](CHANGELOG.md), [Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) và [Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues). Lịch sử Electron: [v1.0.0-beta.1](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v1.0.0-beta.1).

## Cài đặt Stable mới nhất — macOS / Windows

Chỉ cài bản phát hành Stable công khai; không chọn Lab, Preview hoặc artifact CI. Các trình cài kiểm tra SHA-256 trước khi thay thế ứng dụng. Trình cài tự đóng ứng dụng cũ, giữ lịch và cấu hình, cập nhật rồi mở bản mới.

**macOS · Apple Silicon / Intel**

```bash
/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'
```

**Windows · x64 / ARM64 (CMD / PowerShell)**

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))"
```

[GitHub Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases)

## Hệ sinh thái Trisanghy

- [Open Media Player](https://github.com/trisanghy/open-media-player) — Trình phát nhạc và quản lý thư viện
- [Open IPTV Pro](https://github.com/trisanghy/open-iptv-pro) — Xem truyền hình trực tuyến
- [Keep Screen On](https://github.com/trisanghy/keep-screen-on-apps-schedule) — Quản lý màn hình và lịch trình
- [UE BOOM Control](https://github.com/trisanghy/ue-boom-control) — Quản lý và điều khiển loa
- [Open Clipboard Pro](https://github.com/trisanghy/open-clipboard-pro) — Lịch sử và đồng bộ clipboard

[Danh mục lệnh cài Stable dùng chung](https://github.com/trisanghy/open-clipboard-pro/blob/main/docs/ecosystem-credits.json)
