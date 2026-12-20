# FINAL HANDOVER — XtouchPR (bàn giao cuối, §10)

> 2026-12-20 · HEAD `cb8ea22` · branch `build/moc-tipa` · LOCAL only (chưa push). device-tested **0/24** · **CHƯA READY** · TIPA chưa xuất.
> Base Ubuntu: `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/`

## 1. Chức năng hiện có (feasible, đã hiện thực 123/123)
Automation engine Lua 5.4 (tap/swipe/key/screen/find_color/find_image/ocr/wait); namespaces `screen/image/cv/color/file/string/table/json/plist/crypto/base64/zip/sys/device/app/thread/timer/dialog/clipboard/pasteboard/http/utils` + module `lpeg`/`re`; **ZIP mật khẩu + AES-256** (minizip-ng); plist 2-format; JSON/base64; crypto digest/hmac/pbkdf2 (+ AES-CBC/ECC host); OpenCV phần C thuần + host nâng cao; OCR Vision; Editor/Studio, Explorer, Scheduler + BackgroundScheduler, Widget, Web Control (NWListener TLS :46980), Remote Control (XXTouch LAN client), Dialog/Clipboard, CrashMarkers. Chi tiết: `02-FEATURE-LIST.md`, `15-FUNCTIONAL-COMPLETION.md`, `14-LUA-SDK-COMPATIBILITY.md`.

## 2. Chức năng còn giới hạn (17 API Platform/Private — không có API công khai tương đương)
`app.quit/run/uninstall/is_running/all_procs/input_text` · `device.udid/serial_number/lock_screen/front_orien` · `sys.kill/killall/nohup/port/signal/task` · `touch.on` · + chụp màn hình app khác (hoãn). Chi tiết + trích dẫn Apple: `10-PLATFORM-LIMITATIONS.md`, `docs/PLATFORM-PRIVATE-AUDIT.md`, `18-KNOWN-LIMITATIONS.md`.

## 3. Quyền cần Apple xem xét
- **Chỉ 1 nhóm cần Apple cân nhắc đặc biệt:** entitlement HID private `com.apple.private.hid.client.event-dispatch` + `...service-protected` (bơm chạm/phím). **Không khẳng định Apple sẽ cấp** — chủ dự án quyết định đường ký/phân phối (TrollStore/ldid hoặc thỏa thuận riêng).
- Còn lại: App Group (capability tiêu chuẩn), usage descriptions (user cấp), background modes (Info.plist) — **không cần Apple xét duyệt**.
- Chi tiết: `03-ENTITLEMENT-REQUIREMENTS.md`, `04-ENTITLEMENT-JUSTIFICATION.md`.

## 4. Đường dẫn chính xác file khai báo quyền
| File | Đường dẫn | Loại |
|---|---|---|
| Entitlements (app) | `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/Entitlements.plist` | [SRC] owner |
| XcodeGen spec | `.../Moc/project.yml` (+ `project.native.yml`) | [SRC] |
| Info.plist (app/widget) | `.../Moc/Generated/Info.plist`, `Generated/MocWidget-Info.plist` | [GEN] build |
| Entitlements (widget) | *(chưa có — owner tạo)* | [SRC] |
| Privacy manifests | `.../Moc/Resources/PrivacyInfo.xcprivacy`, `.../Resources/Widget/PrivacyInfo.xcprivacy` | [SRC] |
| Signing/Provisioning | `project.yml → settings` (chưa đặt team) + profile ngoài repo | [SRC] owner |

Đầy đủ: `APPLE-PERMISSION-CONFIGURATION.md`, `11-PERMISSION-FILE-MAP.md`.

## 5. Hồ sơ tiếng Anh gửi Apple
`APPLE-FINAL-SUBMISSION-EN.md` + `APPLE-ENTITLEMENT-REQUEST-EN.md` (+ 20 doc `01`–`20`).

## 6. Hồ sơ tiếng Việt đối chiếu
`APPLE-FINAL-SUBMISSION-VI.md` + `APPLE-ENTITLEMENT-REQUEST-VI.md`.

## 7. Báo cáo kiểm thử cuối
`17-TEST-REPORT.md` + `16-SECURITY-AUDIT.md`: regression **17/17 PASS** (exit 0), ASan+UBSan **sạch**, strict `-Werror` sạch, swiftparse PASS, release-validate PASS, differential plistlib/json/base64 khớp. Native/iPhone **chưa chạy** (0/24).

## 8. Commit HEAD cuối
`cb8ea22` trên `build/moc-tipa`. Chuỗi FINAL: `2bc0946 → 7972f0c → 806e788 → cb8ea22` (+ V7: `683d4e2…b872ef7`). **Entitlements.plist: 0-line diff toàn bộ.** Tree sạch.

## 9. Blocker còn lại (thuần môi trường/chủ dự án)
- macOS/Xcode: native compile/link, XcodeGen, build opencv2.xcframework, XCTest.
- iPhone: 24 device test, benchmark CPU/RAM/tốc độ/ổn định.
- Apple: phê duyệt entitlement HID (nếu theo đường đó), cấu hình App ID/capability/provisioning/ký.
- Lệnh: **DUYỆT BUILD TIPA** (chỉ chủ dự án) để xuất `.tipa`.
Chi tiết: `BLOCKERS.md`, `19-BUILD-READINESS.md`.

## 10. Quy trình sau khi Apple phê duyệt
`20-POST-APPROVAL-PROCEDURE.md`: verify quyền cấp → App ID/capability → entitlement → provisioning → native compile/link → verify chữ ký+entitlement thực → (DUYỆT BUILD TIPA) → build → 24 device test → đo CPU/RAM/tốc độ/ổn định → xử lý lỗi → xác nhận production.

## 11. License Server (mới, bàn giao kèm)
- Mã nguồn `license-server/` (Node 24 + TS + Express + PostgreSQL; test nhanh `pg-mem`, test production-fidelity trên **PostgreSQL 19 THẬT**). Backend engine/DB/auth/API/security + UI admin/khách hàng (SPA, không icon/CDN, Sáng/Tối, VI/EN).
- Test: **28/28** (16 pg-mem nhanh: engine + HTTP + CSRF/RBAC/ký + tương thích client cũ; **12 PostgreSQL 19 THẬT**: migration/transaction/đua device-limit N=25/pool/200-verify-627ms/index/backup-restore/persistence); `npm audit` 0 lỗ hổng; boot `127.0.0.1:8600` OK; UI phục vụ mọi route; 22 ảnh UI thực tế.
- Tích hợp client iOS: `LicenseVerifier.swift` (xác minh Ed25519, fail-safe) + test thuần; swiftparse OK; không phá contract cũ.
- Triển khai Ubuntu: `license-server/deploy/` (systemd, nginx, deploy/rollback/backup/restore) — **chưa public, chưa đổi DNS**.
- Tài liệu: `docs/LICENSE-*.md`, `docs/UBUNTU-DEPLOYMENT.md`, `docs/UI-*.md`, hồ sơ Apple 21–27.
- Chủ dự án cần: đặt `MocServerURL=https://xtouchpr.purysever.com/api/v1/license`, cấu hình `.env` (secret thật), DNS/TLS, đổi mật khẩu admin mặc định, xác minh trên PostgreSQL thật.

---
**Trạng thái:** Hoàn thành toàn bộ phần kỹ thuật + hồ sơ khả thi trên Linux (gồm License Server test local). Chờ chủ dự án: nộp hồ sơ Apple, cấu hình quyền được cấp, triển khai/duyệt public License Server, ra lệnh DUYỆT BUILD TIPA.
