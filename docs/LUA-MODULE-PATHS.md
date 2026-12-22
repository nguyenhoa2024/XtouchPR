# LUA-MODULE-PATHS — nạp module & tài nguyên Lua trên XtouchPR

> Trạng thái: SOURCE-READY (logic Linux-test được). Giữ **Lua 5.4**. Nguồn:
> `iOS/AutoBridge.c` (PRELUDE ~dòng 3595–3640, bảng đăng ký ~3820+).

## 1. Mô hình nạp module (require/package)

`require`/`package` bị **SANDBOX có chủ đích**: chỉ tra `package.preload` (bảng nội
bộ trong tiến trình). **KHÔNG** nạp `.lua`/`.so` từ đĩa.

- Lý do bảo mật: không thực thi mã ngoài tầm kiểm soát (không `require` file tùy ý,
  không nạp thư viện động → giảm bề mặt tấn công, phù hợp app non-JB trên App Store-like).
- Module dựng sẵn qua preload: `lfs` (ánh xạ sang `sys.*`/`file.*`), `posix.*` (chỉ
  các hàm back được bằng năng lực THẬT; hàm không hỗ trợ → `require` báo lỗi rõ).
- `package.path` / `package.cpath`: KHÔNG dùng để quét đĩa (theo thiết kế). Nếu script
  cũ đặt `package.path`, giá trị được chấp nhận nhưng loader vẫn chỉ tra preload.

| Thành phần | Trạng thái | Ghi chú |
|---|---|---|
| `require 'lfs'` | SOURCE-READY | preload, ánh xạ năng lực thật |
| `require 'posix'` / `posix.*` | SOURCE-READY (một phần) | chỉ hàm back được; còn lại lỗi rõ = PLATFORM-UNSUPPORTED |
| `require '<file trên đĩa>'` | PLATFORM-UNSUPPORTED (chủ đích) | sandbox: không nạp file; báo lỗi rõ |
| `dofile`/`loadfile` | SOURCE-READY | đọc file trong sandbox app qua `file.*`; mode an toàn |
| `package.cpath` (.so) | PLATFORM-UNSUPPORTED | iOS non-JB không nạp dylib bên thứ ba lúc chạy |

## 2. Đọc/ghi file & tài nguyên

- File I/O: namespace `file.*` (POSIX stdio) — đọc/ghi theo đường dẫn trong sandbox
  app; iOS OS tự giới hạn vào container. Xem IOS-PATH-MATRIX.md.
- Ảnh: `image.load_file` (host Vision/ImageIO) — SOURCE-READY, cần DEVICE-TEST.
- Tài nguyên đóng gói: đọc từ `app.bundle_path()` (RO).
- Đăng ký native module: bảng C đăng ký qua `luaL_requiref`/`reg(L,ns,fns)` lúc khởi
  tạo state — SOURCE-READY, Linux-test (apicover kiểm đủ namespace tồn tại).

## 3. Tương thích đường dẫn script cũ (XXTouch)

Script XXTouch cũ hay dùng đường dẫn tuyệt đối kiểu `/var/mobile/Media/1ferver/...`.
Đã làm (2026-12-22): thư mục chính là đúng đường dẫn đó khi hệ thống cho ghi; khi không,
engine dẫn mọi đường dẫn ấy về thư mục chính. Quy tắc và giới hạn: `IOS-PATH-MATRIX.md` §2b1.
Test: `tests/handbook/origpath.lua`. Trên máy thật chưa thử.

## 4. Phân loại

| Hạng mục | Phân loại |
|---|---|
| require preload (lfs, posix hỗ trợ) | SOURCE-READY, Linux TEST-PASS (apicover) |
| dofile/loadfile sandbox | SOURCE-READY, Linux TEST-PASS |
| đăng ký native module | SOURCE-READY, Linux TEST-PASS (176-API cover) |
| nạp .lua/.so từ đĩa | PLATFORM-UNSUPPORTED (chủ đích bảo mật) |
| ánh xạ path script cũ | SOURCE-READY, test Linux (`tests/handbook/origpath.lua`); DEVICE-TEST-PENDING |
| image/resource load trên máy | DEVICE-TEST-PENDING |
