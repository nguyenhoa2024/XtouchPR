# 05 — Kiến trúc hệ thống

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

## Từ Lua tới host

`AutomationHost` trong `iOS/Automation.swift` đưa lượt chạy lên hàng đợi nối tiếp `vn.moc.automation`. `moc_auto_run` trong `AutoBridge.c` đăng ký các hàm Lua. Lời gọi Lua đi qua Native Bridge (C, `Bridge.h`) tới host Swift, HID.c, ZipBackend.c hoặc CvBridge.mm. Host trả kết quả hoặc lỗi về Lua. Cập nhật giao diện quay về main queue. `Bridge.c` giữ đường chạy văn bản `moc_run` riêng.

Scheduler dùng Timer khi app hoạt động. BackgroundScheduler đăng ký BGTask, xử lý hết hạn và chờ ghi trạng thái trước khi báo hoàn tất bình thường.

## Các điểm vào

- **1ferver / Web Control**. 1ferver là tài liệu đối chiếu giao thức. App dùng NWListener trong WebControl.swift và trang WebControlPage.swift. WebTLS.swift nhập danh tính từ `Documents/webcontrol.p12` khi chọn HTTPS. Khi dừng, server hủy listener, timer và kết nối đang theo dõi.
- **Chiều đi**. RemoteControl dùng XXTouchClient cho thiết bị ngoài. HttpHost phục vụ riêng các request Lua, kiểm hạn tổng và yêu cầu dừng.
- **Widget**. Shared/MocShared.swift kiểm tra container `group.com.xtouchpr.XXTExplorer`. App có thể dùng defaults riêng khi thiếu nhóm. MocWidget cần container chung để đọc trạng thái.
