# LuaSocket — nguồn gốc & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | LuaSocket (TCP/UDP/DNS cho Lua) — **chỉ phần lõi `socket.core`** (C), không có `socket.lua`/http/ftp/smtp/mime/unix/serial |
| Phiên bản | **3.1.0** |
| Tác giả | Diego Nehab và cộng sự |
| Giấy phép | **MIT** (xem `LICENSE`) |
| Nguồn chính thức | https://github.com/lunarmodules/luasocket/archive/refs/tags/v3.1.0.tar.gz |
| SHA-256 (tarball) | `bf033aeb9e62bcaa8d007df68c119c966418e8c9ef7e4f2d7e96bddeca9cca6e` |
| Dùng cho | Trình gỡ lỗi từ xa `/api/script/<p>/debug` — LuaPanda (`Lua/luapanda/`) gọi `require("socket.core").tcp()` để kết nối NGƯỢC tới máy chạy VS Code (như bản gốc). |

## Tệp lấy từ upstream (`src/`)
`luasocket.c/.h timeout.c/.h buffer.c/.h io.c/.h auxiliar.c/.h compat.c/.h options.c/.h inet.c/.h except.c/.h select.c/.h
tcp.c/.h udp.c/.h usocket.c/.h socket.h pierror.h` — byte-nguyên upstream, TRỪ `usocket.c` và `timeout.c` (vá bên dưới).
`moc_luasocket.h` do XtouchPR viết.

## Sửa cục bộ (chỉ hai mục đích)
1. **Dừng được** — mọi chờ chặn chia lát ≤ `MOC_LUASOCKET_SLICE_MS` (100 ms) và hỏi `moc_luasocket_stopping()`
   (engine gắn `moc_host_should_stop` qua `moc_luasocket_set_stop` khi mở phiên gỡ lỗi):
   - `usocket.c socket_waitfd` (poll): Dừng → `IO_CLOSED` ("closed"); `socket_connect`: Dừng giữa lúc kết nối → `IO_CLOSED`;
   - `usocket.c socket_select`: lát + khôi phục tập fd mỗi lát; Dừng → `-1/ECANCELED`;
   - `timeout.c timeout_lua_sleep` (`socket.sleep`): ngủ tới hạn theo đồng hồ đơn điệu, từng lát; Dừng → thôi ngủ; NaN → 0.
   - Hạn của MỖI lần chờ (poll/select) = lúc vào + `timeout_getretry`, tính lại theo `CLOCK_MONOTONIC` sau mỗi lát/EINTR
     (R33-03); so sánh double trước khi ép kiểu (hạn cực lớn/`math.huge` — R34-05); làm tròn LÊN ms/µs và chỉ báo timeout khi
     đồng hồ đơn điệu đã qua hạn (R34-06).
   - `socket_send/sendto/recv/recvfrom/write/read`: hỏi Dừng ở đầu MỖI vòng (luồng vào/ra liên tục không cần chờ — R33-04).
   - Bộ đếm cho test: `moc_luasocket_waiting` (đang chờ) + `moc_luasocket_slices` (lát đã xong) — R33-10/R34-10.
   - Nhánh `SOCKET_SELECT` của `socket_waitfd` (không vá) bị cấm biên dịch bằng `#error` (R35-04).
   Engine còn bọc mọi hàm/phương thức `socket.core` (`dbg_sock_call`, `iOS/AutoBridge.c`) để lời gọi bị Dừng ném
   "Đã dừng" NGAY (như `sys.msleep`). Phân giải tên (`getaddrinfo`) vẫn chặn theo thời hạn của hệ điều hành.
2. **Không đổi tín hiệu cả tiến trình** — bỏ `signal(SIGPIPE, SIG_IGN)` trong `socket_open`; thay bằng `SO_NOSIGPIPE` trên
   từng socket tạo/nhận (Apple) + cờ `MSG_NOSIGNAL` ở `send`/`sendto` (Linux).

Kiểm các bản vá: `cmp` với tarball (chỉ `usocket.c`, `timeout.c` khác; `moc_luasocket.h` mới) — xem diff bằng
`diff -u <upstream>/src/usocket.c third_party/luasocket/src/usocket.c`.

## Tra CVE (2026-12-22, tìm kiếm công khai)
Không thấy CVE nào nộp cho chính LuaSocket. Liên quan gián tiếp: CVE-2023-32668 (LuaTeX < 1.17.0 bật thư viện socket MẶC ĐỊNH
→ tài liệu gửi yêu cầu mạng tuỳ ý) — XtouchPR tránh đúng mẫu này: `socket.core` CHỈ gắn trong phiên gỡ lỗi `/api/script/<p>/debug`
(đã xác thực), phiên chạy thường `require('socket.core')` lỗi (`tests/luadebug.c` D7, `release-validate`). CVE-2017-18265 là lỗi
Prosody (không tương thích một bản lua-socket Debian), không áp dụng. Cần tra lại khi nâng cấp.

## Tích hợp & phạm vi
- Biên dịch tĩnh trong app: nguồn `- path: third_party/luasocket/src` của `project.yml`. Test Linux: `tests/luadebug.c`
  (dịch riêng từng tệp với `-D_DEFAULT_SOURCE` để glibc lộ `inet_aton/NI_MAXHOST/u_short/h_errno`; iOS/macOS không cần).
- **Chỉ có trong PHIÊN GỠ LỖI**: `package.preload['socket.core']` được gắn bởi `dbg_session_setup` khi chạy qua
  `moc_auto_run_debug` (route `/api/script/<p>/debug`). Script chạy thường (`/run`, app, lịch) KHÔNG `require` được
  `socket.core` (test `D7`).
- `iOS/AutoBridge.c` tham chiếu `luaopen_socket_core`/`moc_luasocket_set_stop` dạng **weak**: bản build không liên kết
  LuaSocket → `moc_auto_run_debug` báo lỗi rõ. Lưu ý: tham chiếu weak KHÔNG kéo thành viên khỏi thư viện tĩnh `.a` — phải
  liên kết tệp đối tượng trực tiếp (Xcode làm vậy với `sources`).

## Quét bảo mật (2026-12-22)
- Không `system/popen/exec*/fork/dlopen`; I/O = socket BSD + `getaddrinfo`; không đọc/ghi tệp.
- Socket chỉ mở khi script (hoặc LuaPanda) gọi; quyền iOS: **Mạng cục bộ** (`NSLocalNetworkUsageDescription` — Info.plist,
  KHÔNG phải entitlement). Không vượt sandbox iOS.
