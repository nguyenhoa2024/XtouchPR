# LICENSE-SERVER-TEST-REPORT

Kết quả kiểm thử cục bộ của License Server + tích hợp client. Ngày: 2026-12-20. Môi trường: Ubuntu, Node 20.20.2, test DB `pg-mem` (in-memory PostgreSQL).

## 1. Backend — `license-server` (14/14 PASS, exit 0)
Chạy: `npm run typecheck && npm test`.

### Engine (9)
1. activate rồi verify thành công, **phản hồi được ký**; khẳng định `licenseId` được trả; **canonical JSON compact + khóa-sắp-xếp** khớp `JSONSerialization(.sortedKeys)`.
2. verify thất bại khi thiết bị chưa kích hoạt (`device_unknown`).
3. **Giới hạn thiết bị** được thực thi (`device_limit`).
4. License hết hạn bị từ chối (`expired`).
5. License bị thu hồi bị từ chối (`revoked`).
6. deactivate giải phóng slot thiết bị.
7. Key không tồn tại → `not_found`.
8. Input sai định dạng bị chặn trước khi chạm DB (`invalid`).
9. License vĩnh viễn không bao giờ hết hạn.

### HTTP full-stack (5)
10. `/healthz` công khai.
11. Admin API yêu cầu đăng nhập (401).
12. Đăng nhập admin + **CSRF** (thiếu token → 403) + tạo license + activate + verify công khai.
13. **Tương thích client cũ**: `expires` dạng epoch + alias `/check`; vĩnh viễn vẫn trả epoch xa.
14. **RBAC**: client không vào được admin API (403), chỉ xem dữ liệu của mình (200).

### Khác
- `typecheck` (tsc `--noEmit`): sạch.
- Boot thật: migrate + seed + listen `127.0.0.1:8600`; `/healthz`, `/keys`, activate key lạ (trả lỗi nghiệp vụ, không crash) — OK.
- Phục vụ UI: mọi route thiết kế trả 200, route lạ 404; không tham chiếu mạng ngoài trong `public/`.

## 2. Tích hợp client iOS
- `tests/native/XtouchPRTests.swift`: chữ ký đúng → chấp nhận; chữ ký giả → từ chối; không chữ ký → gate `valid+expires`; perpetual; ánh xạ reason. (Thuần, không mạng/Keychain.)
- `bash tests/swiftparse.sh`: ALL SWIFT PARSE OK (gồm `LicenseVerifier.swift`).
- `bash tests/release-validate.sh`: PASS (Entitlements unchanged, NativeTests).

## 3. Toàn hệ thống (không hồi quy)
- `bash tests/run-automation.sh`: **17/17 PASS**, exit 0 (gồm ZIP AES, integration chain, strict compile `-Wall -Wextra -Werror`, cú pháp on-device).

## 4. Lỗi phát hiện & đã sửa (review chéo Claude×Codex)
- Thiếu `licenseId` trong phản hồi → client không dựng được canonical payload → mọi license hợp lệ bị từ chối sau khi lấy khóa. **Đã sửa** + test.
- `expires_at` là `Date` (node-postgres/pg-mem) → ký nhầm `expiresAt:{}` khác phía client. **Đã chuẩn hóa ISO-8601 hai phía** + test byte canonical.
- pg-mem parser vỡ vì dấu `;` trong comment inline của schema → splitter migrate strip comment inline. **Đã sửa**.

## 5. Chưa kiểm thử (trung thực)
- **PostgreSQL thật**: test local dùng `pg-mem`; cần xác minh migrate/seed/engine trên PostgreSQL 14+ khi triển khai (SQL giữ chuẩn, không dùng tính năng ngoại lai).
- **Thiết bị iOS thật**: chưa chạy; cần build Xcode trên macOS (blocker môi trường).
- **Triển khai công khai**: chưa (chờ chủ dự án duyệt + DNS/TLS).
