# Kiểm thử tác vụ nguồn trên thiết bị riêng

CI kiểm tra đường gọi lệnh Sleep / Shutdown / Restart bằng cách chặn tiến trình ngay trước khi thực thi lệnh hệ điều hành. Điều này xác minh định tuyến và xử lý lịch, không chứng minh máy đã đổi trạng thái nguồn.

## Kiểm thử đầu cuối trên máy hoặc VM có thể khôi phục

Chỉ sử dụng thiết bị thử nghiệm không chứa công việc chưa lưu, có thể bật lại bằng tay hoặc qua console quản lý. Tắt những lịch ngoài thử nghiệm; bật Keep Screen On lúc đăng nhập nếu cần quan sát sau reboot. Ghi giờ địa phương, phiên bản, OS và kiến trúc.

1. Sleep: tạo lịch một lần cách hiện tại vài phút, quan sát cảnh báo 60 giây; không hủy. Xác nhận máy ngủ thật, sau đó đánh thức bằng tay. Kiểm tra trạng thái nguồn và nhật ký OS, không chỉ màn hình đen.
2. Restart: lưu dữ liệu, tạo lịch restart, xác nhận cảnh báo và máy thực sự reboot. Kiểm tra thời gian boot mới (Windows: `Get-CimInstance Win32_OperatingSystem | Select-Object LastBootUpTime`; Mac: `sysctl kern.boottime`).
3. Shutdown: tạo lịch tắt máy, xác nhận máy tắt hẳn, sau đó bật lại bằng tay và xem nhật ký. Không suy ra từ việc mất kết nối đơn thuần.
4. Lặp lại từng tác vụ nhưng hủy trong 60 giây; xác nhận máy không đổi trạng thái.
5. Giữ màn hình: đặt timeout hệ điều hành ngắn, bật giữ sáng, quan sát màn hình vẫn sáng vượt thời gian timeout; nhấn Dừng hoặc đợi hết giờ, xác nhận timeout mặc định quay lại.
6. Kiểm tra menu tray/menu bar bằng thao tác chuột, đóng cửa sổ rồi mở lại, thoát và xác minh process không còn.
7. Bật/tắt khởi động lúc đăng nhập, logout/login để xác nhận thực tế. Kiểm tra quyền Automation và quyền nguồn macOS.

Ghi PASS/FAIL với bằng chứng thời gian và phiên bản. Không tự coi lệnh được gửi là hệ điều hành đã thực hiện thành công.
