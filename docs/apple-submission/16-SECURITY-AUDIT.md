# 16 — Security Audit (kiểm toán an toàn)

> XtouchPR · HEAD sau merge final · 2026-12-20. Tổng hợp kiểm toán an toàn bộ nhớ, sandbox, mạng, mã hoá.

## 1. An toàn bộ nhớ (memory safety)
- **ASan + UBSan** (`-fsanitize=address,undefined -fno-sanitize-recover=all`, `ASAN_OPTIONS=detect_leaks=1`) chạy trên: codec/json/base64, dataapi (http+crypto), apicover (thread/timer/coroutine/clipboard/device/plist), imgops, cv, lpeg, plistenc, strtableapi, integchain, stability, **zipaes** → **tất cả SẠCH** (0 leak/UAF/UB).
- **Strict compile** `-std=c11 -Wall -Wextra -Werror`: `iOS/AutoBridge.c`, `iOS/ZipBackend.c` → sạch.
- **Kiểm toán thủ công site cấp phát** `AutoBridge.c`: cbuf_reserve/dyn_add/hough_lines/hough_circles/file-read/img-budget đều có overflow-guard + realloc-into-temp + check-fail + free-on-error đúng.
- **Vá V7**: `reader_enum` (ZipBackend.c) — use-after-free/double-free trên đường lỗi realloc + chặn tràn số nguyên trước `cap*=2`. Đã xác minh ASan sạch.

## 2. Ổn định (stability)
`tests/stability.c` (ASan): 2000 vòng chạy liên tiếp (RSS tăng 0 KiB chế độ thường), start/stop, phục hồi sau lỗi (pcall→longjmp), 256 coroutine×20, dữ liệu 1 MiB, lồng 2000 tầng (lỗi gọn, không segfault), trần RAM 256 MiB. **Không crash/leak/deadlock.**

## 3. Sandbox / ranh giới bảo mật iOS
- **Không vượt** cơ chế bảo mật iOS. Entitlements thu gọn tối thiểu (2 khoá HID private); đã gỡ `platform-application`/`no-sandbox`/`QuartzCore.secure-mode` (sự cố P0 crash khởi chạy — `docs/CRASH-P0.md`).
- `require` của Lua bị **sandbox về `package.preload`** — KHÔNG nạp .so/đĩa → chặn RCE.
- **KHÔNG** hiện thực `http.lua` raw-socket (nguy cơ RCE) — từ chối có chủ đích.
- **KHÔNG** alien/FFI.
- 17 API PP không được bịa alias để vượt rào (xem [10-PLATFORM-LIMITATIONS.md](10-PLATFORM-LIMITATIONS.md)).

## 4. An toàn file / archive
- **Zip-slip**: engine từ chối thành phần `..`, `/`, `\` khi extract (test `zipapi.c` + `zipaes.c`).
- **Zip-bomb**: trần `ZIP_MAX_ENTRY_BYTES` 64 MiB / `ZIP_MAX_TOTAL_BYTES` 256 MiB / `ZIP_MAX_ENTRIES` 20000 ở engine; backend thêm trần 256 MiB/entry khi đọc.
- File read: trần 128 MiB, kiểm lỗi I/O, free trên mọi đường.

## 5. Mạng
- **Remote Control client (XXTouch LAN)**: chỉ HTTP (XXTouch Classic :46952); **từ chối hạ cấp HTTPS→HTTP** (vá V7) + timeout request 8s/resource 30s; không `waitsForConnectivity`.
- **Web Control server**: `NWListener` TLS (Security/CommonCrypto) cổng 46980, epoch-guard chống callback kết nối cũ.
- `NSAppTransportSecurity`: `NSAllowsArbitraryLoads` (từ 2026-12-23): script gọi được địa chỉ `http://` bất kỳ như bản gốc. Máy chủ giấy phép vẫn dùng HTTPS.
- **KHÔNG** gửi dữ liệu người dùng ra ngoài; không tích hợp license/đăng ký thiết bị.

## 6. Mã hoá
- Dùng **thư viện chuẩn**, không tự viết thuật toán: CryptoKit/CommonCrypto (host), OpenSSL (chỉ test Linux), minizip-ng AES-256 WinZip (ZIP). digest/hmac/pbkdf2 phần C kiểm I&T.

## 7. Quyền riêng tư
- Privacy manifest khai báo: UserDefaults/FileTimestamp/SystemBootTime (reason codes hợp lệ); **NSPrivacyTracking=false**, **NSPrivacyCollectedDataTypes rỗng**. Xem [12-PRIVACY-MANIFEST.md](12-PRIVACY-MANIFEST.md).

## Giới hạn kiểm toán (trung thực)
- ASan/UBSan chạy trên **Linux host-stub**, KHÔNG thay cho kiểm trên iOS thật (CommonCrypto/Vision/OpenCV/NWListener native chưa verify thiết bị).
- Chưa kiểm race/deadlock dưới tải thực iOS, chưa đo RAM/CPU trên iPhone (device 0/24).
- Không coi hoststub/swift-parse là native. Không tuyên bố an toàn tuyệt đối khi chưa chạy thiết bị.
