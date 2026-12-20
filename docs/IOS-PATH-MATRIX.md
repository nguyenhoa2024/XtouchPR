# IOS-PATH-MATRIX — XtouchPR ↔ iOS sandbox ↔ XXTouch (MKTouch) tham chiếu

> Trạng thái: SOURCE-READY. Thiết bị tham chiếu iPhone 6s (iPhone8,1), iOS 15.8.8
> (build 19H422), arm64, RAM ~2GB, 2 lõi. XtouchPR **chưa cài** trên thiết bị →
> cột "đường dẫn thực tế trên máy" là mô hình SANDBOX iOS chuẩn, chưa DEVICE-TEST.
> Không hardcode UUID container, không đường dẫn JB (`/var/jb`), không đường dẫn
> Ubuntu, không đường dẫn app khác. Xác nhận bằng grep (xem §Kiểm chứng).

## 1. Nguồn đường dẫn (không hardcode)

Mọi đường dẫn runtime bắt nguồn từ **host iOS** qua 2 hook công khai, không tiến
trình đặc biệt, không entitlement:

| Lua API | Host key | Ý nghĩa | Ghi? |
|---|---|---|---|
| `app.bundle_path()` | `bundle_path` | `.../XtouchPR.app` (bundle) | CHỈ ĐỌC |
| `app.data_path()` | `data_path` | container `Documents/` của app | ĐỌC/GHI |

Swift lấy từ `FileManager` chuẩn (`.documentDirectory`, `Bundle.main`) — không
UUID cứng; iOS tự ánh xạ UUID container khi chạy. Nguồn: `iOS/AppInfo.swift`,
`iOS/DocumentArchive.swift` (grep xác nhận 0 UUID/absolute hardcode).

## 2. Bảng đối chiếu thư mục

| Vai trò | XXTouch/MKTouch (JB, tham chiếu) | XtouchPR (iOS non-JB sandbox) | Quyền | Phân loại |
|---|---|---|---|---|
| Bundle app | `/Applications/XXTExplorer.app` hoặc `/var/containers/Bundle/Application/<UUID>/XXTExplorer.app` | `<Bundle>/XtouchPR.app` = `app.bundle_path()` | RO | FULL |
| Tài nguyên gốc (lua lib, models, web, snippets) | `XXTExplorer.app/1ferver/{lua,bundles,models,snippets,tessdata,web}` | `XtouchPR.app/Resources/...` (Copy Bundle Resources) | RO | READY (xem PACKAGE-CONTENT-MANIFEST) |
| Documents người dùng | `/var/mobile/Media/1ferver/` | `<App>/Documents/` = `app.data_path()` | RW | FULL |
| Scripts người dùng | `.../1ferver/lua/scripts` | `Documents/scripts/` | RW | FULL (tự tạo) |
| Lua lib ghi được | `.../1ferver/lua` | `Documents/lua/` | RW | FULL (tự tạo) |
| Ảnh/chụp màn hình | `.../1ferver/` ad-hoc | `Documents/images/` + Photos qua `utils.video_to_album` | RW | FULL / PLATFORM |
| OCR models (tessdata) | `.../1ferver/tessdata` | `XtouchPR.app/Resources/tessdata` (RO) + copy sang `Library/Application Support/tessdata` nếu cần nạp động | RO/RW | READY |
| Logs | thư mục app | `Documents/logs/` (hoặc `Library/Caches/logs`) | RW | FULL |
| Cấu hình | plist riêng | `Library/Preferences` (UserDefaults) + `Documents/config.json` | RW | FULL |
| Caches tạm | — | `Library/Caches/` | RW | FULL |
| Tạm thời | `/tmp` | `tmp/` (NSTemporaryDirectory) | RW | FULL |
| App Group (Widget chia sẻ) | — | `group.com.xtouchpr.XXExplorer` container | RW | READY-PENDING (cần App Group entitlement — chủ dự án xin) |

## 3. Chỉ đọc vs ghi được

- **CHỈ ĐỌC**: toàn bộ trong `app.bundle_path()` (`.app`). iOS ký bundle → ghi là
  lỗi. Tài nguyên đóng gói (lua lib gốc, models, web, snippets) ở đây.
- **GHI ĐƯỢC**: `Documents/`, `Library/`, `Library/Caches/`, `tmp/`. Dữ liệu
  người dùng + thư mục tự tạo nằm ở đây → **bảo toàn khi cập nhật app** (chỉ `tmp`
  và `Caches` có thể bị hệ thống dọn).

## 4. Cập nhật app không mất dữ liệu

`Documents/` và `Library/` (trừ Caches) được iOS giữ qua các lần cập nhật IPA/TIPA.
Mọi dữ liệu người dùng (scripts, config, logs, lua lib ghi được) nằm trong
`app.data_path()` → an toàn. Tài nguyên RO luôn lấy từ bundle mới → tự cập nhật.

## 5. Unicode / tên file tiếng Việt, tiếng Trung

Engine dùng POSIX stdio (`fopen`) với chuỗi UTF-8 nguyên trạng; APFS trên iOS
lưu tên file UTF-8 (chuẩn hóa NFC/NFD do hệ thống). Không chuyển mã, không ASCII
hóa → tên Unicode được giữ. (SOURCE-READY; cần DEVICE-TEST để xác nhận NFC/NFD.)

## 6. Mô hình nạp module (require) — bảo mật

`require`/`package` bị **SANDBOX**: chỉ tra `package.preload` nội bộ, KHÔNG nạp
`.lua`/`.so` từ đĩa (`iOS/AutoBridge.c` ~dòng 3595). Lý do: không thực thi mã
ngoài ngoài tầm kiểm soát. Hệ quả cho path:
- Module dựng sẵn (`lfs`, `posix.*` các hàm back được) nạp qua preload — không phụ
  thuộc đường dẫn đĩa.
- Script người dùng vẫn đọc/ghi file bằng `file.*` theo đường dẫn tuyệt đối trong
  sandbox (OS iOS tự giới hạn vào container app).
- Xem LUA-MODULE-PATHS.md cho cơ chế tương thích đường dẫn script cũ.

## 7. Kiểm chứng (đã chạy, Linux)

```
grep -rnE '/var/mobile/Containers|Bundle/Application/[0-9A-F-]{36}|/var/jb|/Applications/' iOS/*.swift   # 0 kết quả
grep -rnE '"/var/|"/Applications|/Containers/' iOS/*.c iOS/*.h | grep -vE 'test|tmp'                      # 0 kết quả
grep -rnE '1ferver|/var/mobile/Media' iOS/*.swift iOS/*.c                                                  # 0 kết quả
```

→ Không hardcode. DEVICE-TEST=0 (chưa cài XtouchPR lên 192.168.5.21; cần macOS/Xcode để build).

## 8. Phân loại chức năng path/runtime (§5 — 6 nhãn)

Nhãn: SOURCE-READY · TEST-PASS (Linux) · ENTITLEMENT-PENDING · SOURCE-INCOMPLETE ·
PLATFORM-UNSUPPORTED · DEVICE-TEST-PENDING. **Không** báo FULL/100% khi chưa có
bằng chứng DEVICE-TEST.

| Hạng mục §4 | Phân loại | Bằng chứng / ghi chú |
|---|---|---|
| Bundle Resources (RO) | SOURCE-READY + DEVICE-TEST-PENDING | project.yml khai đủ (PACKAGE-CONTENT-MANIFEST); đọc trên máy chưa test |
| Documents (RW) | SOURCE-READY, TEST-PASS | `file.*` PASS Linux; `app.data_path` ánh xạ thật cần DEVICE-TEST |
| Scripts | SOURCE-READY, TEST-PASS | tạo/sửa qua Explorer + `file.*`; theo nhu cầu |
| Lua modules | SOURCE-READY, TEST-PASS | preload (apicover cover); nạp .so/.lua đĩa = PLATFORM-UNSUPPORTED (chủ đích) |
| Images | SOURCE-READY, DEVICE-TEST-PENDING | `image.*` thuật toán PASS Linux; `load_file` host Vision/ImageIO cần máy |
| OCR models | PLATFORM (N/A tessdata) | dùng Apple Vision → KHÔNG cần model file; không thiếu tài nguyên |
| Logs | SOURCE-READY, TEST-PASS | ghi `Documents`/Caches; Journal UI |
| Configuration | SOURCE-READY | UserDefaults + Keychain + config file |
| Caches | SOURCE-READY | `Library/Caches` (hệ thống có thể dọn) |
| App Group | ENTITLEMENT-PENDING | cần `group.com.xtouchpr.*` (Widget chia sẻ) — chủ dự án xin |
| Unicode filenames | SOURCE-READY, DEVICE-TEST-PENDING | UTF-8 nguyên trạng; NFC/NFD APFS cần xác nhận máy |
| Tương thích script cũ | SOURCE-INCOMPLETE | thiết kế ánh xạ tiền tố 1ferver→data_path (LUA-MODULE-PATHS §3); chưa code |

## 9. Quyền cần xin Apple (§3 — chủ dự án xử lý)

Phần path/runtime KHÔNG cần entitlement, TRỪ:

| Mục | Loại | Khai ở đâu | Trạng thái |
|---|---|---|---|
| App Group (Widget dùng chung container) | Capability + Entitlement + Provisioning | Apple Developer + Entitlements.plist (chủ dự án) | ENTITLEMENT-PENDING |
| (Tham chiếu) usage-description đã khai Info.plist: Camera, Contacts, PhotoLibrary(+Add), LocalNetwork, ATS, BGTaskScheduler | Info.plist key | project.yml (đã có) | SOURCE-READY |

Danh sách quyền ĐẦY ĐỦ cho toàn bộ chức năng (gồm API private HID/accelerometer/
screen-session = PLATFORM/ENTITLEMENT-PENDING): xem `docs/APPLE-PERMISSION-MATRIX.md`,
`docs/ENTITLEMENT-MATRIX.md`, `docs/APPLE-FINAL-PERMISSION-REQUEST.md`.
**Claude KHÔNG sửa Entitlements.plist** — chủ dự án duyệt/xin Apple.
