# RUNTIME-PATH-MANAGER — quản lý đường dẫn runtime thống nhất

> Trạng thái: SOURCE-READY. Mục tiêu §4 directive: một mô hình path nhất quán cho
> Lua Engine, Native Engine, UI, OCR, OpenCV, File Manager, Script Manager —
> không hardcode, phân biệt RO/RW, bảo toàn khi cập nhật, hỗ trợ Unicode.

## Nguyên tắc

1. **Một nguồn sự thật**: mọi đường dẫn gốc đến từ host iOS qua `FileManager`
   (Swift) và lộ cho Lua qua `app.bundle_path()` / `app.data_path()`. Không tầng
   nào tự dựng UUID hay đường dẫn tuyệt đối, trừ thư mục chính của bản gốc trong `iOS/AppScope.swift`.
2. **RO vs RW tách bạch**: tài nguyên đóng gói đọc từ `bundle_path`; mọi ghi vào
   `data_path` (thư mục chính) hoặc Library/Caches/tmp. Xem IOS-PATH-MATRIX.md §3.
3. **Tự khởi tạo**: thư mục con của app (`scripts/`, `lua/`, `images/`, `logs/`,
   `config/`) được tạo khi mở app lần đầu nếu chưa có (FIRST-LAUNCH-CHECKLIST.md).
4. **Không phụ thuộc JB**: không `/var/jb`, không `/Applications`, không container
   app khác (`/var/mobile/Media/1ferver` là ngoại lệ có chủ ý). Chạy được trên iOS 15–17 non-JB.

## Thành phần và đường dẫn dùng

| Thành phần | Gốc RO | Gốc RW | Ghi chú |
|---|---|---|---|
| Lua Engine (`file.*`, `sys.realpath`) | `bundle_path` | `data_path` | POSIX stdio; OS sandbox giới hạn |
| Native Engine (zip, ftp, image) | — | `data_path`, `tmp` | ghi tạm vào `tmp/` rồi move |
| OCR (`vocr`) | `bundle_path/Resources/tessdata` | `Library/Application Support/tessdata` nếu nạp động | models đóng gói RO |
| OpenCV (`cv`) | `bundle_path` (ảnh mẫu) | `data_path`, `tmp` | Full OpenCV cần build Actions |
| File Manager (UI) | `bundle_path` (demo) | `data_path` | hiển thị cây `Documents/` |
| Script Manager (UI) | — | `data_path/scripts` | CRUD script người dùng |
| Widget (appex) | — | App Group container | READY-PENDING App Group entitlement |

## Trạng thái triển khai

- **FULL (Linux-test được)**: `file.*`, `sys.realpath`, zip/ftp/image ghi tmp.
- **SOURCE-READY (cần DEVICE-TEST)**: ánh xạ `bundle_path`/`data_path` thực tế,
  tự tạo thư mục lần đầu (Swift, không compile được trên Linux).
- **READY-PENDING-PERMISSION**: App Group container cho Widget (cần entitlement
  `group.com.xtouchpr.*` — chủ dự án xin; không tự sửa Entitlements.plist).

## Việc còn lại (khả thi, chưa làm)

- [ ] (tùy chọn) Thêm namespace tiện ích `path.*` trong PRELUDE (join/scripts/lua/
  logs/tmp dựng trên `app.data_path()`) — thuần Lua, Linux-test được. Chưa thêm để
  tránh mở rộng bề mặt chưa cần; `app.bundle_path()`+`app.data_path()` đã đủ dựng
  đường dẫn.
- [x] Đường dẫn script cũ `/var/mobile/Media/1ferver/...`: thư mục chính là đúng chỗ đó khi ghi được, ngược lại engine
  tự dẫn về thư mục chính (`docs/IOS-PATH-MATRIX.md` §2b1).
