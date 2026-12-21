# LuaPanda — nguồn gốc & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | LuaPanda — trình gỡ lỗi Lua cho VS Code (phía Lua: `LuaPanda.lua`) |
| Phiên bản | **3.3.1** (`debuggerVer = "3.3.1"`) — cùng phiên bản với `1ferver/lua/LuaPanda.lua` của bản gốc (đọc tĩnh chuỗi phiên bản; KHÔNG lấy mã từ bản gốc) |
| Tác giả | Tencent (THL A29 Limited) |
| Giấy phép | **BSD-3-Clause**; trong tệp có JSON4Lua 1.0.0 (MIT, Craig Mason-Jones) — xem `LICENSE.txt` (nguyên văn upstream) |
| Nguồn chính thức | https://github.com/Tencent/LuaPanda — `Debugger/LuaPanda.lua` tại commit `e3ac3d3314f24cf939c36cac5b7dc1f2ed6ee129` (upstream không có tag v3.3.1) |
| SHA-256 upstream | `9d1e49bbb039bae7fcb691fc018b80c7560a24d0c6bf1dc683981ef6914ff633` (`LuaPanda.lua` trước khi sửa) |

## Sửa cục bộ (DUY NHẤT)
- Dòng 48: `connectTimeoutSec = 0.005` → **`0.1`** giây. Upstream tự ghi (dòng 42) nên tăng khi gỡ lỗi máy thật qua mạng; 5 ms
  quá ngắn cho Wi-Fi. 0.1 s giới hạn lúc chưa có VS Code: LuaPanda thử nối lại mỗi giây (attachInterval 1) → tối đa ~10%
  thời gian chờ kết nối (cổng đóng thì bị từ chối ngay, không chờ).
- Kiểm: `diff` với upstream chỉ khác đúng dòng này.

## Tích hợp
- `luapanda_embed.c`: **tự sinh** (nhúng byte) bằng `tests/gen_lua_embed.py` — không sửa tay; tên chunk `@LuaPanda.lua`.
- Chỉ trong PHIÊN GỠ LỖI (`moc_auto_run_debug`, route `/api/script/<p>/debug`): `package.preload['LuaPanda']`, rồi engine
  chạy `require('LuaPanda').start(<IP máy gọi>, <cổng>)` trước script (như bản gốc). Script thường không `require` được.
- LuaPanda chỉ ghi biến toàn cục `LuaPanda` (kiểm bằng liệt kê bytecode `SETTABUP _ENV`); `json` của nó là `local` — không
  đè `json` của engine. Nó thay `coroutine.create/wrap` để gắn hook cho coroutine mới (hành vi upstream, chỉ trong phiên gỡ lỗi).
- Không dùng thư viện C `libpdebug` (hook C) — engine không có trình nạp C (`package.cpath = ""` trong phiên gỡ lỗi);
  LuaPanda tự chuyển sang hook Lua thuần.
- Hook của LuaPanda nối SAU hook engine (`dbg_hook`): Dừng/Tạm dừng/exit/restart giữ nguyên hiệu lực.
