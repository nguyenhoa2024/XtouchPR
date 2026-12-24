# LICENSE-CLIENT-INTEGRATION

Tích hợp license client của XtouchPR (iOS) với License Server mới. Nguyên tắc: **chỉ bổ sung/siết chặt, không phá contract cũ, không vô hiệu hóa xác minh**.

Tài liệu chi tiết thay đổi do Codex ghi: [LICENSE-CLIENT-INTEGRATION-NOTES.md](LICENSE-CLIENT-INTEGRATION-NOTES.md).

## 1. Cấu hình bắt buộc (phía chủ dự án)
Đặt `MocServerURL` = `https://xtouchpr.purysever.com/api/v1/license` trong Info.plist (qua `project.yml`). Đây là bước cấu hình của chủ dự án; Claude/Codex **không** sửa Info.plist/Entitlements.
- Nếu không cấu hình (`MocServerURL` rỗng): app mở khóa dùng ngay, không cần mã (theo thiết kế hiện hành). Không còn dùng domain giả làm cờ "chưa cấu hình".
- Client POST tới `<MocServerURL>/activate` và `<MocServerURL>/check` → khớp `/api/v1/license/activate` và `/api/v1/license/check` (alias của verify).

## 2. Contract request/response
- Request: `{ device, key }` (giữ nguyên như cũ). Có thể kèm `appVersion`, `osVersion`, `info` (thông tin máy, xem [LICENSE-API](LICENSE-API.md)). App từ 0.36 gửi cả ba khi kích hoạt và xác minh.
- Response: tối thiểu `{ valid, expires }` (giữ tương thích ngược — server trả `expires` epoch giây; license vĩnh viễn → epoch xa). Bổ sung: `reason, perpetual, expiresAt, maxDevices, deviceCount, licenseId, issuedAt, signature, kid`.

## 3. Cổng truy cập (gate) — không đổi bản chất
Truy cập chỉ được cấp khi `valid == true` và `expires` còn hạn. Logic mới chỉ **siết thêm**:
- `LicenseVerifier.expiry(...)` (hàm thuần, kiểm thử được):
  - `signature`+`kid` có mặt và hợp lệ → chấp nhận.
  - có mặt nhưng **sai** → từ chối (không rơi về gate lỏng hơn).
  - `kid` lạ hoặc không có chữ ký → rơi về gate `valid+expires` (không cấp thêm tin cậy).
- Canonical payload khớp server: khóa sắp xếp tăng, compact, `deviceHash` = SHA-256 hex của `device`.

## 4. Xác minh chữ ký
- `LicenseKeys` actor tải `/keys` (chỉ HTTPS), parse Ed25519 SPKI, cache theo `kid`.
- Dùng CryptoKit `Curve25519.Signing` (iOS 15+). Không thư viện bên thứ ba, không FFI.

## 5. Lỗi & ổn định
- HTTP 5xx → `LicenseServiceError.unavailable`: **không crash**, giữ phiên hợp lệ sẵn có qua `LicensePolicy.preserveView`.
- Lỗi transport (mất mạng, timeout, DNS…) → giữ phiên theo `LicensePolicy` như trước.
- `reason` (invalid/expired/revoked/locked/device_limit/device_unknown) → thông báo rõ (VI + EN), không bao giờ cấp truy cập.

## 6. Kiểm thử
- Swift: `tests/native/XtouchPRTests.swift` — chữ ký đúng → chấp nhận; chữ ký giả → từ chối; không chữ ký → gate valid+expires; perpetual; ánh xạ reason. (Thuần, không mạng/Keychain.)
- Server: `license-server/test/engine.test.ts` khẳng định canonical JSON compact + khóa-sắp-xếp khớp định dạng `JSONSerialization(.sortedKeys)` để client dựng lại đúng byte.

## 7. Điểm từng là lỗi (đã sửa khi review chéo)
- Server phải trả `licenseId` để client dựng canonical payload — nếu thiếu, mọi license hợp lệ bị từ chối sau khi client lấy khóa.
- `expires_at` phải chuẩn hóa ISO-8601 tại nguồn — `node-postgres`/`pg-mem` trả `Date`, khiến chuỗi ký khác phía client. Đã chuẩn hóa hai phía ký cùng byte.

## 8. Giới hạn nền tảng
Xác minh chạy trong hộp cát iOS, không vượt cơ chế bảo mật hệ thống. Không có chống gỡ rối/jailbreak ở mức vượt API chính thức.
