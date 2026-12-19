# ZIP-INTEGRATION — zip.* (ZIPFoundation)

> Ngày 2026-12-19. Trạng thái: **SOURCE IMPLEMENTED — NATIVE BUILD PENDING**. Logic engine đã viết + test đầy đủ trên Linux (bản host tham chiếu STORE); host THẬT dùng ZIPFoundation (deflate) chỉ biên dịch trên macOS+Xcode. **device-tested = 0.**

## 1. Kiến trúc (an toàn nằm ở ENGINE, không ở host)
Host **chỉ** là codec/container; **toàn bộ logic an toàn** (chống zip-slip, ngân sách chống zip-bomb, ghi file khi extract) nằm trong engine C `iOS/AutoBridge.c` → **kiểm thử được trên Linux** không cần ZIPFoundation.

| Lớp | File | Vai trò |
|---|---|---|
| Engine (object-model Lua + an toàn) | `iOS/AutoBridge.c` (khối `zip.*`) | `zip.open`, metatable `moc.zip`, phương thức, chống zip-slip, ngân sách, ghi file |
| Hợp đồng host (C extern) | `iOS/AutoBridge.c` (externs `moc_host_zip_*`) | 7 hàm: open/count/entry_name/entry_size/read/add/close |
| Host THẬT (iOS) | `iOS/ZipHost.swift` | `#if canImport(ZIPFoundation)` → ZIPFoundation; `#else` stub trả lỗi |
| Host tham chiếu (test Linux) | `tests/hoststub.c` | STORE-only thuần C (không nén, không phụ thuộc ngoài) |
| Test | `tests/zipapi.c` | create/add/add_file/count/name/size/read/extract + **chặn zip-slip** + đóng an toàn |

## 2. API Lua (kiểu brimworks/lua-zip gốc: `zip.open(path, zip.CREATE | zip.EXCL)`)
```lua
local a = zip.open(path [, flags])   -- flags: zip.CREATE|zip.EXCL|zip.TRUNCATE|zip.RDONLY (mặc định RDONLY)
                                     -- trả archive (userdata) hoặc nil,err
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
- Biên dịch nhánh `canImport(ZIPFoundation)` của `ZipHost.swift` với package ZIPFoundation (đã khai trong `project.yml`).
- Kiểm với **deflate thật** + file lớn + archive do công cụ khác tạo, trên iPhone (Instruments: rò rỉ/RAM).
- **KHÔNG tuyên bố PASS native** cho đến khi compile + test thiết bị. Host tham chiếu STORE chỉ chứng minh LOGIC engine.
