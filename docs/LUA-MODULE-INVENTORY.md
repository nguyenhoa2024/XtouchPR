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
| **Mạng/remote-control (≈60)** | socket(6), socket.lua, websocket(15), websocket.lua, copas(7), copas.lua, mqtt(14), cURL(3), cURL.lua (nay có thật: docs/EXTLIBS.md mục 3.5), ssl(1), ssl.lua, https.lua, ltn12.lua, mime.lua, mbox.lua, sz.lua, spawn(2), no_os_execute.lua | socket, ssl(openssl), ev, ffi | **TỪ CHỐI / ngoài phạm vi** | Hạ tầng cho server điều khiển từ xa (http.lua = RCE). XtouchPR không chạy; WebControl là panel cục bộ TLS native. |
| **FFI (2)** | alien.lua, (objc binding) | ffi/objc | **TỪ CHỐI** | FFI nạp binary tuỳ ý → vượt sandbox; biên bản từ chối `alien`. |
| **Debugger (3)** | LuaPanda.lua, mobdebug.lua, coxpcall.lua(dep) | socket | **LuaPanda: ĐÃ CẤP trong phiên gỡ lỗi** (FA25, 3.3.1 upstream nhúng — không lấy bản trong gói gốc) qua `POST /api/script/<p>/debug`; `socket.core` (LuaSocket 3.1.0) cũng CHỈ có trong phiên đó. mobdebug/coxpcall: không cấp | Script chạy thường vẫn KHÔNG có `socket`/`LuaPanda` (`require` báo lỗi) — xem `docs/DEBUGGER.md`. |
| **ML / OCR captcha (9)** | yolo_backend_common/coreml/onnx/profile_runtime/tracker.lua, paddleocr_onnx.lua, ddddocr.lua, captcha_recognizer.lua, dm.lua (**dm.lua: ĐÃ CẤP** qua `require("dm")` — FA17, `docs/MATRIX-DICT-DM.md`) | onnxruntime, ffi | **Thay bằng Vision / ngoài phạm vi** | Pipeline ML-captcha nặng (onnx 20M); OCR cơ bản dùng Apple Vision `screen.ocr`. |
| **Parser PEG (2)** | re.lua, relabel.lua | lpeg/lpeglabel(.so) | **ĐÃ EXPOSE cả hai**: LPeg 1.1.0 (`require('lpeg')`/`require('re')`, test `tests/lpeg.c`) + LPegLabel 1.6.1 — CÙNG phiên bản bản gốc (`require('lpeglabel')`/`require('relabel')`, ký hiệu C đổi tên `lpl_*` để liên kết cùng LPeg, test `tests/lpeglabel.c`). MIT, nhúng tĩnh qua `package.preload` |
| **XML/YAML (6)** | slaxml.lua, slaxdom.lua, lyaml(4) | — / libyaml | **Không cần** | App dùng `json.*` native + `plist` host; không parse XML/YAML trong script. |

### `plist` — TOÀN DIỆN (2026-12-20): XML + binary (bplist00), 2 chiều
- `plist.encode(v[,fmt])`: `fmt`=nil/`'xml'` → XML; `'binary'`/`'bin'` → `plist.encode_binary` (bplist00, thuần Lua 5.4).
- `plist.decode(s[,opts])`: tự nhận XML/bplist00. `opts.typed=true` → trả wrapper cho data/date/uid (round-trip); mặc định data→byte, date→ISO UTC, uid→số.
- Wrapper: `plist.data(bytes)`, `plist.date(secs2001|ISO8601)`, `plist.uid(n)`; `plist.is_wrapped`, `plist.wrap_tag`.
- `plist.read(path[,opts])`, `plist.write(path,v[,fmt])`.
- Kiểu: nil/bool/int(1/2/4/8 byte, gồm 64-bit+âm)/real(double)/string(ASCII|UTF-16BE, surrogate đúng)/data/date/uid/array/dict(khoá chuỗi). Phát hiện **tham chiếu vòng**; giới hạn độ sâu.
- **Đối chiếu Python `plistlib`**: output BIN + XML khớp 100% (`tests/plist_diff.py`). Test `tests/plistenc.c` nhóm 3j. ASan/UBSan sạch.
- Giới hạn đã ghi: bảng Lua rỗng → dict rỗng (không phân biệt mảng rỗng); uid qua XML biểu diễn dạng dict `CF$UID` (binary mới là uid thật); không giải NSKeyedArchiver.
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

### Codec tích hợp trong AutoBridge (Moc)

Không cần module trên đĩa. Các tùy chọn boolean thứ hai của decode là mở rộng Moc.

- `json.encode(v[,pretty])` trả chuỗi nén, true thụt 2, số nguyên thụt 0–8. nil/json.null thành null, bảng dãy kể cả rỗng thành mảng. Dùng json.EMPTY_OBJECT cho {}. Lỗi Lua nếu UTF-8 sai, số không hữu hạn, kiểu không hỗ trợ, khóa ngoài chuỗi/số, vòng hoặc sâu quá 200. json.array_mt ép đọc dãy raw, bỏ khóa ngoài dãy.
- `json.decode(s[,preserve])` trả giá trị hoặc nil,msg nếu JSON/UTF-8 sai, quá sâu hoặc số tràn double. Khóa trùng lấy cuối. Mặc định null thành nil và {} thành bảng rỗng thường. true giữ json.null và đánh dấu bảng object bằng metatable. Số nguyên ngoài int64 dùng double có thể làm tròn. json.load(path) dùng mặc định, lỗi đọc trả nil,msg. json.dump(path,v,pretty) trả kết quả file.write và truyền lỗi encode.
- `base64.encode(bytes)` / `utils.base64_encode` trả Base64 chuẩn có padding. `base64.decode(s[,strict])` / `utils.base64_decode` trả bytes, mặc định bỏ ký tự ngoài bảng. true bỏ SP/TAB/CR/LF, trả nil,msg nếu sai alphabet, padding hoặc bit dư. Không hỗ trợ URL-safe. Đầu vào chuỗi codec nhận cả số theo luaL_checklstring, sai kiểu gây lỗi Lua.

```lua
local v = json.decode('[null,{}]', true)
assert(json.encode(v) == '[null,{}]')
assert(utils.base64_decode(base64.encode('M'),true)=='M')
assert(base64.decode(utils.base64_encode('M'))=='M')
```

### Tiện ích string và table của Moc

- `string.trim(s)` bỏ khoảng trắng Lua %s ở hai đầu, `string.rtrim(s)` chỉ bỏ cuối. Trả chuỗi mới. `string.split(s[,sep])` và alias `string.explode` trả dãy, mặc định dấu phẩy, phân cách literal, giữ trường rỗng. sep rỗng tách theo code point UTF-8, chuỗi UTF-8 lỗi tách từng byte để không mất dữ liệu. Gọi trên nil/boolean gây lỗi Lua.
- Các hàm table sau đọc bảng raw, không dùng __pairs. Đối số bảng sai kiểu gây lỗi Lua. `table.keys(t)`, `table.values(t)` trả dãy khóa hoặc giá trị không đảm bảo thứ tự. `table.size(t)` đếm mọi mục. `table.is_empty(t)` trả boolean. `table.contains(t,v)` so giá trị bằng ==.
- `table.merge(a,b)` trả bảng mới, chép nông, b ghi đè khóa trùng. `table.clone(t)` sao chép sâu khóa và giá trị bảng, giữ vòng, tham chiếu chung và ba sentinel JSON. Không sao chép metatable (kể cả dấu object của JSON), các kiểu khác giữ nguyên tham chiếu. Đây là tiện ích Moc, chưa xác nhận chữ ký XXTouch.

```lua
assert((' a '):trim()=='a' and (' a '):rtrim()==' a')
assert(#string.split('a,,')==3 and #string.explode('😀','')==1)
local t=table.merge({a=1},{a=2})
assert(table.size(t)==1 and not table.is_empty(t))
assert(table.keys(t)[1]=='a' and table.values(t)[1]==2 and table.contains(t,2))
t.self=t
local c=table.clone(t)
assert(c.self==c and c~=t)
```

> Cập nhật 0.41 (2026-12-26): `serpent`, `inspect`, `mbox`, `slaxml`, `slaxdom`, `path.*`, `mqtt.*`, `mobdebug`, `LuaPanda`, `copas` 4.12.0 (`copas.future`), `binaryheap`, `timerwheel`, `date` đã nhúng trong app (`Lua/compat/net_modules_embed.c`, `Lua/compat/oss_modules_embed.c`; nguồn ở `third_party/`). Còn thiếu: `XXTEnv`, `CPDMsgCenter`, `showUI` và các mô-đun riêng của bản gốc. Xem docs/ORIGINAL-20261225.md, mục “Mô-đun mã nguồn mở đi kèm”.
