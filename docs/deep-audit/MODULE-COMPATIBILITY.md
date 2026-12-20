# Module Compatibility (DEEP AUDIT V5)

> 2026-12-19 · Chi tiết phân loại 113 module Lua bản gốc: `docs/LUA-MODULE-INVENTORY.md`. File này xác nhận **tích hợp runtime THẬT** + tương thích script cũ trong phạm vi iOS.

## Module được tích hợp runtime (bằng chứng load THẬT)
| Module | Cấp qua | Bằng chứng load (không phải "file tồn tại") |
|---|---|---|
| lfs | preload (file/sys) | `dataapi.c`: require('lfs').attributes là function; require cache == |
| posix.unistd | preload | getpid()>0 |
| posix.sys.stat | preload | stat('.').type=='directory' |
| posix.time | preload | time()>0, gettimeofday().tv_sec number |
| posix (gộp) | preload | P.getpid & P.stat là function |
| crypto/base64 | PRELUDE (utils) | hmac vector RFC, base64 UTF-8 roundtrip (`imgops.c`/`dataapi.c`) |

## Module KHÔNG hỗ trợ → lỗi rõ ràng (không giả lập)
`dataapi.c` khẳng định: `require('posix.fcntl')` và `require('socket')` trả `false` (pcall) — engine báo lỗi rõ ràng thay vì trả bảng giả. Đây là bằng chứng "không fake capability".

## require() / package.path / encoding
- `require` sandbox: chỉ `package.preload`, không nạp đĩa (`LUA-RUNTIME-AUDIT.md`). `package.path/cpath` N/A.
- Resource path: Documents/tmp (iOS cho phép); KHÔNG giả định đường hệ thống jailbreak (`../OPTIMIZATION-REPORT.md` §1).
- Encoding: UTF-8 an toàn ranh giới scalar (host `mocUTF8Prefix`).

## Cấu trúc thư mục khi khởi động lần đầu
App sandbox mới: Bundle (RO) + Documents (RW, tạo khi cần qua `sys.mkdir_p`) + tmp. Không kế thừa layout `/var/.../1ferver` của bản jailbreak → migration N/A (ghi rõ). Script cũ tham chiếu đường tuyệt đối jailbreak sẽ cần sửa đường (dùng `app.data_path`).

## Tương thích script cũ (phạm vi iOS)
- Chạy được: script dùng API đã đối ứng (touch/screen/key/device/app/color/image/cv/json/file/sys/crypto/zip/clipboard/pasteboard/dialog) + alias tên gốc.
- **Đã cấp thêm (2026-12-20)**: parser PEG `lpeg` + `re` (LPeg 1.1.0 MIT nhúng tĩnh, `require` qua preload) — I&T `tests/lpeg.c`.
- Không chạy (lỗi rõ ràng, có thay thế ghi ở `FUNCTIONAL-GAPS.md`): FFI (alien), remote-control (http.lua/socket/websocket), process (exec/pipe), ML-captcha (yolo/paddle/onnx), relabel/lpeglabel (xung đột ký hiệu với lpeg).

## File thiếu / sai đường / resource lỗi / trùng lặp
- Engine không nạp .lua rời → không có "module có file nhưng runtime không thấy".
- Resource: xem `RESOURCE-COVERAGE.md` (Codex) — không bundle trùng tessdata/web remote-control.
