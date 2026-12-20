# 10 — BUILD READINESS

> Chi tiết: `docs/apple-submission/19-BUILD-READINESS.md`, `08-SIGNING-AND-PROVISIONING.md`.

## Khả thi trên Linux hiện tại (✅ xong)
- Biên dịch chặt engine C `-Wall -Wextra -Werror` (trong regression).
- Lua 5.4.7 + LPeg + minizip-ng biên dịch tĩnh; ZIP backend chạy (OpenSSL trên Linux).
- Swift parse toàn bộ; release-validate (bridge, overlay spec, NativeTests).
- `project.yml` (XcodeGen) đầy đủ 4 target (Moc, MocWidget, …), deployment target **iOS 15.0**.
- OpenCV 4.10.0 pin + verify SHA-256; script build xframework.

## Cần macOS/Xcode (⛔ blocker môi trường)
- `xcodebuild` / XcodeGen sinh project + compile native iOS.
- Dựng `opencv2.xcframework` (device + simulator slices).
- Chạy XCTest.
- Ký code + nhúng entitlement (ldid/TrollStore hoặc chứng chỉ Apple) + verify entitlement thực trên binary.
- Xuất **XtouchPR.tipa** — CHỈ khi chủ dự án ra lệnh **DUYỆT BUILD TIPA**.

## Cần Apple / chủ dự án
- Phê duyệt entitlement (HID private — không chắc được cấp).
- App ID + capability (App Group) trong Developer portal.
- Provisioning profile.

## Trạng thái
Mọi bước **không cần macOS** đã xong & xanh. Build/ký/xframework/XCTest/TIPA chờ macOS. Không nâng "READY" khi chưa có bằng chứng chạy trên thiết bị.
