# 18 — Các hạn chế đã biết

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

- Chưa chạy 24 ca thiết bị. Chưa có kết quả production cho 5 tiêu chí. Chưa xác nhận quyền HID, đồng bộ widget hay độ tin cậy của lịch nền.
- Chưa kiểm tra ZIP AES trên máy với mật khẩu đúng, sai và archive hỏng. Chưa xác minh độ chính xác OCR Vision, bộ nhớ ảnh lớn hay kết quả OpenCV native.
- Cần thử kết nối lại, timeout và chứng chỉ TLS trên iPhone. Remote Control dùng HTTP. Bản vá local sau HEAD từ chối URL HTTPS nhập trực tiếp và giới hạn phiên mặc định ở 30 giây mỗi tài nguyên.
- Chưa có bằng chứng compile/link iOS, ký hoặc hiệu năng dài hạn. Xem [danh sách gốc](../KNOWN-LIMITATIONS.md) và [ma trận thiết bị](../DEVICE-TEST-MATRIX.md). Chỉ chủ dự án xử lý quyền theo phê duyệt Apple.
