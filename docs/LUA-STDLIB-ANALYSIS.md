# Phân tích thư viện chuẩn Lua trong engine automation (theo TỪNG hàm)

> Mục tiêu: xác định hàm Lua chuẩn nào mở được trong engine `moc_auto_run`, hàm nào không và LÝ DO KỸ THUẬT.
> Nguyên tắc: thư viện Lua ≠ giới hạn sandbox iOS. Hàm thuần VM/libc chỉ-đọc → mở. Hàm chạm process/FS
> toàn cục/nạp mã động → gỡ, vì phá cô lập engine hoặc ảnh hưởng app host. KHÔNG phải "iOS không hỗ trợ".

## Đang MỞ đầy đủ
| Thư viện | Lý do |
|---|---|
| `_G`/base (`assert, error, pcall, xpcall, pairs, ipairs, select, type, tostring, tonumber, rawget/set/equal/len, setmetatable, getmetatable, next, print, unpack…`) | thuần VM. `print` → gom vào host log. |
| `string` (find/gsub/gmatch/match/format/byte/char/rep/sub/upper/lower/reverse/len/pack/unpack/packsize) | thuần — xử lý chuỗi đầy đủ. |
| `table` (insert/remove/concat/sort/pack/unpack/move) | thuần. |
| `utf8` (char/codepoint/len/offset/codes/charpattern) | thuần. |
| **`math`** (abs/ceil/floor/sqrt/sin/cos/tan/exp/log/pow/fmod/modf/max/min/random/randomseed/tointeger/type/ult/pi/huge/maxinteger/mininteger) | **MỚI** — thuần libm + PRNG nội bộ (xoshiro256**), không syscall. Test đầy đủ Linux. |
| **`coroutine`** (create/resume/yield/status/wrap/isyieldable/running/close) | **MỚI** — thuần VM (đồng xử lý hợp tác). Không cần OS thread. Test đầy đủ Linux. |

## Mở MỘT PHẦN — `os` (gỡ hàm nguy hiểm)
| Hàm | Quyết định | Lý do kỹ thuật |
|---|---|---|
| `os.time` | ✅ GIỮ | đọc giờ Unix (libc `time`/`mktime`), thuần. |
| `os.date` | ✅ GIỮ | định dạng giờ (`strftime`/`gmtime`/`localtime`), chỉ đọc. |
| `os.clock` | ✅ GIỮ | giờ CPU (`clock`), chỉ đọc. |
| `os.difftime` | ✅ GIỮ | tính hiệu hai mốc, thuần. |
| `os.execute` | ⛔ GỠ | chạy shell (`system`) — iOS không có shell + phá sandbox + nguy hiểm. |
| `os.exit` | ⛔ GỠ | gọi `exit()` → **giết tiến trình app host**. Tuyệt đối không cho script làm. |
| `os.remove`, `os.rename` | ⛔ GỠ | ghi/xoá FS tuỳ đường dẫn — ngoài sandbox; đã có namespace `file` (giới hạn). |
| `os.tmpname` | ⛔ GỠ | tạo tên tạm toàn cục (dễ đụng độ/tràn). |
| `os.getenv` | ⛔ GỠ | rò biến môi trường tiến trình. |
| `os.setlocale` | ⛔ GỠ | đổi locale C **toàn app host** (tác dụng phụ ngoài engine). |

> Kỹ thuật: mở `luaopen_os` rồi gán `nil` cho 7 hàm trên trong bảng `os`. Mã C của chúng còn trong binary
> nhưng KHÔNG có lối gọi từ Lua (không rò rỉ). `loslib.c` sẵn guard `LUA_USE_IOS` nên không tham chiếu `system()` khi build iOS.

## KHÔNG mở — lý do theo từng thư viện
| Thư viện | Hàm | Lý do kỹ thuật (không phải "iOS cấm" chung chung) |
|---|---|---|
| `io` | `io.popen` | mở pipe tới tiến trình/shell — iOS sandbox cấm + nguy hiểm. |
| `io` | `io.open/lines/read/close`, `io.input/output`, `io.tmpfile` | truy cập tệp bằng handle tuỳ đường dẫn, TRÙNG với namespace `file` (đã sandbox + atomic). Mở `io` = thêm lối vào FS không kiểm soát mà không có năng lực mới. |
| `io` | `io.write/io.read` (stdout/stdin) | app iOS không có console/stdin — vô nghĩa; `sys.log` thay thế cho xuất. |
| `debug` | `debug.getlocal/setlocal/getupvalue/setupvalue/setmetatable/sethook/getregistry` | phá bảo vệ runtime (sửa upvalue/metatable bảo vệ, đặt hook tuỳ ý) → thoát sandbox logic. |
| `debug` | `debug.traceback/getinfo` | an toàn-đọc; CHƯA mở cho script (có thể dùng NỘI BỘ để báo lỗi sau). Đánh giá mở `debug.traceback` riêng ở bước sau. |
| `package`/`require`/`loadlib` | `package.loadlib`, `require` C-module | nạp `.dylib` tuỳ ý vào tiến trình → rủi ro bảo mật + App Store cấm. Script automation là đơn tệp, không cần `require`. |
| `load`/`loadstring`/`dofile`/`loadfile` | — | `base` giữ `load` (biên dịch chuỗi, thuần VM) nhưng `dofile/loadfile` đọc tệp tuỳ ý → đã bị base rút gọn/không khuyến khích; dùng `file` + `load` nếu cần. |

## `thread` (đa luồng OS) — KHÔNG mở, lý do kiến trúc
Engine `moc_auto_run` chạy MỘT `lua_State` tuần tự trên luồng nền `vn.moc.automation`. Đa luồng OS chạy nhiều
state song song đòi khoá/đồng bộ phức tạp và mâu thuẫn mô hình "một script, dừng được bằng cờ". Nhu cầu đồng
thời đã đáp ứng bằng **coroutine** (hợp tác, cùng một state, an toàn). Đây là quyết định KIẾN TRÚC, không phải
giới hạn iOS: nếu sau này cần, có thể thêm pool state qua GCD với ranh giới rõ ràng.

## Kết luận
- Đã MỞ THÊM (thuần, test Linux đầy đủ): `math`, `coroutine`, `os.{time,date,clock,difftime}`.
- Đã PHÂN TÍCH & tài liệu hoá lý do cho phần không mở: `io`, `debug` (trừ traceback để ngỏ), `package/loadlib`, `thread`.
- Không mục nào bị bỏ qua chỉ vì "chưa có quyền Apple" — các hàm trên không phụ thuộc quyền Apple.
