# READ-FIRST — Bộ hồ sơ bàn giao cuối XtouchPR

> 2026-12-20 · App HEAD `ed92253` · branch `build/moc-tipa` · LOCAL only (chưa push, chưa TIPA, chưa public).
> Đây là lớp hồ sơ **tổng hợp cuối** (`docs/apple-final/`). Chi tiết kỹ thuật đầy đủ nằm ở `docs/apple-submission/` (27 tài liệu 01–27) và `docs/LICENSE-*.md`.

## Chủ dự án CẦN ĐỌC trước
1. `13-FINAL-CHECKLIST.md` — bảng GO/NO-GO (A–I), trạng thái + bằng chứng.
2. `01-FINAL-AUDIT.md` — tóm tắt vòng kiểm toán cuối (kiểm từ source, không chỉ đọc báo cáo cũ).
3. `11-KNOWN-LIMITATIONS.md` — giới hạn trung thực (17 API nền tảng, thiết bị 0/24, quyết định cần chủ dự án).
4. `04-APPLE-ENTITLEMENT-MATRIX.md` + `APPLE-PERMISSION-REQUEST-EN/VI.md` — quyền cần Apple xem xét.

## File GỬI APPLE (hồ sơ xin quyền + mô tả kỹ thuật)
- `APPLE-SUBMISSION-EN.md`, `APPLE-SUBMISSION-VI.md` — mô tả ứng dụng + kiến trúc + privacy.
- `APPLE-PERMISSION-REQUEST-EN.md`, `APPLE-PERMISSION-REQUEST-VI.md` — yêu cầu entitlement + lý do.
- `04-APPLE-ENTITLEMENT-MATRIX.md`, `05-APPLE-PERMISSION-FILE-MAP.md` — bảng quyền + ánh xạ file.
> LƯU Ý: Hồ sơ **xin quyền/entitlement** và quy trình **App Store Review** là HAI quy trình riêng. Đủ hồ sơ xin quyền ≠ đủ điều kiện phát hành.

## File DÙNG NỘI BỘ (không cần gửi Apple)
- `06-FINAL-TEST-REPORT.md`, `07-SECURITY-REPORT.md`, `08-LICENSE-SERVER-REPORT.md`, `09-UI-ACCEPTANCE.md`, `10-BUILD-READINESS.md`, `02-FUNCTIONAL-COMPLETION.md`, `03-API-COMPATIBILITY.md`.
- Toàn bộ `docs/apple-submission/` + `docs/LICENSE-*.md` + `PRE-APPLE-FINAL-CHECKLIST.md`.

## Quyền cần Apple XEM XÉT
- **HID private** (`com.apple.private.hid.client.event-dispatch`, `…service-protected`) — lõi automation. **KHÔNG có đường cấp chính thức cho app App Store thường**; chỉ hiệu lực khi ký qua TrollStore/ldid hoặc thỏa thuận riêng với Apple. Chi tiết: `04-APPLE-ENTITLEMENT-MATRIX.md`.
- **App Group** (`com.apple.security.application-groups`) — capability tự bật trong Developer portal (không cần Apple xét riêng); chủ dự án thêm vào Entitlements của 2 target.
- **Usage descriptions** (ảnh/camera/local network) — người dùng cấp, KHÔNG cần Apple xét.

## File CẦN CHỈNH SAU KHI APPLE CẤP QUYỀN (chủ dự án tự làm — Claude KHÔNG sửa Entitlements.plist)
- `Entitlements.plist` (app + widget): thêm App Group; điều chỉnh HID nếu được cấp.
- `project.yml`: gắn entitlements cho target nếu cần.
- Quy trình chi tiết: `12-POST-APPROVAL-PROCEDURE.md`.

## CÔNG VIỆC CÒN LẠI sau khi được phê duyệt
Compile native trên macOS/Xcode → dựng `opencv2.xcframework` → ký + verify entitlement thực → (lệnh **DUYỆT BUILD TIPA**) → xuất TIPA → chạy 24 bài device test trên iPhone thật → dựng License Server production (PostgreSQL + nginx + systemd) → đổi DNS/public. Xem `12-POST-APPROVAL-PROCEDURE.md`.

## Đường dẫn bộ hồ sơ cuối
`docs/apple-final/` (thư mục này). Nguồn chi tiết: `docs/apple-submission/`, `docs/LICENSE-*.md`, `PRE-APPLE-FINAL-CHECKLIST.md`.
