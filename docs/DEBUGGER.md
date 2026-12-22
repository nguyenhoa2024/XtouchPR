# Gỡ lỗi từ xa — `POST /api/script/<p>/debug` (LuaPanda)

Trạng thái: **CODE-READY** (logic engine + giao thức kiểm trên Linux, ASan/UBSan sạch) · **chưa kiểm trên iPhone thật**
(kết nối Wi-Fi iPhone → VS Code, hộp thoại quyền *Mạng cục bộ*). Không cần entitlement Apple.

## Giống bản gốc ở đâu
Bản gốc (`1ferver/bin/open-http-router.lua`, đọc tĩnh — chỉ lấy giao diện, không chép mã) cho route này chạy
`require("LuaPanda").start(<IP máy gọi>, <cổng>); dofile(<script>)`: script kết nối **ngược** tới bộ chuyển đổi LuaPanda
của VS Code trên máy vừa gọi route. XtouchPR làm cùng việc với **LuaPanda 3.3.1** (Tencent, BSD-3-Clause, cùng phiên bản bản
gốc) + **LuaSocket 3.1.0** lõi (MIT), lấy từ upstream (xem `Lua/luapanda/README.provenance.md`,
`third_party/luasocket/README.provenance.md`).

## Route `POST /api/script/<p>/debug`
| Mục | Giá trị |
|---|---|
| Phương thức | `POST` (khác → `405 …: operation failed: method X not allowed`, kiểm TRƯỚC mọi thứ khác) |
| Quyền | như `/api/script/<p>/run` (cùng nhánh route, cùng kiểm vai trò của Web Control) |
| `<p>` | đường dẫn script trong thư mục script (`lua/scripts`); không thoát ra ngoài (WebPathPolicy) |
| Máy gỡ lỗi | **IP của máy gọi** (đầu nối TCP của yêu cầu; IPv6 ánh xạ IPv4 → IPv4) — như bản gốc |
| Cổng | `8818`; query `debug_port`, nếu vắng thì `debugPort` (giá trị có mặt đầu tiên — như `a or b` của Lua); nếu không hợp lệ thì tiêu đề `debug_port` \| `debugPort` \| `debug-port`; cuối cùng `spawn_args` (tiêu đề, JSON object) `debug_port` \| `debugPort` hợp lệ thì **ghi đè**. Hợp lệ = số như `tonumber` (thập phân/hex/mũ, khoảng trắng hai đầu; boolean không phải số), `0 < p ≤ 65535`, lấy phần nguyên (`WebApiCompat.debugPort`) |
| Thành công | `204 No Content`; thông báo nổi "Gỡ lỗi: máy …, cổng …\nScript: …" (bản gốc: toast "Debug host/port/script") |
| Lỗi | `404 …: operation failed: invalid path` (không có/là thư mục) · `400 …: unsupported script format .xxt` · `400` lý do nạp script (quá 256 KiB, bytecode, không UTF-8, byte 0) · `400` lỗi cú pháp · `400 …: cannot determine debugger address` · `400 Engine đang bận` |

Gói `.tep`/`.tar` (FA31, `iOS/ScriptPackage.swift`, dùng chung với `/run`) — như gốc: giải nén vào `<tên gói bỏ đuôi>/` cạnh
gói (mục cũ cùng tên bị xoá trước; `.tar` bị xoá sau khi giải nén), cổng đọc ở `.vscode/launch.json`
`configurations[1].connectionPort or .port` thay 8818 (query/tiêu đề/`spawn_args` vẫn đè), `.config` `type: "xpp"` → giải nén thành
`<tên>.xpp` (thay bản cũ) rồi gỡ lỗi `Executable` của gói (xem dưới), có `main.lua` → gỡ lỗi nó với `package.path` thêm `<thư mục gói>/?.lua` (cùng dòng 1 — số dòng/điểm dừng
khớp tệp), không có → định dạng cổ điển (chép tệp không ẩn vào thư mục chính, ghi đè; chạy `lua/scripts/main.lua` — như gốc,
gói cổ điển chỉ cập nhật tệp phụ vẫn chạy `main.lua` đã cài trước). Tệp chạy được đọc theo fd ngay trong khoá ghi lúc giải
nén (không tra lại đường dẫn — R34-02); `.config`/`launch.json` lấy từ nội dung gói đã kiểm, mục sau đè mục trước như tar.
Khớp route: như mẫu gốc `^/api/script/.+/debug` cần ít nhất 1 ký tự trước `/debug` (`/api/script/debug` = script tên
"debug"), nhưng XtouchPR NEO CUỐI có chủ ý: `/api/script/a.lua/debug/x`, `/api/script/a/debugger.lua` là đường dẫn script thường
(gốc hiểu nhầm là gỡ lỗi `a.lua`/`a`). Cổng: như `tonumber` của Lua (thập phân, hex nguyên quấn vòng 64 bit, hex thực `0x1p13`,
chỉ khoảng trắng ASCII; ngoài hex nguyên, mọi dạng qua `strtod` như `l_str2d` của Lua); KHÁC gốc có chủ ý: kết quả floor = 0 (vd. `0.5`) coi là không hợp lệ (gốc gửi cổng 0 cho LuaPanda).
Khác gốc có chủ ý: symlink/hardlink/thiết bị trong gói bị bỏ, đường dẫn `..`/không UTF-8 → từ chối cả gói, mọi ghi/xoá theo fd
(không đi theo symlink sẵn có), `.tar` chỉ xoá khi thành công, `launch.json` có chú thích bị bỏ qua (JSON chặt như gốc);
gói không có tệp nào → `400 package is empty` (gốc chạy `main.lua` cũ); gói cổ điển có tệp nằm trong chính thư mục giải nén
→ `400 … conflicts with extraction directory` TRƯỚC khi ghi/xoá (gốc chép rồi xoá mất ngay); `.config` > 1 MiB →
400 TRƯỚC khi xoá thư mục cũ (gốc xoá rồi mới đọc cấu hình); header GNU/pax treo ở cuối gói → gói cụt. Kiểm bố cục trước khi
đụng đĩa (R35): tệp và thư mục cùng chỗ (`main.lua` rồi `main.lua/`, `a` rồi `a/b`…) → `400 … a file and a directory`
(gốc giải nén hỏng giữa chừng sau khi đã xoá bản cũ); tệp trùng chỗ → mục sau đè, thư mục lặp lại → được; gói cổ điển chứa
CHÍNH đường dẫn gói → `400 … would overwrite itself`; hai tên chỉ khác hoa/thường (gộp như case folding sau chuẩn hoá NFD: σ/ς, ß/ẞ/SS, dấu kết hợp đổi thứ tự) hoặc
cùng chữ khác dạng chuẩn hoá Unicode, hoặc tên dành riêng viết khác (`MAIN.LUA`, `.CONFIG`, `.VSCode/`) → 400 (thận trọng: ổ
không phân biệt hoa/thường/chuẩn hoá gộp làm một — gốc trên ổ phân biệt sẽ tạo hai tệp); quá 50 000 thành phần đường dẫn khác
nhau → `400 package has too many paths` (chặn gói phình bộ nhớ khi kiểm — R36-03). Tệp chạy không có/không phải tệp thường → 404; có nhưng không đọc được (quyền, hết fd, I/O) → 400.
Gói `.xpp` (thư mục có `Info.lua`): `/debug` gỡ lỗi `Executable` với ngữ cảnh gói (`xpp.bundle_path()`, `package.path` và thư mục làm việc =
gói); chunkname là đường dẫn thật của tệp trong gói nên điểm dừng khớp. KHÁC gốc: gốc chỉ chạy thường. Gói chỉ có `MainInterfaceFile` →
mở giao diện cấu hình trên máy, 204. `.xxt` (mã đã mã hoá, định dạng riêng của bản gốc) → `400 unsupported script format .xxt`.
Thông báo lỗi thư mục của bản gốc (`path is directory: POST "…"`) chứa đường dẫn tuyệt đối — XtouchPR dùng
`invalid path` như `/run` (không lộ đường dẫn container).

## Engine — `moc_auto_run_debug` (`iOS/Bridge.h`)
```c
int moc_auto_run_debug(const char *code, const char *launch_json, int via_app, const char *chunkname,
                       const char *host, int port, char *out, size_t capacity);
```
| Tham số | Ý nghĩa |
|---|---|
| `code` | mã Lua nguồn (≤ 256 KiB như `moc_auto_run`) |
| `launch_json`, `via_app` | như `moc_auto_run_ex` (`utils.launch_args` / `utils.is_launch_via_app`) |
| `chunkname` | `"@<đường dẫn script>"` — LuaPanda khớp điểm dừng theo TÊN tệp (autoPathMode); NULL/không bắt đầu `@` → `"MocAuto"` |
| `host`, `port` | địa chỉ bộ chuyển đổi LuaPanda (chữ, ≤ 255 ký tự) và cổng `1..65535` |
| Trả về | như `moc_auto_run`: `0` xong, `1` lỗi (`out` = thông báo), `3` `os.restart` (host chạy lại, GIỮ phiên gỡ lỗi) |
| Lỗi riêng | `debug: địa chỉ trình gỡ lỗi không hợp lệ` · `debug: bản build không có LuaSocket/LuaPanda` (ký hiệu weak chưa liên kết) · `engine đang chạy script khác (một lần chạy tại một thời điểm)` |
| Hợp đồng | engine chạy MỘT script tại một thời điểm trong tiến trình (`moc_auto_run`/`_ex`/`_debug` đều vậy — R33-05): lời gọi chồng lấn bị từ chối (rc 1, thông báo trên), không dùng chung trạng thái; cấu hình gỡ lỗi/khởi chạy truyền theo tham số cho đúng lần chạy |

Thứ tự trong lần chạy: mở thư viện + PRELUDE như thường → **chỉ phiên gỡ lỗi**: `dbg_session_setup` → nạp script với
`chunkname` → chạy `require('LuaPanda').start(host, port)` → chạy script. LuaPanda không kết nối được (chưa mở VS Code) →
script **vẫn chạy** (LuaPanda thử nối lại mỗi giây ở các điểm `return`), như bản gốc.

## Thư viện chỉ có trong phiên gỡ lỗi
Script chạy thường (`/run`, app, lịch, widget) **không** có các mục dưới đây (test D7).
| Tên | Hành vi |
|---|---|
| `require('LuaPanda')` | LuaPanda 3.3.1 nhúng (`@LuaPanda.lua`); ghi toàn cục `LuaPanda`; thay `coroutine.create/wrap` để gắn hook coroutine mới |
| `require('socket.core')` | LuaSocket 3.1.0 lõi: `tcp/udp/select/sleep/gettime/dns…`. Mọi chờ chặn theo lát ≤ 100 ms tới HẠN của lần chờ (thời hạn khối/tổng như LuaSocket — R33-03); gửi/nhận hỏi Dừng trước MỖI lần đọc/ghi (luồng vào liên tục vẫn dừng — R33-04); hạn cực lớn/`math.huge` vẫn chờ theo lát (không ép kiểu tràn — R34-05), phần dưới
1 ms làm tròn LÊN và chỉ báo timeout khi đồng hồ đơn điệu đã qua hạn (R34-06); nhánh `SOCKET_SELECT` chưa vá bị cấm biên dịch (`#error`, R35-04); bấm **Dừng** → lời gọi ném `Đã dừng` ngay (như `sys.msleep`). Phân giải tên chặn theo thời hạn hệ điều hành |
| `debug.sethook([co,] f, mask [, count])` / `debug.sethook([co])` | hook **nối sau** hook engine: Dừng/Tạm dừng/exit/restart giữ hiệu lực — kể cả BÊN TRONG hàm hook người dùng (hàm hook lặp vô hạn vẫn bị cắt — R33-01; hook người dùng không bị gọi lồng, như Lua gốc) và khi gọi `debug.sethook` liên tục (mỗi lần gọi kiểm Dừng/Tạm dừng — R33-02); hook người dùng không chạy khi đang dừng; lỗi trong hàm hook ném ra như Lua gốc; `count` làm tròn LÊN bội 2000 lệnh; hook theo TỪNG luồng (luồng mới không thừa hook người dùng — như ldblib) |
| `debug.getlocal([co,] level\|f, n)` | như Lua 5.4; khung/hàm **nội bộ engine** (hàm C, mã PRELUDE) → `nil` |
| `debug.setlocal([co,] level, n, v)` | như Lua 5.4; khung nội bộ → lỗi `debug.setlocal: khung nội bộ engine (hàm C/PRELUDE) — không đổi được` |
| `debug.getupvalue(f, n)` | như Lua 5.4; hàm nội bộ → không trả gì (không lộ hàm ẩn như `key._paste`, `dialog._form`, `os._is_restart`) |
| `debug.setupvalue(f, n, v)` | như Lua 5.4; hàm nội bộ → lỗi `debug.setupvalue: hàm nội bộ engine (C/PRELUDE) — không đổi được` |
| `package.cpath` | `""` (engine không nạp thư viện C — LuaPanda tự dùng hook Lua thuần thay `libpdebug`) |
Không có `debug.getregistry/gethook/setmetatable/upvaluejoin` (kể cả trong phiên gỡ lỗi).

Sửa chung (mọi script): `require('string'|'table'|'math'|'coroutine'|'io'|'os'|'utf8'|'debug'|'_G'|'package')` trả thư viện
đã mở như Lua 5.3/5.4 chuẩn (trước đây báo "module không có").

## Ví dụ
Máy tính (VS Code + tiện ích LuaPanda, chế độ chờ kết nối cổng 8818), rồi gọi từ CHÍNH máy đó:
```sh
curl -X POST -H "Authorization: Bearer <token>" "http://<iPhone>:46980/api/script/main.lua/debug?debug_port=8818"   # 46980 = cổng Web Control mặc định
```
Script `main.lua`:
```lua
local answer = 42          -- đặt điểm dừng ở dòng dưới trong VS Code
local x = answer * 2
sys.log("x = " .. x)      -- xem/đổi biến x trong khung Variables rồi Continue
```
Trong phiên gỡ lỗi script cũng gọi được `debug.sethook`:
```lua
local n = 0
debug.sethook(function(ev) n = n + 1 end, "", 10000)   -- mỗi ~10000 lệnh (bội 2000)
for i = 1, 1e6 do end
debug.sethook()                                       -- gỡ; Dừng vẫn hoạt động suốt thời gian này
```

## Kiểm thử
- `tests/luadebug.c` (regression `run-automation.sh` mục 3n1 + ASan/UBSan/LSan): bộ chuyển đổi LuaPanda GIẢ trong cùng tiến
  trình nói giao thức JSON `…|*|\n` — D1 initSuccess → setBreakPoint → stopOnBreakpoint (đúng tệp/dòng) → getVariable (biến
  cục bộ đúng) → setVariable (script thấy giá trị mới) → continue → chạy hết; D2 Dừng khi đứng ở điểm dừng < 2 s; D3 không có
  VS Code vẫn chạy hết; D4 Dừng lúc chờ initSuccess < 2 s; D5 hook nối chuỗi (đếm/gỡ/vòng vô hạn + Dừng/theo luồng); D6 không
  hàm ẩn nào lộ qua getupvalue + setlocal/setupvalue nội bộ lỗi + đối chứng dương; D7 phiên thường không có gì ở trên + require
  thư viện chuẩn; D8 `socket.sleep(30)`/`receive` 60 s/`select` 60 s + Dừng < 2 s (chỉ bấm Dừng khi LuaSocket ĐÃ vào chờ VÀ
  đã xong ít nhất một lát chờ — bộ đếm `moc_luasocket_waiting`/`moc_luasocket_slices`, R34-10); D9 thông số sai; D10 hàm hook người dùng lặp vô hạn (đếm/dòng) → Tạm dừng được hỏi + Dừng
  cắt được, không gọi lồng, lỗi trong hook bắt được; D11 `sethook` liên tục → Tạm dừng/Dừng vẫn hiệu lực; D12 hạn chờ khối
  0,3 s / khối + tổng / tổng 0,4 s / `select` 0,3 s / `sleep` 0,25 s; D13 luồng vào liên tục + Dừng (không đọc tiếp hàng trăm
  MB); D14 lần chạy chồng lấn bị từ chối rồi chạy lại được; D15 lớp I/O LuaSocket (send/sendto/recv/recvfrom/write/read) có
  dữ liệu/chỗ trống SẴN + Dừng → IO_CLOSED, không chuyển byte nào (tất định) + đối chứng; D16 hạn `1e300`/`math.huge`/tổng
  `1e300` + Dừng < 2 s; D16m hạn 0,1–20 ms (poll khối/tổng, select) chờ đủ — gọi thẳng `socket_waitfd`/`socket_select`, đo
  bằng cùng đồng hồ đơn điệu (chế độ tổng sai lệch ≤ 5 µs do LuaSocket trừ thời gian đã qua theo `gettimeofday`). Kiểm âm R33/R34: xem `REVIEW_STATUS.md`.
- `tests/webapi/main.swift` (swiftc trên Linux): quy tắc cổng `WebApiCompat.debugPort` (mặc định, thứ tự query/tiêu đề,
  `a or b`, spawn_args ghi đè, boolean, giá trị hỏng, như tonumber — hex thực định trị dài + mũ bù trừ như `strtod`, R34-07) + `isDebugRoute` (`/api/script/debug` là script tên debug).
- `tests/scriptpackage/main.swift`: đọc tar (ustar/prefix, GNU `L`, pax `x` path/size, `g`, base-256, tổng có dấu, cụt, sai
  tổng, `..`, tên > 255 byte, sâu > 64, > 10 000 mục, siêu dữ liệu treo cuối gói, trần 2^40 Int64), giải nén thật (xoá thư mục
  cũ, đích symlink ra ngoài không bị đụng, đích là tệp → lỗi, XPP (thay `<tên>.xpp`, gói thiếu `Info.lua` → lỗi và giữ bản cũ), `.config` quá lớn, mục sau đè, cổ
  điển, cổ điển chỉ cập nhật tệp phụ, cổ điển trùng thư mục giải nén, gói rỗng, tệp chạy là symlink, nội dung chụp trong khoá,
  đọc tối đa giới hạn + 1, tệp chạy thiếu/thư mục/không quyền đọc, tệp/thư mục chồng nhau (5 dạng), tệp trùng chỗ, cổ điển
  ghi đè chính gói `.tep`/`.tar`, tên chỉ khác hoa/thường, gói là symlink), `launch.json` (`a or b`, null, chú thích), rồi mã chạy gói CHẠY THẬT trong
  engine (`tests/pickerrun.c`: require module cùng gói, số dòng giữ nguyên, tên gói có `" \ '` + UTF-8; đối chứng thiếu tiền tố).
- `tests/release-validate.sh`: nguồn LuaSocket/LuaPanda trong `project.yml`, bản vá Dừng/SIGPIPE có mặt, `socket.core` chỉ
  gắn trong phiên gỡ lỗi.

## Chưa kiểm / giới hạn
- Chưa chạy trên iPhone: route Swift (`WebControl.swift`, `NWConnection.endpoint`) chỉ kiểm cú pháp trên Linux; iOS sẽ hỏi
  quyền **Mạng cục bộ** lần đầu (`NSLocalNetworkUsageDescription` — Info.plist, không phải entitlement).
- App phải ở tiền cảnh (iOS treo mạng của app nền).
- Không gỡ lỗi/chạy `.xxt` (định dạng mã hoá riêng của bản gốc).
- `count` của hook người dùng chính xác tới bội 2000 lệnh.
- Hàm hook người dùng chạy với hook engine BẬT (để Dừng cắt được) — sự kiện dòng/gọi bên trong chính hàm hook không tới hook
  người dùng (như Lua gốc) nhưng vẫn tốn một lần vào/ra hook C mỗi sự kiện: LuaPanda chế độ Lua thuần chậm thêm một chút.
