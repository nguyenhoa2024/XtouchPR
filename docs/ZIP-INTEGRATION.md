# ZIP-INTEGRATION — zip.* (minizip-ng 4.0.7, AES-256)

> Ngày 2026-12-20 (V7). Trạng thái: **SOURCE IMPLEMENTED + LINUX-TESTED — NATIVE BUILD PENDING**. Backend THẬT = minizip-ng 4.0.7 (`iOS/ZipBackend.c`), hỗ trợ **ZIP mật khẩu + AES-256 WinZip + deflate**. Kiểm thử đầy đủ trên Linux với CHÍNH backend minizip-ng (`tests/zipaes.c`, nhóm 3m) — không chỉ bản STORE tham chiếu. iOS dùng CommonCrypto (`mz_crypt_apple.c`); build cần macOS+Xcode. **device-tested = 0.** (ZIPFoundation/`ZipHost.swift` cũ đã nghỉ, loại khỏi build.)

## 1. Kiến trúc (an toàn nằm ở ENGINE, không ở host)
Host **chỉ** là codec/container; **toàn bộ logic an toàn** (chống zip-slip, ngân sách chống zip-bomb, ghi file khi extract) nằm trong engine C `iOS/AutoBridge.c` → **kiểm thử được trên Linux** không cần ZIPFoundation.

| Lớp | File | Vai trò |
|---|---|---|
| Engine (object-model Lua + an toàn) | `iOS/AutoBridge.c` (khối `zip.*`) | `zip.open`, metatable `moc.zip`, phương thức, chống zip-slip, ngân sách, ghi file |
| Hợp đồng host (C extern) | `iOS/AutoBridge.c` (externs `moc_host_zip_*`) | 8 hàm: open/**open2**/count/entry_name/entry_size/read/add/close (open2 thêm mật khẩu+aes) |
| **Host THẬT (iOS + Linux)** | `iOS/ZipBackend.c` → `third_party/minizip-ng/` | minizip-ng 4.0.7: AES-256 WinZip + mật khẩu + deflate + CRC + UTF-8. iOS=CommonCrypto, Linux test=OpenSSL. |
| ~~Host cũ~~ | ~~`iOS/ZipHost.swift`~~ | **ĐÃ NGHỈ** (ZIPFoundation, không mã hoá) — đã xoá cùng gói ZIPFoundation 2026-12-22; trình quản lý tệp dùng `iOS/ZipFiles.swift` trên cùng backend |
| Host tham chiếu (test cũ) | `tests/hoststub.c` | STORE-only thuần C cho nhóm zip không-mật-khẩu; `-DMOC_NO_HOSTSTUB_ZIP` tắt khi dùng backend THẬT |
| Test | `tests/zipapi.c` (STORE object-model + zip-slip) · **`tests/zipaes.c`** (minizip-ng THẬT: mật khẩu/AES/sai-pw/Unicode/CRC/entry-lớn) |

## 2. API Lua (kiểu brimworks/lua-zip gốc: `zip.open(path, zip.CREATE | zip.EXCL)`)
```lua
local a = zip.open(path [, flags [, password [, aes]]])
                                     -- flags: zip.CREATE|zip.EXCL|zip.TRUNCATE|zip.RDONLY (mặc định RDONLY)
                                     -- password: chuỗi (bỏ/nil = không mã hoá)
                                     -- aes: bool, mặc định true khi có password → AES-256 WinZip; false = ZipCrypto cổ điển
                                     -- trả archive (userdata) hoặc nil,err
                                     -- Đọc entry với sai/thiếu mật khẩu → a:read(i) báo lỗi (CRC/auth)
a:count()            -- = a:num_entries(): số entry
a:name(i)            -- tên entry thứ i (1-based)
a:size(i)            -- kích thước giải nén (byte)
a:read(i)            -- → chuỗi nội dung entry i
a:add(name, data)    -- thêm entry từ chuỗi
a:add_file(name, src)-- thêm entry từ file trên đĩa
a:extract(destdir)   -- giải nén TẤT CẢ (an toàn) → số file; LỖI nếu phát hiện zip-slip
a:close()            -- hoàn tất/ghi archive (chế độ CREATE)
```
Hằng số: `zip.CREATE=1 · zip.EXCL=2 · zip.TRUNCATE=4 · zip.RDONLY=8` (bitmask).

## 3. Phòng thủ (đã test)
- **Chống zip-slip**: `zip_safe_join` từ chối entry có tên rỗng / tuyệt đối (`/…`) / chứa `\\` / có bất kỳ thành phần `..`. `extract` một archive chứa `../evil.txt` → **ném lỗi "zip-slip"** (test khẳng định).
- **Chống zip-bomb / giới hạn dung lượng**: `ZIP_MAX_ENTRY_BYTES=64 MiB`/entry · `ZIP_MAX_TOTAL_BYTES=256 MiB` tổng khi extract · `ZIP_MAX_ENTRIES=20000`.
- **Ownership (P2a)**: userdata archive tạo TRƯỚC khi gọi host → `__gc` đóng/huỷ handle kể cả khi Lua OOM longjmp; buffer `read` host-malloc, engine `free()`.
- **Xử lý lỗi**: mọi hàm host trả `!=0` → `luaL_error` với thông điệp tiếng Việt rõ ràng; `read`/`extract` kiểm kích thước trước khi cấp phát.

## 4. Kiểm thử (Linux, host tham chiếu STORE)
`bash tests/run-automation.sh` → bước **3e** build+chạy `tests/zipapi.c`:
- tạo zip (CREATE|EXCL) + `add` 2 entry + `add_file` 1 entry → close (ghi STORE thật)
- mở lại RDONLY → `count==3`, tên/size đúng, `read` khớp byte
- `extract` → 3 file đúng nội dung (gồm thư mục con `sub/`)
- archive độc `../evil.txt` → `extract` **bị chặn (zip-slip)**
- dùng sau `close` → lỗi
Kết quả: **ZIPAPI OK**, sạch dưới **ASan+UBSan** (không rò rỉ/UB).

## 5. Còn lại (cần macOS — NATIVE BUILD PENDING)
- Biên dịch `iOS/ZipBackend.c` + `third_party/minizip-ng` (CommonCrypto) trong target Moc.
- Kiểm với **deflate thật** + file lớn + archive do công cụ khác tạo, trên iPhone (Instruments: rò rỉ/RAM).
- **KHÔNG tuyên bố PASS native** cho đến khi compile + test thiết bị. Host tham chiếu STORE chỉ chứng minh LOGIC engine.
