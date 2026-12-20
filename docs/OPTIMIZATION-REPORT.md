# Optimization Report — XtouchPR (engine + runtime)

> 2026-12-19 · Phần engine/Lua/native/runtime-path: Claude. Phần resource/app-size/web: Codex (`RESOURCE-PARITY.md`/`PACKAGE-CONTENT-MANIFEST.md`). Không xoá chức năng cũ để giảm dung lượng.

## 1. Cấu trúc thư mục runtime (directive §6)
- App chỉ dùng đường dẫn iOS cho phép: `Bundle.main.bundlePath` (RO), `Documents/` (`data_path`, RW), `NSTemporaryDirectory()` fallback. Không giả định quyền truy cập đường hệ thống (`/var`, `/private` của bản gốc jailbreak).
- `data_path` = Documents (`AppInfo.swift:49`), `Explorer.home` = Documents fallback tmp (`Explorer.swift:96`), TLS cert tại Documents (`WebTLS.swift:20`).
- **`require` sandbox**: không `package.path`/`cpath` đĩa → không có lỗ "module ở đường dẫn cũ không tìm thấy". Script bản gốc dùng đường `/var/.../1ferver/lua/...` KHÔNG áp dụng; migration path = N/A (app sandbox mới, không kế thừa jailbreak layout).
- **Migration**: không cần — app chạy sandbox riêng, không đọc layout jailbreak cũ. Ghi rõ: KHÔNG giả định quyền hệ thống.

## 2. Tối ưu Lua runtime / engine
- PRELUDE in-source **380 dòng** biên dịch thẳng vào binary (không I/O đĩa khi khởi động → khởi động nhanh, không lộ script).
- **52 host hook `@_cdecl`** — ranh giới C↔Swift tối thiểu, gọi trực tiếp, không reflection.
- **Quản lý bộ nhớ**: `lua_gc(LUA_GCCOLLECT)` tại các điểm sau thao tác ảnh/giải nén lớn (AutoBridge.c:312/1619/1657/1682/1867) để trả RAM sớm; ngân sách ảnh `IMG_MAX_BYTES`/`IMG_RUN_BUDGET` chặn phình bộ nhớ native.
- **Mô hình sở hữu P2a**: tạo userdata rỗng (metatable set, handle NULL) TRƯỚC host call → `__gc` giải phóng buffer kể cả khi Lua OOM longjmp → không leak.

## 3. Chống tài nguyên độc hại
- ZIP budgets: `ZIP_MAX_ENTRY_BYTES=64MiB`, `ZIP_MAX_TOTAL_BYTES=256MiB`, `ZIP_MAX_ENTRIES=20000` (AutoBridge.c:2622-2624) → chống zip-bomb; `zip_safe_join` chống zip-slip.

## 4. Bằng chứng không leak/crash/UB (Linux)
| Kiểm tra | Công cụ | Kết quả |
|---|---|---|
| Memory leak + use-after-free | ASan trên dataapi/cvapi/zipapi/stress/apicover | **0 leak, 0 UAF** |
| Undefined behavior | UBSan cùng bộ | **0 UB** |
| Dùng-sau-đóng (zip/handle) | zipapi.c | PASS (raise có kiểm soát) |
| Chạy lâu / lặp nặng | stress.c | PASS |
| iOS 15 API availability (Swift) | swiftparse (42 file) | PARSE OK |

> **Giới hạn**: tất cả là Linux logic/syntax. Tốc độ khởi động thật, RAM/CPU trên thiết bị, resource cleanup khi app background → **device-tested=0**, đo sau native build (xem `09-DEVICE-TEST-PLAN.md`).

## 5. Giảm phụ thuộc dư thừa
- Không nhúng onnxruntime(20M)/tess(7.6M)/openssl(2.4M)/ev/lpeg → giảm ~30M+ so với bản gốc, giữ nguyên chức năng trong phạm vi (OCR qua Vision, TLS qua CryptoKit).
- Không nhân đôi dữ liệu: xem Codex `OCR-MODEL-AUDIT.md` (không bundle tessdata trùng Vision) + `RESOURCE-PARITY.md`.
- **Không xoá chức năng** để giảm size — chỉ loại thư viện cho tính năng ngoài phạm vi.

## 6. Việc đo sau build (chưa làm được trên Linux)
Cold-start ms, peak RSS, CPU khi touch-loop, leak Instruments, long-run 24h, app bundle size thực. → macOS/thiết bị; ghi `BLOCKERS.md`.
