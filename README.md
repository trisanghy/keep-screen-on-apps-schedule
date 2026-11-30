# Keep Screen On – Apps Schedule

**🌐 Ngôn ngữ / Languages / 语言**

[Tiếng Việt](README.md) · [English](docs/i18n/README.en.md) · [简体中文](docs/i18n/README.zh.md)

![Build](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml/badge.svg)

Tiện ích quản lý thời gian sáng màn hình và lịch tác vụ cho Windows 11, macOS. Giao diện tím lấy cảm hứng từ Open IPTV Pro, hoạt động cục bộ, không yêu cầu tài khoản.

## 1. Tải xuống

[**GitHub Releases (bao gồm Pre-release)**](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [GitHub Actions](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [Changelog](CHANGELOG.md)

| Nền tảng | Định dạng dự kiến từ CI |
|---|---|
| Windows 11 Intel/AMD | Setup EXE, Portable EXE x64 |
| Windows 11 ARM | Setup EXE, Portable EXE ARM64 |
| macOS Apple Silicon & Intel | DMG Universal, ZIP Universal |
| Mã nguồn | GitHub source ZIP/TAR.GZ |

Bản 1.0.0-beta.1 là thử nghiệm; chỉ tải file khi workflow tạo thành công. Bản chưa ký số/notarize có thể bị SmartScreen hoặc Gatekeeper cảnh báo. Kiểm tra SHA256SUMS; không tắt bảo vệ hệ thống toàn cục.

## 2. Chức năng

- Giữ màn hình sáng bằng Electron powerSaveBlocker (prevent-display-sleep), không giả lập chuột hoặc chỉnh Registry.
- Hẹn giờ 15/30/60/120 phút hoặc nhập trực tiếp 1–10080 phút bằng bàn phím, nút −, + và +15; chế độ không giới hạn; đếm ngược và thanh tiến trình.
- Hẹn giờ mở/đóng ứng dụng, tắt máy, sleep, restart; một lần, hằng ngày hoặc hằng tuần theo giờ địa phương.
- Danh sách lịch và nhật ký yêu cầu; có thể xóa lịch. Tác vụ đóng ứng dụng hoặc quản lý nguồn có 60 giây cảnh báo để hủy. Không ép đóng ứng dụng khi chưa lưu tài liệu.
- Đóng cửa sổ để chạy nền. Windows dùng System Tray (có thể nằm trong mũi tên mở rộng); macOS dùng menu bar. Menu cho phép mở cửa sổ, bật không giới hạn, dừng, hủy và thoát.
- Tiếng Việt, English, 简体中文; giao diện tối, sáng, theo hệ thống; tùy chọn khởi động khi đăng nhập (tùy hệ điều hành).
- Dữ liệu lưu cục bộ dưới thư mục userData của Electron, không đồng bộ mạng.

## 3. Hướng dẫn sử dụng

### Windows
Tải Setup phù hợp kiến trúc để cài hoặc Portable EXE để chạy trực tiếp. Portable không cần cài nhưng vẫn lưu cấu hình trong userData. Có thể ghim icon ở System Tray qua Settings → Personalization → Taskbar.

### macOS
Tải DMG Universal, mở rồi kéo ứng dụng vào Applications. Hoặc giải nén ZIP portable. Icon trên menu bar mở lại ứng dụng và điều khiển nhanh. Hệ điều hành có thể yêu cầu quyền Automation khi đóng ứng dụng, shutdown hoặc restart; nếu bị từ chối, kiểm tra nhật ký. Sleep tùy quyền và cấu hình nguồn. Không cần tắt Gatekeeper toàn bộ.

### Giữ sáng
Chọn tab Màn hình, chọn thời lượng hoặc nhập số phút. Nhấn Bắt đầu; Dừng để trả quyền quản lý nguồn cho hệ điều hành. Khi hết giờ hoặc thoát hoàn toàn, ứng dụng giải phóng yêu cầu giữ sáng. Không tự khóa/mở khóa máy và không thay đổi độ sáng vật lý.

### Lên lịch
1. Mở Lịch tác vụ và chọn loại tác vụ.
2. Với mở/đóng app, chọn file EXE hoặc app macOS bằng hộp thoại.
3. Chọn ngày giờ tương lai và kiểu lặp lại; nhấn Thêm lịch.
4. Xem hoặc xóa lịch trong danh sách. Trước khi đóng app hay thực hiện tác vụ nguồn, cửa sổ sẽ hiển thị đếm ngược 60 giây; nhấn Hủy tác vụ nếu cần.
5. Lưu tài liệu trước khi lên lịch. Nhật ký 'Đã gửi yêu cầu' không đảm bảo hệ điều hành thực sự hoàn thành.

**Giới hạn:** ứng dụng phải đang chạy trong phiên đăng nhập. Không bật máy hoặc đánh thức máy đang ngủ; lịch bỏ qua nếu trễ hơn 60 giây. Khi nhiều tác vụ đến cùng lúc, ưu tiên xử lý tuần tự theo danh sách; một số có thể bị bỏ qua do hết cửa sổ thời gian. Đóng ứng dụng chỉ gửi yêu cầu đóng cửa sổ/quit, không ép kill. Tác vụ hệ thống phụ thuộc quyền, chế độ nguồn, tài liệu chưa lưu. Đóng cửa sổ không phải thoát; muốn dừng toàn bộ lịch hãy chọn Thoát ở tray/menu bar.

## 4. Ảnh giao diện thực tế

Workflow build có bước mở Electron và chụp nội dung cửa sổ ba tab trên Windows x64/macOS. Xem artifact `screenshots-*` trong [Actions](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) hoặc ảnh PNG trong release khi có. Ảnh này không thay thế kiểm thử tray/menu bar hay thao tác nguồn thực tế. Không sử dụng ảnh AI làm bằng chứng chạy thử.

## 5. Build từ mã nguồn

Yêu cầu Node.js 22 trở lên và npm. Trên máy đích:

```sh
npm install
npm test
npm start
npm run dist
```

macOS Universal: `npx electron-builder --mac --universal`. Windows: `npx electron-builder --win --x64 --arm64`. File đầu ra trong dist. CI tạo checksum và pre-release sau khi tất cả job build thành công.

## 6. Kiểm thử và đóng góp

[Checklist kiểm thử](docs/TESTING.md) · [Báo lỗi](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues). Khi báo lỗi, ghi phiên bản, hệ điều hành, kiến trúc, bước tái hiện và nhật ký; không gửi dữ liệu cá nhân. Đây là dự án beta của trisanghy, chưa chứng nhận ổn định.
