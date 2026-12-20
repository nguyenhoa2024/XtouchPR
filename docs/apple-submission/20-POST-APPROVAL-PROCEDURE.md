# 20 — Quy trình sau khi Apple cấp quyền

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

1. Chủ dự án đối chiếu văn bản Apple với từng entitlement và phạm vi phân phối. Ghi rõ quyền chưa được cấp, dừng phần phụ thuộc quyền đó.
2. Chủ dự án xác nhận App ID, capability của app và extension, cập nhật provisioning từng target theo [checklist ký](08-SIGNING-AND-PROVISIONING.md).
3. Trên Mac, thực hiện [compile và link native](19-BUILD-READINESS.md). Lưu phiên bản SDK, commit, log build và kết quả test.
4. Kiểm chữ ký, quyền thực trong app và widget, profile nhúng và framework. Sửa sai lệch trước khi đóng gói.
5. **Chờ chủ dự án ra lệnh “DUYỆT BUILD TIPA”.** Apple cấp quyền không thay thế duyệt build. Claude và Codex không tự sửa Entitlements.plist, không tự build TIPA.
6. Sau duyệt, chủ dự án tổ chức build, kiểm lại chữ ký sản phẩm cuối và cài trên thiết bị được phép.
7. Chạy đủ [24 ca thiết bị](../DEVICE-TEST-MATRIX.md). Ghi phiên bản iOS, cấu hình, kỳ vọng, kết quả thực và log đã loại thông tin nhạy cảm. Ca bị chặn giữ trạng thái chưa đạt.
8. Đo CPU, RAM đỉnh, thời gian xử lý và độ ổn định khi chạy lặp, dừng và chuyển nền. Lưu điều kiện đo để so sánh giữa các bản.
9. Phân loại lỗi, vá riêng, review chéo, chạy lại regression và ca bị ảnh hưởng trên bản cuối. Chỉ xác nhận production khi có bằng chứng đủ 5 tiêu chí và chủ dự án xác nhận.
