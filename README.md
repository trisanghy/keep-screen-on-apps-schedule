# Keep Screen On – Apps Schedule

**🌐 Ngôn ngữ / Languages / 语言**

[Tiếng Việt](README.md) · [English](docs/i18n/README.en.md) · [简体中文](docs/i18n/README.zh.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

[![Native build](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml/badge.svg)](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml) · [Native beta – trạng thái phát hành](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases)

**Giữ màn hình sáng khi cần. Tự động mở, đóng ứng dụng và quản lý thời gian hoạt động của máy tính.**

Keep Screen On – Apps Schedule là tiện ích dành cho Windows 11 và macOS, có giao diện tím lấy cảm hứng từ Open IPTV Pro. Ứng dụng chạy nền, không yêu cầu tài khoản và lưu lịch cục bộ trên thiết bị.

<p align="center"><img src="assets/icon.svg" alt="Biểu tượng native Keep Screen On" width="140"></p>

## Native 2.0.0-beta.5 – đồng bộ Windows và macOS

Windows dùng bố cục, gradient tím, điều hướng icon, các preset, năm nút tác vụ, thẻ cài đặt và chỉnh sửa lịch tương ứng macOS. Vẫn dùng Win32/GDI native. [Build và kiểm thử](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions).

## Native 2.0.0-beta.4 – giao diện macOS mới

Thiết kế SwiftUI native theo concept tím: điều hướng có icon, gradient, đồng hồ lớn, nút thời gian, thẻ lịch, chọn ứng dụng, menu chỉnh sửa/xóa lịch, cài đặt nhóm và công tắc. Giữ nguyên dữ liệu Native, IOKit và scheduler. Ảnh thực tế và bộ cài mới chỉ công bố khi CI hoàn tất. [Actions](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions).

## Native 2.0.0-beta.3 – cập nhật giao diện Windows

Lịch tác vụ và Cài đặt dùng ô chọn dạng nút bo góc, mũi tên vẽ riêng, ô ngày giờ viền tím nhẹ, danh sách có thẻ và trạng thái trống, công tắc khởi động khi đăng nhập. Menu xổ xuống dùng menu hệ thống, không thêm Electron hay WebView. [Theo dõi build](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions); ảnh và bộ cài beta.3 chỉ công bố khi CI thành công.

## Native 2.0.0-beta.2 – đã phát hành

[**Tải beta.2**](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-beta.2) · [Windows x64 Portable](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/Keep-Screen-On-2.0.0-beta.2-amd64-Portable.exe) · [Windows x64 Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/Keep-Screen-On-2.0.0-beta.2-amd64-Setup.exe) · [Mac Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/Keep-Screen-On-2.0.0-beta.2-mac-universal.dmg) · [Mac ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/Keep-Screen-On-2.0.0-beta.2-mac-universal.zip)

| Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|
| ![Windows](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/win32-screen.png) | ![Windows schedule](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/win32-schedule.png) | ![Windows settings](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/win32-settings.png) |
| ![macOS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/macos-screen.png) | ![macOS schedule](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/macos-schedule.png) | ![macOS settings](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/macos-settings.png) |

**Integration beta.2 PASS:** [Windows JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/windows.json) · [macOS JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.2/macos.json) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46376637138). Độ trễ mở 0,225 s / 0,933 s, đóng 61,257 s / 60,933 s tính từ lịch (gồm 60 s cảnh báo). Đã xác minh tiến trình thực sự thoát.

**Kiểm thử chức năng mở rộng: PASS trên Windows và macOS.** [Báo cáo chi tiết](docs/TEST-RESULTS-2.0.0-beta.2.md) · [Log CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46378631217). Đã xác minh API giữ sáng, bộ đếm, lịch lặp, cảnh báo/hủy và định tuyến Sleep/Shutdown/Restart. Lệnh nguồn được chặn trước thực thi OS, chưa xác minh máy thật ngủ/tắt/reboot. [Hướng dẫn kiểm thử nguồn thật](docs/POWER-TESTING.md).

## Native 2.0.0-beta.2 – giao diện Windows mới

Đã thiết kế lại giao diện Windows bằng Win32/GDI: nút bo góc vẽ riêng, tab tím có trạng thái chọn, đồng hồ lớn căn giữa, thẻ trạng thái, thanh tiến trình và màu tối/sáng đồng nhất hơn. Không thêm Electron hay WebView. CI build và chạy lại bài kiểm thử mở/đóng app trước khi phát hành. [Trạng thái build](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases).

### Kết quả đã xác minh v2.0.0-beta.1

Windows x64 và macOS đều PASS integration test thực tế: mở ứng dụng đúng giờ, giữ tiến trình trong cảnh báo 60 giây, đóng bình thường, xác minh thoát, nhật ký và xóa lịch một lần. [Log gốc](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46375280272). Chưa kiểm thử Sleep/Shutdown/Restart trên thiết bị vật lý.

## Bản Native đã phát hành (beta.1)

[**v2.0.0-beta.1**](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-beta.1) — CI build thành công cả Windows amd64/arm64 và macOS Universal.

| Nền tảng | Cài đặt | Portable |
|---|---|---|
| Windows x64 | [Setup EXE – 1,08 MB](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-amd64-Setup.exe) | [EXE – 2,28 MB](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-amd64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-amd64-Portable.zip) |
| Windows ARM64 | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-arm64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-arm64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-arm64-Portable.zip) |
| macOS 13+ | [Universal DMG – 706 KB](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-mac-universal.dmg) | [Universal ZIP – 438 KB](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/Keep-Screen-On-2.0.0-beta.1-mac-universal.zip) |

[SHA256SUMS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/SHA256SUMS.txt) · [Mã nguồn](https://github.com/trisanghy/keep-screen-on-apps-schedule/archive/refs/tags/v2.0.0-beta.1.zip) · [Build thực tế](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46345895626)

### Ảnh Native thực tế

| Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|
| [![Windows screen](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-screen.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-screen.png) | [![Windows schedule](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-schedule.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-schedule.png) | [![Windows settings](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-settings.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/win32-settings.png) |
| [![Mac screen](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-screen.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-screen.png) | [![Mac schedule](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-schedule.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-schedule.png) | [![Mac settings](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-settings.png)](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-beta.1/macos-settings.png) |

Ảnh chụp cửa sổ Native trên CI, không phải mockup. Chưa xác minh ảnh tray/menu bar vật lý.

### Kiểm thử hẹn giờ mở và đóng app

[**Integration test trên binary phát hành**](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/schedule-integration.yml). Test dùng ứng dụng fixture riêng, tạo lịch một lần bằng cấu hình cục bộ trên runner sạch, chạy scheduler thật, ghi dấu thời gian lúc mở và lúc nhận yêu cầu đóng bình thường, xác minh tiến trình đã thoát và nhật ký. Thời điểm đóng bao gồm 60 giây cảnh báo. Không thử shutdown/restart/sleep. Test không thao tác chọn app bằng UI; không thay thế kiểm thử thiết bị vật lý.

## Native v2.0.0-beta.1

**Đã chuyển mã nguồn chính sang Go/Win32 (Windows) và SwiftUI/AppKit (macOS).** Không còn Electron, Node.js hoặc Chromium đi kèm. Windows dùng SetThreadExecutionState, macOS dùng IOKit; giữ màn hình sáng, nhập phút, hẹn lịch app và nguồn, tray/menu bar, ba ngôn ngữ và ba theme. macOS yêu cầu 13 trở lên. Giao diện native hai hệ điều hành khác nhau ở điều khiển hệ thống. Bộ cài và ảnh native đã phát hành; chưa kiểm thử thiết bị vật lý.

[**Tải native khi đã xuất hiện trong Releases**](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [Mã nguồn Windows](apps/windows) · [Mã nguồn macOS](apps/macos) · [Bản Electron cũ v1.0.0-beta.1](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v1.0.0-beta.1)

> Các hướng dẫn có ảnh và liên kết v1.0.0-beta.1 bên dưới là tài liệu lịch sử của Electron, **không phải ảnh native**. Bản native dùng ô ngày giờ dạng YYYY-MM-DD HH:MM trên Windows và DatePicker trên Mac; thao tác còn lại tương tự. Native có thư mục cấu hình mới, chưa tự chuyển lịch Electron. Tạo lại lịch nếu cần.

> Ảnh trong README được chụp từ cửa sổ Electron đang chạy trên GitHub Actions Windows x64 và macOS, tại bản 1.0.0-beta.1. Không phải ảnh AI, không phải mockup. Chưa có ảnh khay hệ thống trên máy vật lý.

## Mục lục

[1. Tải và cài đặt](#1-tải-và-cài-đặt) · [2. Tính năng](#2-tính-năng) · [3. Hướng dẫn chi tiết](#3-hướng-dẫn-chi-tiết) · [4. Thư viện ảnh](#4-thư-viện-ảnh) · [5. Giới hạn và xử lý lỗi](#5-giới-hạn-và-xử-lý-lỗi) · [6. Mã nguồn và build](#6-mã-nguồn-và-build) · [7. Giấy phép](#7-giấy-phép-mã-nguồn-mở)

## 1. Tải và cài đặt bản Electron cũ (lịch sử)

**Bản thử nghiệm hiện có:** [v1.0.0-beta.1](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v1.0.0-beta.1). GitHub Actions đã build và tạo đủ bộ cài Windows x64, Windows ARM64, macOS Universal; kiểm thử logic lịch đã thành công. Chưa công bố Stable.

| Hệ điều hành | Cài đặt | Portable |
|---|---|---|
| Windows 11 Intel / AMD (x64) | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-x64-Setup.exe) | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-x64-Portable.exe) |
| Windows 11 ARM64 | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-arm64-Setup.exe) | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-arm64-Portable.exe) |
| macOS Apple Silicon (M1 trở lên) và Intel | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-mac-universal.zip) |

[SHA256SUMS.txt](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/SHA256SUMS.txt) · [Source ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/archive/refs/tags/v1.0.0-beta.1.zip) · [Tất cả Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [Changelog](CHANGELOG.md)

### Windows 11

1. Vào **Settings → System → About → System type** để xác định x64 hay ARM64. Máy Intel/AMD thông thường dùng x64.
2. Chọn Setup EXE nếu muốn cài ứng dụng, mở bộ cài và làm theo hướng dẫn. Chọn Portable EXE nếu muốn chạy trực tiếp không cần cài.
3. Mở ứng dụng; giao diện mặc định có ba tab **Màn hình**, **Lịch tác vụ**, **Cài đặt**.
4. Khi đóng cửa sổ bằng nút X, ứng dụng tiếp tục chạy ở khay hệ thống cạnh đồng hồ. Nếu biểu tượng bị ẩn, mở mũi tên ở góc phải Taskbar hoặc vào **Settings → Personalization → Taskbar** và bật hiển thị biểu tượng.

### macOS

1. Tải DMG Universal, phù hợp cả Apple Silicon và Intel.
2. Mở DMG, kéo ứng dụng vào Applications, sau đó mở ứng dụng. Nếu dùng bản portable, giải nén ZIP rồi chạy tệp .app.
3. Biểu tượng tiện ích nằm trên menu bar ở phía trên màn hình; dùng menu đó để mở lại cửa sổ hoặc thoát.
4. Nếu hệ điều hành hỏi quyền Automation khi gửi lệnh đóng ứng dụng, tắt máy hoặc khởi động lại, xem kỹ yêu cầu và cho phép nếu muốn sử dụng tác vụ đó.

### macOS báo “App is damaged and can’t be opened”

Bản beta chưa có chứng nhận notarization của Apple. Tuy nhiên, lỗi “damaged” cũng có thể do tệp hỏng, chữ ký không hợp lệ hoặc bị thay đổi; không mặc định đây chỉ là lỗi Gatekeeper.

1. Tải lại [DMG Universal](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/Keep-Screen-On-1.0.0-beta.1-mac-universal.dmg) từ GitHub chính thức. Đối chiếu SHA-256 với [SHA256SUMS.txt](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/SHA256SUMS.txt).
2. Mở DMG rồi kéo ứng dụng vào Applications, không chạy từ ổ DMG. Thay thế bản cũ nếu có.
3. Mở Terminal để kiểm tra (đổi đường dẫn nếu đã đổi tên hoặc cài nơi khác):

```bash
shasum -a 256 "$HOME/Downloads/Keep-Screen-On-1.0.0-beta.1-mac-universal.dmg"
codesign --verify --deep --strict --verbose=2 "/Applications/Keep Screen On - Apps Schedule.app"
```

4. Nếu SHA-256 khớp và chữ ký nội bộ hợp lệ, nhưng chỉ gặp cảnh báo nhà phát triển chưa xác minh/notarize, thử mở app một lần, vào **System Settings → Privacy & Security → Open Anyway**, xác nhận mở ứng dụng nếu tin tưởng nguồn. 
5. Nếu vẫn báo damaged và đã xác minh đúng tệp, chữ ký hợp lệ, không có cảnh báo mã độc, có thể bỏ thuộc tính quarantine **chỉ cho ứng dụng này** bằng Terminal (tự chịu rủi ro khi mở phần mềm chưa notarize):

```bash
codesign --verify --deep --strict "/Applications/Keep Screen On - Apps Schedule.app" && xattr -dr com.apple.quarantine "/Applications/Keep Screen On - Apps Schedule.app" && open "/Applications/Keep Screen On - Apps Schedule.app"
```

Không chạy lệnh trên nếu hash không khớp, codesign báo lỗi, hoặc macOS cảnh báo mã độc/ứng dụng sẽ gây hại. Không tắt Gatekeeper toàn hệ thống. Nếu vẫn lỗi, tải lại, báo lỗi kèm phiên bản macOS và kết quả kiểm tra chữ ký; cần bản build được ký/notarize đúng. Xem [hướng dẫn bảo mật chính thức của Apple](https://support.apple.com/en-us/102445).

**An toàn khi cài đặt:** Đây là beta chưa có chữ ký số/notarization chính thức. Windows SmartScreen hoặc macOS Gatekeeper có thể cảnh báo. Chỉ tải từ Release của dự án, đối chiếu SHA-256 và không vô hiệu hóa bảo vệ hệ điều hành toàn cục. Nếu chưa tin cậy nguồn, không chạy tệp.

Kiểm tra SHA-256 trên Windows (PowerShell): `Get-FileHash "đường-dẫn-tới-tệp.exe" -Algorithm SHA256`. Trên macOS (Terminal): `shasum -a 256 "đường-dẫn-tới-tệp.dmg"`. So sánh kết quả với đúng tên tệp trong SHA256SUMS.txt.

**Dung lượng beta.1 (MiB):** Windows x64 Setup 98,2; Portable 90,5; macOS Universal DMG 197,8; ZIP 191,5. Electron đóng gói Chromium và Node.js; bản Mac Universal chứa cả mã thực thi ARM64 và x64. Đây là lý do dung lượng lớn hơn tiện ích native.

## 2. Tính năng

| Nhóm | Chức năng | Giải thích |
|---|---|---|
| Màn hình | Giữ sáng không giới hạn | Giữ màn hình sáng cho đến khi nhấn Dừng hoặc thoát ứng dụng. |
| Màn hình | Hẹn giờ | 15, 30, 60, 120 phút hoặc nhập số nguyên từ 1–10.080 phút (7 ngày). |
| Màn hình | Đồng hồ | Hiển thị thời gian còn lại và thanh tiến trình. |
| Lịch ứng dụng | Mở ứng dụng | Khởi chạy ứng dụng đã chọn tại giờ địa phương đã đặt. |
| Lịch ứng dụng | Đóng ứng dụng | Gửi yêu cầu đóng bình thường, không ép kết thúc tiến trình. |
| Lịch hệ thống | Tắt máy / Sleep / Restart | Gửi yêu cầu quản lý nguồn đến hệ điều hành. |
| Lặp lại | Một lần / Hằng ngày / Hằng tuần | Lưu nhiều lịch, tự cập nhật lần tiếp theo. |
| An toàn | Hủy tác vụ | Đóng ứng dụng và tác vụ nguồn có đếm ngược 60 giây để hủy. |
| Quản lý | Nhật ký | Xem tối đa 100 kết quả yêu cầu, lỗi, lịch quá giờ hoặc đã hủy. |
| Chạy nền | Tray / Menu bar | Mở lại cửa sổ, bật giữ sáng, dừng, hủy tác vụ, thoát. |
| Cài đặt | Giao diện | Tối, sáng, theo hệ thống. |
| Cài đặt | Ngôn ngữ | Tiếng Việt, English, 简体中文. |
| Cài đặt | Khởi động cùng hệ điều hành | Tự mở khi đăng nhập nếu hệ điều hành cho phép. |

## 3. Hướng dẫn chi tiết

### 3.1 Giữ màn hình sáng

<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-screen.png" alt="Tab Màn hình Windows – bộ chọn thời gian và ô nhập số phút" width="650">

1. Mở tab **Màn hình**.
2. Chọn 15, 30, 60, 120 phút hoặc **Không giới hạn**.
3. Muốn dùng thời lượng riêng, bấm vào ô số ở dòng **Tùy chỉnh**, nhấn Ctrl+A (Windows) hoặc Cmd+A (Mac) và nhập số phút. Nút −, + thay đổi 1 phút, nút +15 tăng 15 phút.
4. Nhấn **Bắt đầu**. Trạng thái chuyển sang đang giữ màn hình sáng và đồng hồ đếm ngược.
5. Nhấn **Dừng** để kết thúc sớm. Khi hết giờ, quyền giữ sáng được giải phóng tự động.

**Ví dụ:** Muốn giữ màn hình sáng 3 giờ 8 phút, nhập **188**, nhấn Bắt đầu. Muốn xem phim hoặc trình chiếu cả ngày, chọn Không giới hạn. Muốn đổi thời lượng đang chạy, chọn thời lượng mới và nhấn Bắt đầu lại.

Chức năng sử dụng powerSaveBlocker của Electron, không giả lập thao tác chuột, không thay đổi độ sáng vật lý và không tự mở khóa máy. Khi đóng nắp laptop hoặc chủ động sleep, hành vi vẫn do hệ điều hành quyết định.

### 3.2 Tạo lịch mở và đóng ứng dụng

<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-schedule.png" alt="Tab Lịch tác vụ Windows – biểu mẫu tạo lịch và nhật ký" width="650">

1. Chọn tab **Lịch tác vụ**.
2. Trong ô **Tác vụ**, chọn **Mở ứng dụng** hoặc **Đóng ứng dụng**.
3. Nhấn **Chọn ứng dụng** và chọn tệp EXE trên Windows hoặc ứng dụng .app trên macOS.
4. Chọn **Thời điểm thực hiện** (ngày và giờ địa phương trong tương lai).
5. Chọn **Một lần**, **Hằng ngày** hoặc **Hằng tuần**, sau đó nhấn **Thêm lịch**.
6. Kiểm tra lịch mới xuất hiện trong **Lịch sắp tới**.

Ví dụ thực tế:

| Mục đích | Tác vụ | Thời điểm ví dụ | Lặp lại |
|---|---|---|---|
| Mở trình duyệt khi bắt đầu làm việc | Mở ứng dụng, chọn Chrome | 08:00 ngày mai | Hằng ngày |
| Đóng trình phát sau giờ xem | Đóng ứng dụng, chọn trình phát | 23:00 hôm nay (nếu còn ở tương lai) | Một lần |
| Mở phần mềm vào đầu tuần | Mở ứng dụng, chọn phần mềm | 09:00 thứ Hai tới | Hằng tuần |

Mỗi lịch chỉ quản lý một tác vụ. Muốn mở lúc 08:00 và đóng lúc 18:00, tạo hai lịch riêng. Khi đóng ứng dụng, có cảnh báo 60 giây để hủy; ứng dụng đích vẫn có thể hỏi lưu tài liệu hoặc từ chối đóng.

### 3.3 Hẹn giờ tắt máy, Sleep hoặc Restart

1. Mở **Lịch tác vụ**; chọn **Tắt máy**, **Chế độ ngủ** hoặc **Khởi động lại**.
2. Chọn giờ thực hiện và kiểu lặp lại.
3. Nhấn **Thêm lịch**. Với các tác vụ này không cần chọn đường dẫn ứng dụng.
4. Khi đến giờ, tiện ích mở cửa sổ cảnh báo và bắt đầu đếm ngược 60 giây. Chọn **Hủy tác vụ** nếu đổi ý.
5. Sau đếm ngược, tiện ích giải phóng chế độ giữ sáng và gửi lệnh nguồn đến hệ điều hành.

| Ví dụ | Cài đặt |
|---|---|
| Tắt máy vào 23:30 mỗi tối | Tắt máy · 23:30 · Hằng ngày |
| Sleep vào giờ nghỉ trưa | Chế độ ngủ · 12:30 · Hằng ngày |
| Restart bảo trì cuối tuần | Khởi động lại · 04:00 Chủ nhật · Hằng tuần |

**Lưu toàn bộ tài liệu trước khi lên lịch.** Thời điểm đặt lịch là thời điểm cảnh báo bắt đầu; lệnh nguồn được gửi sau khoảng 60 giây nếu không hủy. Không dùng lịch này làm cơ chế bảo đảm tắt máy từ xa hoặc khi ứng dụng không chạy.

### 3.4 Xóa lịch, hủy tác vụ và đọc nhật ký

- Để xóa lịch tương lai, tìm trong **Lịch sắp tới** và nhấn **Xóa**. Đối với lịch lặp, thao tác xóa loại bỏ các lần chạy tiếp theo.
- Nếu tác vụ đang đếm ngược, chọn **Hủy tác vụ** tại banner cảnh báo hoặc trong menu biểu tượng chạy nền.
- **Nhật ký** ghi trạng thái **Đã gửi yêu cầu**, **Đã hủy**, **Bỏ qua (quá giờ)** hoặc **Lỗi**. Đã gửi yêu cầu không đồng nghĩa hệ điều hành chắc chắn hoàn tất tác vụ.
- Hủy lần đang chờ không xóa các lần lặp trong tương lai; cần xóa lịch lặp riêng nếu không muốn tiếp tục.

### 3.5 Chạy nền và điều khiển nhanh

| Thao tác | Kết quả |
|---|---|
| Đóng cửa sổ bằng X | Ẩn cửa sổ, giữ tiện ích và lịch tiếp tục hoạt động. |
| Bấm biểu tượng Tray/Menu bar | Mở lại cửa sổ. |
| Giữ sáng không giới hạn | Bật giữ sáng nhanh không cần chọn phút. |
| Dừng giữ sáng | Giải phóng yêu cầu giữ sáng; lịch tác vụ vẫn còn. |
| Hủy tác vụ đang chờ | Hủy lần thực hiện đang đếm ngược. |
| Thoát | Kết thúc tiện ích, giải phóng giữ sáng, ngừng thực hiện lịch cho đến khi mở lại. |

Trên Windows, biểu tượng có thể nằm trong vùng icon ẩn. Trên macOS, biểu tượng nằm trên menu bar. Không nhầm nút đóng cửa sổ với thoát hoàn toàn.

### 3.6 Đổi ngôn ngữ, giao diện và khởi động tự động

<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-settings.png" alt="Tab Cài đặt macOS – lựa chọn ngôn ngữ, giao diện và khởi động khi đăng nhập" width="650">

1. Mở **Cài đặt**.
2. Chọn ngôn ngữ Tiếng Việt, English hoặc 简体中文.
3. Chọn giao diện **Tối**, **Sáng** hoặc **Theo hệ thống**.
4. Bật **Khởi động cùng hệ điều hành** nếu muốn tiện ích mở khi đăng nhập. Kiểm tra trạng thái tùy chọn sau khi bật; hệ điều hành có thể không cho phép.

Lịch và cài đặt được lưu cục bộ trong thư mục userData của Electron. Bản portable vẫn lưu cấu hình trên máy, không cam kết lưu toàn bộ cấu hình cạnh file EXE/app. Không có tài khoản hay đồng bộ đám mây.

## 4. Thư viện ảnh Electron cũ (lịch sử)

Toàn bộ sáu ảnh dưới đây là ảnh chụp cửa sổ ứng dụng chạy thật trên runner CI. Mở ảnh để xem kích thước đầy đủ. Bản chụp dùng cấu hình thử nghiệm, không chạy lệnh tắt máy/restart/sleep.

### Windows x64

| Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|
| [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-screen.png" alt="Windows – Màn hình" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-screen.png) | [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-schedule.png" alt="Windows – Lịch tác vụ" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-schedule.png) | [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-settings.png" alt="Windows – Cài đặt" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/win32-settings.png) |

### macOS

| Màn hình | Lịch tác vụ | Cài đặt |
|---|---|---|
| [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-screen.png" alt="macOS – Màn hình" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-screen.png) | [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-schedule.png" alt="macOS – Lịch tác vụ" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-schedule.png) | [<img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-settings.png" alt="macOS – Cài đặt" width="280">](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v1.0.0-beta.1/darwin-settings.png) |

[Kiểm tra lượt build và ảnh gốc](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46343054043). Chưa có ảnh thực tế riêng của Windows ARM64 hoặc ảnh tray/menu bar ở cấp hệ điều hành.

## 5. Giới hạn và xử lý lỗi

| Vấn đề | Cách xử lý / giới hạn |
|---|---|
| Đóng cửa sổ nhưng tiện ích vẫn chạy | Đây là thiết kế chạy nền; chọn Thoát từ Tray/Menu bar nếu muốn kết thúc. |
| Không thấy biểu tượng Windows | Kiểm tra nhóm icon ẩn cạnh đồng hồ và tùy chọn Taskbar. |
| Lịch không thực hiện khi máy tắt hoặc ngủ | Ứng dụng phải chạy trong phiên đăng nhập. Không có khả năng tự bật máy hoặc đánh thức máy. |
| Lịch quá giờ | Tác vụ trễ hơn 60 giây bị bỏ qua; lịch lặp chuyển sang lần tiếp theo. |
| Nhiều lịch trùng giờ | Xử lý theo danh sách; lịch chờ có thể vượt quá ngưỡng 60 giây và bị bỏ qua. Nên đặt giờ cách nhau. |
| Không đóng được ứng dụng | Chọn đúng EXE/app, kiểm tra ứng dụng có cửa sổ hoặc đang hỏi lưu tài liệu; macOS có thể yêu cầu Automation. |
| Sleep hoặc Shutdown/Restart không thành công | Kiểm tra quyền hệ điều hành, ứng dụng đang chặn, cấu hình nguồn và nhật ký. |
| Không mở tự động khi đăng nhập | Kiểm tra tùy chọn Login Items trên macOS hoặc Startup apps trên Windows. |
| Cảnh báo bộ cài | Xác minh nguồn tải và SHA-256; beta chưa ký số/notarize. |

## 6. Mã nguồn và build native

- Windows: Go 1.23+, Win32 API, resource icon và NSIS installer; portable EXE chạy trực tiếp. `cd apps/windows && go test` trên Windows. Workflow nhúng icon và build amd64/arm64.
- macOS: Swift 5 language mode với Xcode CLI tools, macOS 13+. Tạo icon từ `scripts/icons.py` (Python, Pillow, CairoSVG), chạy `bash scripts/build-mac.sh` trên Mac; kết quả DMG và ZIP Universal. Bundle được ký ad-hoc, chưa notarize.
- Nguồn icon: [assets/icon.svg](assets/icon.svg), cùng gradient cyan–blue–purple như Open IPTV Pro. 
- [Native build workflow](.github/workflows/release.yml) kiểm thử logic Windows, build hai kiến trúc, chụp cửa sổ thật và phát hành beta. Không thử lệnh tắt máy trên CI. Không ghi đè release đã có.
- Electron đã được bỏ khỏi main; giữ nguyên lịch sử trong [tag v1.0.0-beta.1](https://github.com/trisanghy/keep-screen-on-apps-schedule/tree/v1.0.0-beta.1).

[Checklist kiểm thử](docs/TESTING.md) · [Báo lỗi](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues).

## 7. Giấy phép mã nguồn mở

Dự án phát hành theo [MIT License](LICENSE). Bạn được sử dụng, sao chép, sửa đổi, phân phối và sử dụng thương mại với điều kiện giữ thông báo bản quyền và nội dung giấy phép trong các bản sao hoặc phần đáng kể của phần mềm. Phần mềm được cung cấp nguyên trạng, không bảo hành. Các thư viện bên thứ ba vẫn tuân theo giấy phép riêng của chúng.
