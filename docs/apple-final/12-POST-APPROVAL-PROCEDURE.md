# 12 — POST-APPROVAL PROCEDURE (sau khi Apple cấp quyền)

> Việc chủ dự án làm trên macOS. Claude KHÔNG sửa `Entitlements.plist`, KHÔNG xuất TIPA khi chưa có lệnh. Chi tiết: `docs/apple-submission/20-POST-APPROVAL-PROCEDURE.md`.

## Thứ tự
1. **Developer portal**: tạo/ cập nhật App ID `com.xtouchpr.XXTExplorer`; bật capability (App Groups `group.com.xtouchpr.XXTExplorer`); nếu HID được cấp, gắn vào profile.
2. **Entitlements.plist** (app + widget): thêm `com.apple.security.application-groups`; giữ/điều chỉnh HID theo quyền được cấp.
3. **project.yml**: gắn entitlements cho target; chạy XcodeGen.
4. **Dựng `opencv2.xcframework`** (device + simulator) qua script OpenCV.
5. **Compile + link native** trên Xcode; chạy **XCTest**.
6. **Ký code** (chứng chỉ Apple hoặc ldid/TrollStore) → **verify entitlement thực** trên binary đã ký (`codesign -d --entitlements`).
7. Khi chủ dự án ra lệnh **DUYỆT BUILD TIPA** → xuất **XtouchPR.tipa**.
8. **24 bài device test** trên iPhone thật (`docs/apple-submission/09-DEVICE-TEST-PLAN.md`, `tests/device/profile24.lua`) — ghi kết quả thật, không giả PASS.
9. **License Server production**: dựng PostgreSQL (16/17/18/19) + `migrate`+`seed`; cấu hình `.env` (secret thật, đổi mật khẩu admin mặc định); chạy `deploy/deploy.sh` + nginx + systemd + backup cron; đặt `MocServerURL=https://xtouchpr.purysever.com/api/v1/license`.
10. **DNS/public**: trỏ `xtouchpr.purysever.com` + TLS cert; mở firewall; bật log-rotation + monitoring.

## Kiểm sau cùng
- `codesign` entitlement khớp hồ sơ Apple.
- 24/24 device test PASS.
- License Client ↔ Server production: activate/verify round-trip thật.
