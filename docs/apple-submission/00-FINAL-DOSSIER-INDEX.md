# XtouchPR — FINAL APPLE DOSSIER INDEX (EN + VI)

> 2026-12-19 · Final Acceptance Gate passed for all feasible (non-macOS/non-device/non-Apple) work.
> Branch `build/moc-tipa`, tip `591ac25` (+ this commit). device-tested = 0. TIPA NOT exported (awaiting "DUYỆT BUILD TIPA").
> Base directory on Ubuntu (note the space in "File deb"):
> **`/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/`**

---
## EN — What to collect and send to Apple

**Acceptance status (verified):** 86/107 native APIs covered (M=0); privacy manifest matches real behavior; build/test pipeline ready for macOS; dossier synced to the 107 denominator (the old "269" figure is void). Private/HID/screen-capture entitlements and signing remain the project owner's responsibility; Claude never edited `Entitlements.plist`.

**Core submission package** (absolute paths):
| File | Purpose |
|---|---|
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/APPLE-FINAL-SUBMISSION.md` | Final technical submission (EN) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/APPLE-REQUEST-EN.md` | Entitlement request letter (EN) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/01-APPLICATION-OVERVIEW.md` | App overview |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/02-FULL-FEATURE-LIST.md` | Full feature list |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/03-ENTITLEMENT-REQUIREMENTS.md` | Entitlements needed (public/review/private) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/04-PERMISSION-JUSTIFICATION.md` | Per-permission justification |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/05-TECHNICAL-ARCHITECTURE.md` | Architecture (engine/host/OpenCV/zip) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/06-PRIVACY-AND-SECURITY.md` | Privacy & security |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/07-API-COMPATIBILITY-MATRIX.md` | API matrix (86/107) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/08-SIGNING-PROVISIONING.md` | Signing/provisioning (owner acts) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/09-DEVICE-TEST-PLAN.md` | Device test plan (not yet run) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/10-PLATFORM-LIMITATIONS.md` | Platform limitations |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/11-PERMISSION-FILE-MAP.md` | Permission→file map (real paths) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/12-PRIVACY-MANIFEST.md` | Privacy manifest rationale |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/ACCEPTANCE-CLAUDE.md` | Claude independent review sign-off |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/ACCEPTANCE-CODEX.md` | Codex independent review sign-off |

**Supporting evidence** (absolute paths):
| File | Purpose |
|---|---|
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/PARITY-AUDIT.md` | Authoritative parity denominator (107) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/ACCEPTANCE-107-API.md` | Per-function 107 API list + M=0 proof |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/Resources/PrivacyInfo.xcprivacy` | App privacy manifest (actual file) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/Resources/Widget/PrivacyInfo.xcprivacy` | Widget privacy manifest |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/Entitlements.plist` | Entitlements (owner-managed; unchanged) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/APPLE-ENTITLEMENTS-REQUIRED.md` | Entitlement checklist + D6 signing note |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/BLOCKERS.md` | Verified blockers (macOS/iPhone/Apple) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/HANDOVER.md` | Handover table |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/NATIVE-BUILD.md` | macOS native build procedure |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/scripts/native-build.sh` | macOS build script (no TIPA step) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/scripts/build-opencv-xcframework.sh` | OpenCV XCFramework build (macOS) |
| `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/ZIP-INTEGRATION.md` | zip.* integration status |

**Owner-only next steps:** build on macOS (`native-build.sh`), create App Group + widget entitlements, submit entitlement request to Apple (HID + screen capture), configure signing (strip private entitlements for App Store path per D6), run device tests (`09-DEVICE-TEST-PLAN.md`), then say **DUYỆT BUILD TIPA** to export.

---
## VI — Lấy gì và gửi Apple

**Trạng thái chấp nhận (đã xác minh):** 86/107 API native có đối ứng (M=0); privacy manifest khớp hành vi thật; pipeline build/test sẵn sàng cho macOS; hồ sơ đồng bộ mẫu số 107 (số "269" cũ đã vô hiệu). Entitlement riêng tư (HID/chụp màn hình) và việc ký là **trách nhiệm chủ dự án**; Claude KHÔNG sửa `Entitlements.plist`.

- **Gói nộp chính** và **bằng chứng hỗ trợ**: xem hai bảng EN ở trên — mọi đường dẫn là **đường dẫn tuyệt đối trên Ubuntu** của chính máy này, lấy trực tiếp để gửi.
- **Thư mục gốc:** `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/`
- **Hai chữ ký review độc lập:** `.../docs/apple-submission/ACCEPTANCE-CLAUDE.md` (điều kiện 1-4,7-8) + `.../ACCEPTANCE-CODEX.md` (điều kiện 5-6).
- **Danh sách từng API + chứng minh M=0:** `.../docs/ACCEPTANCE-107-API.md`.

**Việc chỉ chủ dự án làm được:** build trên macOS (`native-build.sh`), tạo App Group + entitlement widget, gửi hồ sơ xin entitlement cho Apple (HID + chụp màn hình), cấu hình ký (strip entitlement riêng tư cho đường App Store theo phát hiện D6), chạy device-test (`09-DEVICE-TEST-PLAN.md`), rồi ra lệnh **DUYỆT BUILD TIPA** để xuất gói.

> Lưu ý đường dẫn có dấu cách ("File deb") — khi dùng trong terminal hãy đặt trong dấu nháy: `"/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/..."`.
