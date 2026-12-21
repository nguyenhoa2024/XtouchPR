# LPegLabel — provenance & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | LPegLabel (PEG có nhãn lỗi — labeled failures — cho Lua; fork bảo toàn của LPeg) |
| Phiên bản | **1.6.1** (tag `v1.6.1-1`) — CÙNG phiên bản với `bin/lib/lpeglabel.so` của bản gốc (chuỗi `LPegLabel 1.6.1` trong binary gốc, đọc tĩnh) |
| Tác giả | Sérgio Medeiros (phần kế thừa LPeg: Roberto Ierusalimschy — Lua.org, PUC-Rio) |
| Giấy phép | **MIT** (xem `LICENSE`; phần LPeg cũng MIT) — tương thích phát hành App Store |
| Nguồn chính thức | https://github.com/sqmedeiros/lpeglabel/archive/refs/tags/v1.6.1-1.tar.gz |
| SHA-256 (tarball) | `8ae6b44b789d8c1dfbca1ca684308c47657fb0f5f4e7f6ee770147d27c25d1d7` |
| Xác minh | rockspec `lpeglabel-1.6.1-1.rockspec` tải từ luarocks.org (manifest `sergio-medeiros`) TRÙNG byte với `rockspecs/` trong tarball và trỏ đúng tag này; `#define VERSION "1.6.1"` |
| Tương thích Lua | 5.1–5.4 (XtouchPR dùng **Lua 5.4**) |

## Quét bảo mật (2026-12-22)
- Không có lời gọi I/O/mạng/tiến trình: `grep` `.c/.h` → không `system/popen/exec*/fork/socket/dlopen/fopen/getenv`.
- `#include` chỉ: `lua.h`, `lauxlib.h`, `assert.h`, `ctype.h`, `limits.h`, `string.h`, `stdio.h` (in gỡ lỗi `lplprint.c`).
- Máy khớp mẫu thuần tính toán trên chuỗi trong bộ nhớ → không vượt sandbox iOS.

## Tích hợp
- Biên dịch tĩnh: `lplcap.c lplcode.c lplprint.c lpltree.c lplvm.c` (+ headers) — nguồn `- path: Lua` của `project.yml`.
- **Đổi tên ký hiệu** (sửa cục bộ DUY NHẤT vào mã vendor): LPegLabel là fork của LPeg nên 12 hàm/biến toàn cục trùng tên với
  LPeg 1.1.0 (`compile`, `match`, `getcaptures`, …) — liên kết tĩnh cả hai sẽ trùng ký hiệu. `lpl_rename.h` (XtouchPR viết)
  `#define` các tên đó thành `lpl_*`; `lpltypes.h` thêm MỘT dòng `#include "lpl_rename.h"` ngay sau `#include "lua.h"`
  (mọi tệp `lpl*.c` qua `lpltypes.h` trước khi khai báo các ký hiệu này; không tệp hệ thống nào được include sau đó).
  `luaopen_lpeglabel` giữ nguyên. Danh sách sinh từ `nm -g --defined-only`; `tests/lpeglabel.c` kiểm hai thư viện chạy
  chung một trạng thái Lua, `tests/release-validate.sh` kiểm không còn ký hiệu trùng.
- `relabel_embed.c`: **tự sinh** từ `relabel.lua` (nhúng byte) bằng `tests/gen_lua_embed.py` vì `require` của engine bị
  sandbox (chỉ `package.preload`).
- Đăng ký: `iOS/AutoBridge.c` — `package.preload['lpeglabel']`, `package.preload['relabel']`.

## Test
`tests/lpeglabel.c` (bước 3i2 của `tests/run-automation.sh` + ASan/UBSan): nil/nhãn/vị trí khi hỏng, `T(l)` chuỗi/số, luật
phục hồi, vị từ không lan nhãn, bắt giữ, `relabel` (`%{l}`, `p^l`, luật phục hồi, find/gsub, calcline, lỗi cú pháp
`Ln:Cm`), dùng chung với `lpeg`/`re`, stress, trần backtrack. Bộ kiểm tự viết theo README 1.6.1 (KHÔNG chạy tệp test của upstream).
