# 14 — Tương thích Lua SDK

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Theo thống kê call-site của dự án tại HEAD, đã có triển khai **123/140 API**, gồm **123/123 khả thi**. Còn [17 PP](10-PLATFORM-LIMITATIONS.md). tests/apidiff.py đối chiếu tên gọi với đăng ký C và prelude. Số tệp Lua không phải mẫu số.

| Mức | Bằng chứng |
|---|---|
| I&T | Đã triển khai và test logic Linux, ví dụ tìm màu trên ảnh tổng hợp |
| I&U | Có mã nhưng chức năng thật chưa xác minh, ví dụ OCR Vision |
| M | Thiếu triển khai khả thi, hiện 0 trong tập đo |
| PP | Giới hạn nền tảng hoặc chưa xác định được chức năng công khai tương đương |

Các nhóm đối chiếu gồm screen/image/cv/color, file/zip, string/table/json/plist, crypto/base64, sys/device/app, thread/timer, dialog/clipboard/pasteboard, http/utils và touch/key. HID vẫn cần quyền. Đối chiếu tên chưa kiểm chứng chữ ký, kết quả, mã lỗi hay hiệu năng tương đương bản gốc. Đặc biệt cv dùng ảnh RGBA của engine.
