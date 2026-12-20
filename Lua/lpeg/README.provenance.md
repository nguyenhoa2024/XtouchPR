# LPeg — provenance & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | LPeg (Parsing Expression Grammars for Lua) |
| Phiên bản | **1.1.0** (phát hành 2023-06-26) |
| Tác giả | Roberto Ierusalimschy — Lua.org, PUC-Rio |
| Giấy phép | **MIT** (xem `LICENSE`) — tương thích phát hành App Store |
| Nguồn chính thức | https://www.inf.puc-rio.br/~roberto/lpeg/lpeg-1.1.0.tar.gz |
| SHA-256 (tarball) | `4b155d67d2246c1ffa7ad7bc466c1ea899bbc40fef0257cc9c03cecbaed4352a` |
| Xác minh độc lập | Khớp 100% với bản luarocks `lpeg-1.1.0-1.src.rock` (nguồn thứ 2) |
| Tương thích Lua | 5.1–5.4 (XtouchPR dùng **Lua 5.4**; `lptypes.h` có guard `LUA_VERSION_NUM`) |

## Quét bảo mật (2026-12-20)
- Không có lời gọi I/O/mạng/tiến trình: `grep` toàn bộ `.c/.h` → không `system/popen/exec*/fork/socket/dlopen/fopen/getenv`.
- `#include` chỉ: `lua.h`, `lauxlib.h`, `ctype.h`, `limits.h`, `string.h`, `stdio.h` (chỉ `lpprint.c` để in debug).
- LPeg là máy khớp mẫu thuần tính toán trên chuỗi trong bộ nhớ → **không vượt sandbox iOS**, không mở rộng bề mặt tấn công.

## Tích hợp
- File biên dịch tĩnh trong binary: `lpcap.c lpcode.c lpcset.c lpprint.c lptree.c lpvm.c` (+ headers).
- `re_embed.c`: **tự sinh** từ `re.lua` (nhúng byte) vì `require` của engine bị **sandbox** (chỉ `package.preload`, KHÔNG nạp `.so`/file từ đĩa). Sinh lại bằng script trong `re_embed.c` header.
- Đăng ký: `iOS/AutoBridge.c` thêm `package.preload['lpeg'] = luaopen_lpeg`, `package.preload['re'] = luaopen_re` sau PRELUDE ⇒ `require('lpeg')` / `require('re')` chạy an toàn, không chạm đĩa.
- Native iOS: `project.yml` nguồn `- path: Lua` bao gồm đệ quy `Lua/lpeg/*.c`. File `.lua`/`HISTORY`/`LICENSE` KHÔNG phải nguồn biên dịch (xem excludes trong project.yml).

## Giới hạn upstream (giữ nguyên, không sửa mã vendor)
- `MAXBACK = 400` (lptypes.h): giới hạn ngăn xếp backtrack — chặn tràn ngăn xếp (tính năng an toàn). Pattern đệ quy quá sâu → lỗi GỌN `backtrack stack overflow`, không crash. Đã test (`tests/lpeg.c`).

## Test
`tests/lpeg.c` (nhóm 3i trong `tests/run-automation.sh`): require/version, P/R/S, C/Ct/Cf, grammar đệ quy, UTF-8 (`utfR` theo codepoint), module `re`, stress 20000 ký tự + ngoặc lồng 150, báo lỗi gọn khi vượt MAXBACK, require cache. ASan/UBSan sạch.
