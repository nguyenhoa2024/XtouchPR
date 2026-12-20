# 26 — Tích hợp License Client (iOS)

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Tóm tắt phục vụ xét duyệt. Chi tiết: [docs/LICENSE-CLIENT-INTEGRATION.md](../LICENSE-CLIENT-INTEGRATION.md), [LICENSE-CLIENT-INTEGRATION-NOTES.md](../LICENSE-CLIENT-INTEGRATION-NOTES.md).

## Cách app tích hợp
- Client gửi `{device, key}` qua HTTPS tới `https://xtouchpr.purysever.com/api/v1/license` (đặt ở `MocServerURL`).
- Nhận `{valid, expires, …}`; chỉ mở khóa khi hợp lệ và còn hạn.
- Xác minh chữ ký Ed25519 của phản hồi bằng CryptoKit (iOS 15+), public key lấy ở `/api/v1/license/keys`.

## Tính chất
- **Không phá contract cũ**: vẫn `{device,key}` → `{valid,expires}`; chỉ bổ sung trường mới.
- **Không vô hiệu hóa xác minh** ở production.
- **Fail-safe**: lỗi máy chủ (5xx) hoặc mất mạng không làm crash app; phiên hợp lệ sẵn có được giữ theo `LicensePolicy`.
- Nếu máy chủ không cấu hình: app mở khóa dùng ngay (theo thiết kế), không phụ thuộc máy chủ.

## Quyền & giới hạn nền tảng
- Chỉ dùng mạng (NSLocalNetworking không cần cho máy chủ công khai; dùng HTTPS Internet chuẩn).
- Không vượt cơ chế bảo mật iOS; không chống gỡ rối ở mức vượt API chính thức.
- Không cần entitlement đặc biệt của Apple cho việc tích hợp license.

## Kiểm thử
- `tests/native/XtouchPRTests.swift` (logic thuần): chữ ký đúng/giả, không chữ ký, perpetual, ánh xạ reason.
- Server: `license-server/test` khẳng định canonical JSON khớp để client dựng lại đúng byte.
- Chưa kiểm thử trên iPhone thật (blocker macOS/Xcode).
