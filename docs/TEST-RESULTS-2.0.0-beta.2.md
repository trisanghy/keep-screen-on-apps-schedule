# Native v2.0.0-beta.2 – kết quả kiểm thử 30/11/2026

## Kết quả CI

- [Build/release và test mở đóng ứng dụng thật](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46376637138): PASS Windows x64 và macOS.
- [Kiểm thử chức năng mở rộng](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46378631217): PASS Windows và macOS; dùng bản sao test của mã nguồn beta.2, chỉ chặn lệnh nguồn ở điểm thực thi. Không thay đổi binary phát hành.

| Hạng mục | Windows | macOS |
|---|---|---|
| Mở app, đóng bình thường, xác minh tiến trình thoát | PASS binary thật | PASS binary thật |
| Nhập 188 phút, gọi API giữ sáng thật | PASS SetThreadExecutionState | PASS IOKit assertion |
| Dừng, không giới hạn, hết giờ mô phỏng | PASS | PASS |
| Preset, +15 | PASS điều khiển Win32 | Chưa test thao tác |
| Ba ngôn ngữ | PASS điều khiển Win32 | PASS dữ liệu model |
| Ba theme, chuyển tab | PASS trạng thái/hiển thị tab | PASS trạng thái model |
| Thêm/xóa lịch, bỏ qua quá giờ, lặp ngày/tuần, lưu cấu hình và nhật ký | PASS | PASS |
| Sleep, Shutdown, Restart: cảnh báo, hủy, gọi đúng lệnh, giải phóng giữ sáng | PASS định tuyến, chặn thực thi OS | PASS định tuyến, chặn thực thi OS |
| Sleep, Shutdown, Restart: máy thực sự đổi trạng thái | Chưa xác minh | Chưa xác minh |
| Giữ sáng vượt timeout thật trên màn hình vật lý | Chưa xác minh | Chưa xác minh |
| Tray/menu bar, đăng nhập tự động sau reboot | Chưa kiểm thử tương tác đầu cuối | Chưa kiểm thử tương tác đầu cuối |

Độ trễ mở: Windows 0,225 s, macOS 0,933 s. Độ trễ đóng: Windows 61,257 s, macOS 60,933 s kể từ thời điểm lịch (bao gồm cảnh báo 60 s). Test Windows x64 và macOS runner; Windows ARM64 đã build và chạy unit test logic, chưa thực hiện integration trên ARM64 thật.

Ảnh giao diện lấy từ bản native beta.2 chạy CI, không phải mockup. [Hướng dẫn kiểm thử nguồn thật](POWER-TESTING.md).
