# 08 — Ký và cấp provisioning

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Chủ dự án quản lý Team, chứng chỉ, quyền và profile. Giữ riêng thông tin ký, không đưa vào Git.

1. Đối chiếu App ID `com.xtouchpr.XXTExplorer` và ID extension sinh từ project.yml với hồ sơ từng target.
2. Đọc Entitlements.plist của app. Chỉ có `com.apple.private.hid.client.event-dispatch` và `com.apple.private.hid.client.service-protected`. Chờ Apple xác nhận phạm vi. App Group cần cấu hình riêng cho cả hai target.
3. Chủ dự án cập nhật profile sau khi có phê duyệt. So sánh Team, ID, hạn dùng và quyền được cấp trong từng profile với quyền yêu cầu.
4. Trên Mac, kiểm chữ ký từng bundle bằng `codesign --verify --strict`, đọc quyền thực bằng `codesign -d --entitlements :-` và đối chiếu với profile giải mã bằng `security cms -D -i`. Dừng nếu có sai lệch.

Chưa có bằng chứng ký. Tiếp tục theo [quy trình sau phê duyệt](20-POST-APPROVAL-PROCEDURE.md).
