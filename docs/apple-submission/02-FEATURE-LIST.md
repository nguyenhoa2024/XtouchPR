# 02 — Danh mục tính năng

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

| Nhóm | Thao tác | Điều kiện cần kiểm tra |
|---|---|---|
| Explorer, DocumentView | Duyệt, tạo, đổi tên, sửa, chia sẻ tài liệu | Sandbox, quyền ghi và cảnh báo chưa lưu |
| Studio, EditorPanel | Tìm trong mã, sửa script, chạy Lua, xem output | Kiểm tra lưu và dừng script trên máy |
| ImageLab, screen, cv | Chọn ảnh, lấy màu, tìm mẫu, OCR | Vision cần test native, một số phép toán cần OpenCV |
| Dữ liệu | File, JSON, plist, mã hóa, ZIP AES | Phân biệt archive tài liệu và ZIP của Lua |
| Scheduler | Chạy theo lịch và lưu kết quả | iOS quyết định lượt chạy nền |
| Web Control | Trình duyệt gửi script, xem kết quả | HTTPS cần danh tính TLS hợp lệ |
| Remote Control | Xem trạng thái, danh sách và điều khiển script trên thiết bị ngoài | Client HTTP, cần mạng phù hợp |
| Widget | Xem trạng thái app | Cần nhóm dùng chung |
| touch, key | Gọi cầu nối HID | Chờ quyền và kiểm thử thật |

Xem [phạm vi Lua](14-LUA-SDK-COMPATIBILITY.md) để phân biệt phần đã có mã với bằng chứng chạy.
