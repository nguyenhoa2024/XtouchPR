# Lua module — Kiểm toán (bản gốc ↔ XtouchPR)

> 2026-12-19 · `1ferver/lua/` = **113 file .lua** (thư viện bên thứ ba). Đây KHÔNG phải mẫu số API. API native của app = 16 namespace C/host (xem `docs/PARITY-AUDIT.md`), các module này chỉ là thư viện Lua mà *script bản gốc* require. "File tồn tại ≠ module đã hoạt động."

## Lua runtime & chuẩn (XtouchPR)
- **Runtime:** Lua **5.4** (xác nhận qua `lua_newuserdatauv`/`luaL_setmetatable`/`lua_toclose` trong AutoBridge.c).
- **Thư viện chuẩn mở:** `_G, string, table, utf8, math, coroutine, os` (có kiểm soát), `io` (hạn chế). `luaL_requiref` ở AutoBridge.c:2791+.
- **`require` SANDBOX:** chỉ tra `package.preload` nội bộ — **KHÔNG nạp .lua/.so từ đĩa** (chặn thực thi mã ngoài như http.lua). `package.path`/`cpath` không dùng → xem `docs/RESOURCE-PARITY.md`/§runtime path trong `OPTIMIZATION-REPORT.md`.
- **Module cấp qua preload (back bằng năng lực native THẬT):** `lfs`, `posix.unistd`, `posix.sys.stat`, `posix.time`, `posix.stdlib`, `posix.syslog`, `posix` (gộp). Hàm không ánh xạ được năng lực thật thì KHÔNG cấp → `require` lỗi rõ ràng (không giả lập).

## Phân loại 113 module theo mục đích & quyết định
| Nhóm (số file) | Module | require phụ thuộc | Quyết định XtouchPR | Lý do |
|---|---|---|---|---|
| **Mạng/remote-control (≈60)** | socket(6), socket.lua, websocket(15), websocket.lua, copas(7), copas.lua, mqtt(14), cURL(3), cURL.lua, ssl(1), ssl.lua, https.lua, ltn12.lua, mime.lua, mbox.lua, sz.lua, spawn(2), no_os_execute.lua | socket, ssl(openssl), ev, ffi | **TỪ CHỐI / ngoài phạm vi** | Hạ tầng cho server điều khiển từ xa (http.lua = RCE). XtouchPR không chạy; WebControl là panel cục bộ TLS native. |
| **FFI (2)** | alien.lua, (objc binding) | ffi/objc | **TỪ CHỐI** | FFI nạp binary tuỳ ý → vượt sandbox; biên bản từ chối `alien`. |
| **Debugger (3)** | LuaPanda.lua, mobdebug.lua, coxpcall.lua(dep) | socket | **Dev-only, không ship** | Remote debug qua socket; không cần trong app phát hành. |
| **ML / OCR captcha (9)** | yolo_backend_common/coreml/onnx/profile_runtime/tracker.lua, paddleocr_onnx.lua, ddddocr.lua, captcha_recognizer.lua, dm.lua | onnxruntime, ffi | **Thay bằng Vision / ngoài phạm vi** | Pipeline ML-captcha nặng (onnx 20M); OCR cơ bản dùng Apple Vision `screen.ocr`. |
| **Parser PEG (2)** | re.lua, relabel.lua | lpeg/lpeglabel(.so) | **lpeg+re: ĐÃ EXPOSE** (LPeg 1.1.0 MIT nhúng tĩnh, `require('lpeg')`/`require('re')`, test `tests/lpeg.c`). relabel/lpeglabel: chưa (xung đột ký hiệu — xem DEPENDENCY-SECURITY). | Người dùng viết parser PEG trong script được. |
| **XML/YAML (6)** | slaxml.lua, slaxdom.lua, lyaml(4) | — / libyaml | **Không cần** | App dùng `json.*` native + `plist` host; không parse XML/YAML trong script. |
| **Tiện ích pure-Lua (≈11)** | binaryheap.lua, timerwheel.lua, date.lua, serpent.lua, path(15), path.lua, XXTEnv.lua, CPDMsgCenter.lua, alerthelper.lua, showUI.lua | — | **Không ship (khả thi nếu cần)** | Thuần Lua, có thể nhúng nếu script người dùng cần; hiện API native đã đủ (timer native, json thay serpent, đường dẫn qua `file.*`). Không phải "thiếu" — không nằm trong bề mặt API cam kết. |
| **posix (9)** | posix/* | — | **Một phần đã cấp** qua preload | Phần ánh xạ được năng lực thật đã cấp; phần còn lại không giả lập. |

## Số lượng chính xác
- Tổng module/file Lua bản gốc: **113**
- Module cấp qua preload native: **7 khoá** (lfs + 6 posix) — back bằng năng lực thật, **I&T**
- Module TỪ CHỐI (chính sách): FFI(alien/objc), toàn bộ remote-control socket stack khi dùng cho http.lua
- Module ngoài phạm vi (mạng/ML/debug/parser/xml): phần lớn 113
- **Module "thiếu khả thi" (M): 0** — không module nào là API native cam kết mà app bỏ sót; tất cả là thư viện cho tính năng đã loại theo phạm vi/chính sách hoặc đã thay thế.

## Kiểm tra "có source nhưng chưa load"
Trong XtouchPR, mọi API đến từ C/host native + PRELUDE in-source (biên dịch vào binary), KHÔNG có file .lua rời cần runtime load. Do `require` chỉ tra preload, không có module "có file nhưng runtime không thấy". Tham số/trả về/UTF-8/error-handling/memory của tầng native đã test ở `tests/` (auto/dataapi/zipapi/stress/apicover) + ASan/UBSan.
