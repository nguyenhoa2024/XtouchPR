# LUA-API-AUDIT — XtouchPR (kiểm toán từng namespace)

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Nguồn: `iOS/AutoBridge.c` (bảng `luaL_Reg` + PRELUDE), engine `moc_auto_run`. Ngày 2026-12-19.
> Trạng thái dùng từ vựng mục IX: **SOURCE READY** (impl thật, logic đã test Linux, chưa test iOS) ·
> **HOST-HOOK SOURCE READY** (impl thật qua framework iOS, chỉ test marshaling) · **WAITING AUTHORIZATION**
> (chờ entitlement). **16 namespace lõi (103 API XtouchPR) không có mục nào là stub/mock.** Riêng **lớp shim tương thích upstream** (luaposix / LuaFileSystem / debug soạn trong PRELUDE) có vài stub/bán-tương-thích đã ghi rõ: `lfs.chdir` (không hỗ trợ sandbox), `posix.openlog`/`posix.closelog` (no-op), `posix.access` (chỉ kiểm tồn tại), `posix.syslog` (bỏ priority), `lpeg.ptree`/`lpeg.pcode` (chỉ bản debug). Chi tiết: **`docs/NATIVE-LUA-MATRIX.md`**. **0 API test trên thiết bị thật.**

## 1. Mô hình chung (áp dụng cho MỌI API)
- **Thread:** engine chạy trên serial queue `vn.moc.automation` (không main). Host hook cần UIKit gọi về main bằng `main.sync` CÓ guard `Thread.isMainThread`.
- **Error handling:** lỗi tham số → `luaL_error`/`luaL_argerror` (bắt bởi `lua_pcall`, trả chuỗi lỗi, không crash host).
- **Dừng:** hook mỗi 2000 lệnh → `moc_host_should_stop` → `luaL_error("Đã dừng")`. **Memory:** trần 256 MiB (`mem_alloc`). Ảnh có ngân sách riêng `g_img_native_bytes`.
- **Thư viện Lua chuẩn mở:** `_G, string, table, utf8, math, coroutine, os` (os đã GỠ execute/exit/remove/rename/tmpname/getenv/setlocale). Xem LUA-STDLIB-ANALYSIS.md.

## 2. Bảng kiểm toán theo namespace
| Namespace | Hàm | Loại impl | Test Linux (regression) | Trạng thái |
|---|---|---|---|---|
| **touch** | down, move, up | HID qua `moc_hid_touch` | marshaling (auto.c) | 🟠 WAITING AUTHORIZATION (entitlement HID) |
| touch (PRELUDE) | tap, swipe, drag | Lua thuần (soạn từ down/move/up+msleep) | ✅ tap/swipe chạy | 🟠 phụ thuộc HID bên dưới |
| **key** | down, up | HID qua `moc_hid_key` | marshaling | 🟠 WAITING AUTHORIZATION |
| key (PRELUDE) | press | Lua thuần | ✅ | 🟠 phụ thuộc HID |
| **screen** | size, width, height | host `moc_host_screen_size` | ✅ | 🟢 HOST-HOOK (API công khai) |
| screen | snapshot, color, get_color | capture `moc_host_capture` | ✅ thuật toán | 🟡 cửa sổ CHÍNH app: công khai; **toàn màn hình app khác: WAITING AUTHORIZATION** |
| screen | find_color, is_colors, find_image | **thuật toán C thuần** trên buffer snapshot | ✅ **đã test** (auto.c) | 🟢 SOURCE READY (logic) |
| screen (PRELUDE) | wait_color, tap_color | Lua thuần + find_color | ✅ đã test | 🟢 logic / 🟠 tap cần HID |
| screen | ocr | Vision qua `moc_host_ocr` | marshaling (stub) | 🟢 HOST-HOOK (Vision công khai, chưa test thật) |
| **sys** | msleep, log, toast, tick, time, clock, rnd | libc + host log/toast | ✅ rnd/time/clock test | 🟢 SOURCE READY / log·toast HOST-HOOK |
| sys | available_memory, total_memory | host truy vấn | marshaling | 🟢 HOST-HOOK |
| **json** | encode, decode | **parser C thuần** (unicode, lồng sâu, lỗi) | ✅ **đã test kỹ** (dataapi.c) | 🟢 SOURCE READY |
| **utils** | base64/hex/url _enc/_dec, md5, sha1, sha256, crc32, gen_uuid, random_bytes | **C thuần** (crypto/encoding) | ✅ **đã test** (dataapi + fileapi) | 🟢 SOURCE READY |
| **file** | read, write, append, exists, is_dir, size, remove, mkdir, list, copy, move, read_lines | **POSIX stdio** | ✅ **đã test** (fileapi.c) | 🟢 SOURCE READY (sandbox app; API công khai) |
| **clipboard** | get, set, has_text, clear | UIPasteboard qua host | marshaling | 🟢 HOST-HOOK (công khai; iOS 14+ hiện thông báo dán) |
| **device** | name, model, system_version, battery_state, idiom, battery_level, screen_scale, screen_size | UIDevice/UIScreen qua host | marshaling | 🟢 HOST-HOOK (công khai) |
| **http** | get, post, request, download | URLSession qua host | marshaling | 🟢 HOST-HOOK (cần Local Network cho LAN; download ghi atomic) |
| **dialog** | alert, input, confirm | UIAlertController qua host | marshaling | 🟢 HOST-HOOK (cần main UI) |
| **app** | bundle_id, version, build, name, open_url, can_open | Bundle/UIApplication qua host | marshaling | 🟢 HOST-HOOK (công khai; KHÔNG chạy/kill app khác) |
| **image** | new, load_file, compare | pixel C thuần / load_file qua `moc_host_decode` (ImageIO) | ✅ new/compare test; load_file marshaling | 🟢 SOURCE READY (logic) / HOST-HOOK (decode) |
| image methods | img:size, img:pixel, img:crop, img:compare | **pixel C thuần** (có `__gc` free) | ✅ **đã test** (auto.c) | 🟢 SOURCE READY |
| **color** | rgb, explode, distance, similar | **số học C thuần** | ✅ đã test | 🟢 SOURCE READY |
| **string** (PRELUDE) | trim, ltrim, rtrim, starts_with, ends_with, contains, split, replace, pad_left, pad_right, lines | **Lua thuần** (UTF-8 aware) | ✅ **đã test** (fileapi.c) | 🟢 SOURCE READY |

## 3. Tổng hợp
> ⚠️ Các số dưới đây là **của riêng XtouchPR** — KHÔNG phải mẫu số parity. Đối chiếu theo mẫu số gốc ≥269 (phủ ~29% sàn, ~160 MISSING khả thi): xem **API-PARITY-MATRIX.md**.
- **Hàm C native đăng ký:** 82 (14 namespace) + 4 phương thức ảnh = **86**. **PRELUDE:** +6 API (tap/swipe/drag/press/wait_color/tap_color) + 11 string = 17. (`print` ghi đè không tính API.)
- **Trong số 103 API CỦA XtouchPR: có implementation thật (không stub) 100%** (≠ phủ 100% bản gốc). *(Lớp shim luaposix/lfs tương thích upstream có stub/bán-tương-thích riêng — xem `docs/NATIVE-LUA-MATRIX.md`.)*
- **Logic đã test thật trên Linux:** json, utils, file, color, image(+methods), screen.find_color/is_colors/find_image/wait_color/tap_color, sys.rnd/time/clock, string.* → **nhóm "pure" phủ bởi auto/dataapi/fileapi**.
- **Chỉ test marshaling (chờ thiết bị):** touch/key(HID), screen.snapshot/color/ocr, clipboard, device, http, dialog, app, sys.log/toast, image.load_file.
- **WAITING AUTHORIZATION:** touch.*, key.* (HID entitlement); screen chụp **toàn màn hình app khác** (no-sandbox/framebuffer — HOÃN). Xem ENTITLEMENT-MATRIX.md.
- **Test trên thiết bị iOS thật: 0.**

## 4. So tài liệu API tham chiếu (bản gốc)
Chữ ký từng tham số của API gốc nằm trong binary native, **không có tài liệu công khai** để đối chiếu từng tham số.
XtouchPR khớp **Ý NGHĨA** (chạm/phím/màu/OCR…), chưa khẳng định khớp từng tham số. Xem FEATURE-PARITY-AUDIT.md §B.
