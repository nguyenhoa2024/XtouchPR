# FIRST-LAUNCH-CHECKLIST — vòng đời & khởi tạo (§6)

> Trạng thái: SOURCE-READY. Entry `iOS/Moc.swift` `@main MocApp`. Không compile
> được trên Linux (no macOS/Xcode) → mọi dòng Swift = SOURCE-READY / DEVICE-TEST-PENDING.

## Mô hình thư mục: tạo theo nhu cầu (có chủ đích)

XtouchPR KHÔNG tạo sẵn loạt thư mục rỗng lúc mở lần đầu. Lý do: tab **Tệp** duyệt
thẳng `Documents/` (`Explorer.home`); loạt thư mục rỗng sẽ làm rối trình duyệt file.
Thay vào đó thư mục được tạo **khi cần**, idempotent, và luôn crash-safe:

- `Explorer.home` = `Documents/` (fallback `NSTemporaryDirectory()` nếu container
  không truy cập được → **không crash** khi thiếu thư mục, `iOS/Explorer.swift:96`).
- Tạo thư mục khi người dùng tạo folder (`Explorer.swift:171`), khi engine gọi
  `file.mkdir`, khi Scheduler ghi file (`Scheduler.swift:277`,
  `withIntermediateDirectories: true`), khi giải nén (`DocumentArchive.swift`).

## Checklist vòng đời (cần DEVICE-TEST khi có .tipa)

| Giai đoạn | Cơ chế hiện có | Phân loại |
|---|---|---|
| Cài lần đầu | TIPA qua TrollStore (thủ công) | DEVICE-TEST-PENDING |
| Mở app lần đầu | `MocApp.init()`: CrashMarkers.install + BGScheduler.register | SOURCE-READY |
| Khởi tạo thư mục | theo nhu cầu, fallback tmp (không crash) | SOURCE-READY |
| Khởi tạo Lua Engine | `lua_newstate(mem_alloc)` + `lua_gc(LUA_GCGEN)` + mở libs + PRELUDE | SOURCE-READY, Linux TEST-PASS |
| Load Resources | `app.bundle_path()` RO; Vision cho OCR (không model file) | SOURCE-READY / DEVICE-TEST-PENDING |
| Chạy script | `moc_auto_run` (sandbox mem 256MiB, GC gen) | SOURCE-READY, Linux TEST-PASS |
| Dừng script | cờ dừng hợp tác + timeout (kiểm ở stress/stability test) | SOURCE-READY, Linux TEST-PASS |
| Đóng app / vào nền | `scenePhase` → dừng Scheduler/WebControl; BGTask nếu đã xác minh | SOURCE-READY |
| Mở lại app | đọc license từ Keychain; `Documents` giữ nguyên | SOURCE-READY |
| Khởi động lại iPhone | dữ liệu trong `Documents`/`Library` bền vững | DEVICE-TEST-PENDING |
| Cập nhật phiên bản | `Documents`/`Library` (trừ Caches) được iOS giữ | DEVICE-TEST-PENDING |
| Bảo toàn dữ liệu | mọi dữ liệu người dùng trong `data_path` | SOURCE-READY |
| Khôi phục cấu hình | UserDefaults (`@AppStorage`) + Keychain | SOURCE-READY |
| Xử lý thiếu tài nguyên | fallback tmp; `file.*` trả lỗi rõ; không crash | SOURCE-READY |

## Không crash khi thiếu

- Thiếu thư mục: Explorer fallback tmp; `file.*`/`createDirectory(intermediates:true)`.
- Thiếu module: `require` module không hỗ trợ → lỗi rõ (không crash engine).
- Đường dẫn không tồn tại: `file.read` trả `(nil, strerror)`; không abort.
- BGTask chưa khai định danh: `register()` tự bỏ qua an toàn (`Moc.swift:46`).

## DEVICE-TEST
Tất cả dòng DEVICE-TEST-PENDING chờ `.tipa` cài trên iPhone (cần macOS/Xcode +
"DUYỆT BUILD TIPA"). Script tự kiểm: `tests/device/selftest.lua`,
`tests/device/stability.lua`.
