# 01 — Tổng quan ứng dụng

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

XtouchPR là ứng dụng SwiftUI cho iOS 15.0+ để người dùng soạn, chạy và theo dõi script Lua 5.4.7. Bundle ID là `com.xtouchpr.XXTExplorer`. Moc và MocWidget là tên target nội bộ.

Người dùng chọn tài liệu hoặc ảnh, xử lý dữ liệu trong app và xem kết quả trong Studio. Có thể đặt lịch hoặc bật Web Control để điều khiển từ trình duyệt. Remote Control kết nối tới thiết bị XXTouch bên ngoài.

Phân biệt xử lý ảnh do người dùng cung cấp với chụp toàn hệ thống. Bản hiện tại không cung cấp ảnh màn hình app khác. Hai khai báo HID trong plist chưa chứng minh Apple đã cấp quyền. Xem [tính năng](02-FEATURE-LIST.md) và [giới hạn](10-PLATFORM-LIMITATIONS.md).
