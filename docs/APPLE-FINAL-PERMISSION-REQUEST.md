# APPLE-FINAL-PERMISSION-REQUEST — hồ sơ xin quyền cuối (2026-12-20)

> **Phạm vi & ranh giới.** Tài liệu này do Claude lập để CHỦ DỰ ÁN dùng khi làm việc với Apple.
> Claude **KHÔNG** tự sửa `Entitlements.plist`, **KHÔNG** tự cấp/mở rộng quyền, **KHÔNG** khẳng định Apple sẽ cấp
> bất kỳ private entitlement nào. Việc xin quyền, chọn hồ sơ phân phối (App Store / Developer Enterprise /
> sideload-TrollStore), và cấu hình capability trên developer.apple.com là việc của chủ dự án.
> Mỗi API phụ thuộc quyền đều **degrade an toàn** (trả lỗi Lua gọn, không crash) khi thiếu quyền.

## 0. Ba mức phân loại
- **A — KHÔNG cần quyền đặc biệt / chỉ cần usage-string (Info.plist):** đã/đang triển khai NGAY (public API). Không chờ Apple.
- **B — Cần capability công khai (bật trên Developer portal + ký provisioning):** chủ dự án bật, không phải private.
- **C — Cần private entitlement / cơ chế không công khai:** Apple App Store **không cấp**; chỉ khả thi qua sideload/TrollStore (entitlement tuỳ ý) hoặc hồ sơ đặc biệt. Ghi rõ là **giới hạn nền tảng**.

---

## 1. Nhóm A — API công khai (đã triển khai, chỉ cần usage-string)

| API | Quyền | Entitlement id | Cơ chế Apple cấp | Tệp cấu hình | Trạng thái |
|---|---|---|---|---|---|
| `utils.qr_encode` | — (không cần) | — | — | — | ✅ code C+Swift (CoreImage). device-tested=0 |
| `utils.add_contacts` / `remove_all_contacts` | Contacts (runtime prompt) | — | `NSContactsUsageDescription` + prompt khi chạy | `project.yml` → `targets.Moc.info.properties` | ✅ đã thêm usage-string |
| `utils.open_code_scanner` / `close_code_scanner` | Camera (runtime prompt) | — | `NSCameraUsageDescription` + prompt | `project.yml` | ✅ đã có usage-string (mở rộng cho QR) |
| `utils.video_to_album` | Photos add (runtime prompt) | — | `NSPhotoLibraryAddUsageDescription` + prompt | `project.yml` | ✅ đã có usage-string |
| `webview.show/eval/frame/hide/destroy` | — (WKWebView) | — | — | — | ✅ code C+Swift |
| `app.open_url` / `can_open` | — | — | `LSApplicationQueriesSchemes` (cho can_open) | `project.yml` | ✅ có |
| `thread.*`, `timer.*`, `sys.net_time`, `cloud_ocr.*`, `utils.launch_args`, `ftp.*` | — | — | — | — | ✅ thuần public, test Linux |

> **Nhóm A KHÔNG chờ Apple.** `Info.plist` usage-string là khoá Info.plist (được phép sửa qua `project.yml`),
> **KHÔNG** phải `Entitlements.plist`. Runtime permission do người dùng cấp trong hộp thoại hệ thống.
> Trạng thái code: `SOURCE-READY`. Swift host (`iOS/HostFeatures.swift`) **chưa build/parse** trên môi trường này
> (iOS-only import, không có macOS/Xcode) → **device-tested = 0/24**. C binding + nhánh degrade đã test trên Linux.

## 2. Nhóm B — capability công khai (chủ dự án bật trên portal)

| Năng lực | Capability / Entitlement id | Cơ chế Apple | Tệp cấu hình sau khi cấp | Dùng cho |
|---|---|---|---|---|
| Chia sẻ dữ liệu Widget | App Groups — `group.com.xtouchpr.XXTExplorer` | Bật "App Groups" trên portal + provisioning | `Entitlements.plist` (**chủ dự án**), `project.yml` App Group id | `MocWidget` đọc/ghi chung |
| (tuỳ chọn) Background refresh | `UIBackgroundModes: [fetch, processing]` + `BGTaskScheduler…Identifiers` | khoá Info.plist (không entitlement) | `project.yml` (đã có) | Scheduler nền |

## 3. Nhóm C — private entitlement / cơ chế không công khai (GIỚI HẠN NỀN TẢNG)

| Nhóm API gốc | Entitlement / cơ chế | Tại sao App Store không cấp | Khả thi khi nào |
|---|---|---|---|
| `touch.*`, `key.{down,up,press}`, `accelerometer.simulate/shake` | `com.apple.private.hid.client.event-dispatch`, `…service-protected` | Private HID injection — Apple **không** cấp cho app phân phối công khai | Chỉ sideload/**TrollStore** (entitlement tuỳ ý) hoặc hồ sơ nội bộ đặc biệt |
| `screen.{snapshot,image,color,find_*}`, `vocr.*` (chụp màn hình app khác / toàn hệ thống) | ReplayKit toàn hệ thống / private screen-capture (`platform-application`, `QuartzCore.secure-mode`) | Chụp ngoài phạm vi app bị sandbox chặn | Sideload/TrollStore; hoặc giới hạn chụp **trong app** (ReplayKit in-app, công khai) |
| `key.send_text` (IME bơm văn bản toàn cục) | Keyboard extension / IME private | Bơm text ngoài app không công khai | Keyboard extension (giới hạn) hoặc sideload |

> Hai khoá HID ở `Entitlements.plist` hiện tại **chỉ hiệu lực khi cài qua TrollStore**; đây là **khai báo**, không vô hiệu hoá bảo mật.
> Danh sách đầy đủ 54 PLATFORM-LIMIT + 23 APPLE API xem `docs/MISSING-FUNCTIONS.md`, `docs/apple-final/04-APPLE-ENTITLEMENT-MATRIX.md`.

---

## 4. QUY TRÌNH SAU KHI APPLE/CHỦ DỰ ÁN CẤP QUYỀN
1. **Nhóm A:** không cần chờ — usage-string đã có; chỉ cần build + người dùng bấm "Cho phép".
2. **Nhóm B (App Group):** chủ dự án bật trên portal → cập nhật `Entitlements.plist` (khoá `com.apple.security.application-groups`) + id trong `project.yml` → `xcodegen` → build.
3. **Nhóm C (private):** chỉ nếu chọn hồ sơ sideload/TrollStore. Chủ dự án tự thêm entitlement vào `Entitlements.plist`; Claude **không** chạm tệp này.

## 5. GIỚI HẠN KHÔNG THỂ GIẢI QUYẾT BẰNG CODE (trung thực)
- **device-tested = 0/24**: không có macOS/Xcode/iPhone trong môi trường phát triển hiện tại → mọi Swift host **chưa** được build/chạy trên thiết bị.
- Nhóm C phụ thuộc hoàn toàn quyết định phân phối + Apple; **không** vượt được bằng code.
- Cloud OCR mặc định **data-control = tắt** (endpoint nil) → chỉ bật khi người dùng cấu hình (không gửi dữ liệu ra ngoài khi chưa đồng ý).

> Build TIPA chỉ khi có lệnh **DUYỆT BUILD TIPA**. Tài liệu này không phải lệnh build.
