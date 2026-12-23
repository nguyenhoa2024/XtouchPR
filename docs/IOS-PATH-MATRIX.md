# IOS-PATH-MATRIX — XtouchPR ↔ iOS sandbox ↔ XXTouch (MKTouch) tham chiếu

> Trạng thái: SOURCE-READY. Thiết bị tham chiếu iPhone 6s (iPhone8,1), iOS 15.8.8
> (build 19H422), arm64, RAM ~2GB, 2 lõi. XtouchPR **chưa cài** trên thiết bị →
> cột "đường dẫn thực tế trên máy" là mô hình SANDBOX iOS chuẩn, chưa DEVICE-TEST.
> Không hardcode UUID container, không đường dẫn Ubuntu. Đường dẫn tuyệt đối duy nhất trong mã
> là thư mục chính của bản gốc `/var/mobile/Media/1ferver` (§2b1). Xác nhận bằng grep (xem §Kiểm chứng).

## 1. Nguồn đường dẫn (không hardcode)

Mọi đường dẫn runtime bắt nguồn từ **host iOS** qua 2 hook công khai, không tiến
trình đặc biệt, không entitlement:

| Lua API | Host key | Ý nghĩa | Ghi? |
|---|---|---|---|
| `app.bundle_path()` | `bundle_path` | `.../XtouchPR.app` (bundle) | CHỈ ĐỌC |
| `app.data_path()` | `data_path` | thư mục chính: `/var/mobile/Media/1ferver` khi ghi được, ngược lại `Documents/` của app (§2b1) | ĐỌC/GHI |

Swift lấy từ `FileManager` chuẩn (`.documentDirectory`, `Bundle.main`) — không
UUID cứng; iOS tự ánh xạ UUID container khi chạy. Nguồn: `iOS/AppInfo.swift`,
`iOS/AppScope.swift`. Trong các bảng dưới, `Documents/…` nghĩa là "trong thư mục chính".

## 2. Bảng đối chiếu thư mục

> Cột "Đường dẫn tham chiếu" lấy từ MKTouch (XXTExplorer.app) kiểm tra ĐỌC-CHỈ trên
> iPhone `192.168.5.21` (1ferver gốc: `bin,bundles,lua,models,snippets,tessdata,web`).
> Cột "Đường dẫn XtouchPR" lấy từ source (grep toàn bộ `FileManager`/`Bundle`/`app.*`).
> Q = quyền (R đọc / W ghi / X thực thi). TT = trạng thái kiểm thử.

### 2a. Thư mục runtime GỐC của MKTouch (`.app/1ferver/`) → XtouchPR

| Tham chiếu (MKTouch) | XtouchPR | Chức năng | Q | TT |
|---|---|---|---|---|
| `.app/1ferver/lua/` (thư viện + script hệ thống) | thư viện qua `package.preload` (built-in trong binary) + `Documents/lua/`, `Documents/lua/scripts/` (người dùng) | nạp module Lua | R (bundle) / RW (Documents) | TEST-PASS (Linux): preload + `.lua` người dùng theo `package.path` (§6) · nạp module `.so` = PLATFORM-UNSUPPORTED |
| `.app/1ferver/bin/` (Lua daemon: `touchelf-httpd`, `open-http-router`, `launch`) | Web Control **native** (`WebControlServer` trong `iOS/WebControl.swift` + `iOS/WebControlPage.swift`) | máy chủ điều khiển | — | SOURCE-READY (thay kiến trúc, không dùng Lua daemon) |
| `.app/1ferver/bundles/` (gói mở rộng động) | KHÔNG nạp bundle động | mở rộng runtime | — | PLATFORM-UNSUPPORTED (sandbox cấm nạp mã ngoài) |
| `.app/1ferver/models/` (ddddocr/paddleocr ONNX) | — (dùng Apple Vision) | OCR | — | N/A — Vision không cần model file |
| `.app/1ferver/snippets/` (đoạn mã mẫu) | `Documents/snippets/*.snippet` (`iOS/SnippetSpec.swift`) — không chép mẫu của bản gốc | đoạn mã + hộp chọn tham số | RW (Documents) | TEST-PASS (`tests/xui`, `tests/xuiapi.c`) |
| `1ferver/uicfg/` (giá trị giao diện) | `Documents/uicfg/<phân vùng>.plist` (`xui.*`, `iOS/XuiModel.swift`); `sys.input_box`/form cũ: `Documents/uicfg/<tên>.json` | cấu hình script | RW (Documents) | TEST-PASS (`tests/xuiapi.c`, `tests/xui`) |
| `1ferver/lua/scripts/<gói>.xpp/` | `Documents/lua/scripts/<gói>.xpp/` (thư mục, hiện như một tệp); `.xpa` = ZIP, dựng ở thư mục tạm cạnh đích rồi đổi tên | gói script | RW (Documents) | TEST-PASS (`tests/xui`, `tests/scriptpackage`) |
| `.app/1ferver/tessdata/` (tesseract) | `XtouchPR.app/tessdata/`; tệp riêng của người dùng ở `1ferver/tessdata/` được ưu tiên | OCR | — | CÓ |
| `.app/1ferver/web/` (codemirror/mui UI) | HTML nhúng trong `WebControlPage`, `WebMatrixDictPage`, `WebCentralPage`, `WebUpgradePage` (+ `WebTheme`) | giao diện web control | R (code) | TEST-PASS trên WebKitGTK (`tests/webpage/webkit.py`); Safari iOS chưa thử |

### 2b. Thư mục sandbox (iOS cấp tự động) + đường dẫn cụ thể trong source

| Tham chiếu (MKTouch, JB) | XtouchPR (iOS non-JB) | Chức năng / nguồn source | Q | TT |
|---|---|---|---|---|
| `/var/containers/Bundle/Application/<UUID>/XXTExplorer.app` | `<Bundle>/XtouchPR.app` = `app.bundle_path()` (`iOS/AppInfo.swift:48`) | tài nguyên RO, `*.lproj` (`JournalExport.swift:10`) | R | SOURCE-READY · DEVICE-TEST-PENDING |
| `/var/mobile/Media/1ferver/` (dữ liệu người dùng) | đúng `/var/mobile/Media/1ferver/` khi ghi được, ngược lại `<Data>/Documents/`; `app.data_path()` = `AppScope.documents` (`iOS/AppScope.swift`) | `file.*`, scripts, images, logs | RW | dẫn đường dẫn cũ: `tests/handbook/origpath.lua` (Linux) · quyền ghi thật: DEVICE-TEST-PENDING (FD-18, FD-19) |
| (TLS máy chủ) | `<thư mục chính>/webcontrol.p12` (`WebTLS.swift:20`) | identity HTTPS Web Control | RW | SOURCE-READY |
| (trạng thái lịch) | `Library/Application Support/Moc/` (`Scheduler.swift:146`, fallback `NSHomeDirectory()/Library/Application Support`) | Scheduler lưu lịch | RW | SOURCE-READY |
| (log crash) | `Library/Caches/fatal.bin` (`CrashMarkers.swift:15`, `O_NOFOLLOW` 0600) | dấu hiệu crash | RW | SOURCE-READY |
| `/tmp` | `tmp/dl-<UUID>` (`FileDownload.swift`); ZIP dựng ở `.zip-<UUID>` cạnh đích rồi đổi tên (`ZipFiles.swift`) | tải về, nén/giải nén | RW | TEST-PASS (`tests/zipfiles`, `tests/filedownload`) |
| (gói cập nhật) | `Documents/updates/` (`iOS/UpdatePackage.swift`) | trang `/upgrade` nhận `.tipa/.ipa/.deb/.xpa`; ứng dụng không tự cài | RW | TEST-PASS (`tests/updatepackage`) |
| `1ferver/log/` | `Documents/log/sys.log` (tối đa 4000 dòng), `error.log` (`iOS/ScriptLog.swift`) | nhật ký script | RW | TEST-PASS (`tests/scriptlog`) |
| (giao diện màu) | `Documents/themes/*.tmTheme` (`iOS/CodeTheme.swift`) | màu của trình soạn | R | TEST-PASS (`tests/codetheme`) |
| (chuyển tệp nhiều máy) | `Documents/caches/cc-<thời điểm>/` (`WebCentralPage.swift`) | tệp chờ gửi của trang `/cc`; trang xoá khi gửi xong | RW | TEST-PASS (WebKitGTK) |
| (cấu hình) | `Library/Preferences` (UserDefaults `@AppStorage`) + Keychain | theme/license/config | RW | SOURCE-READY |
| — | App Group `group.com.xtouchpr.XXTExplorer` container: `UserDefaults(suiteName:)` (widget), `screen-frame.bin` (khung hình từ phần mở rộng ghi màn hình, `Shared/FrameShare.c`) | chia sẻ giữa app và phần mở rộng | RW | ENTITLEMENT-PENDING (chủ dự án xin); `FrameShare` TEST-PASS với hai tiến trình trên Linux |

### 2b1. Thư mục chính: đúng đường dẫn bản gốc

Lúc khởi động, `AppScope.documents` thử tạo `/var/mobile/Media/1ferver` rồi tạo và xoá một tệp thăm dò trong đó. Kết quả quyết định thư mục chính cho cả lần chạy:

| Hệ thống trả lời | Thư mục chính (`app.data_path()`, `XXT_HOME_PATH`) | Script ghi cứng `/var/mobile/Media/1ferver/…` |
|---|---|---|
| Ghi được | `/var/mobile/Media/1ferver` | dùng thẳng, không đổi gì |
| Từ chối, có container | `<Data>/Documents` | engine dẫn về `<Data>/Documents/…` |
| Từ chối, không container | `/var/mobile/Documents/XtouchPR` | engine dẫn về đó |

- **Dẫn đường dẫn** (`Lua/mocpath.h`, `moc_path_map` trong `Lua/lmochook.c`): nhận ba tiền tố `/var/mobile/Media/1ferver`, `/private/var/mobile/Media/1ferver`, `/var/jb/var/mobile/Media/1ferver`, đúng ranh giới
  thư mục (`1ferverX` không khớp). Áp dụng cho `io`, `os`, `dofile`/`loadfile`/`require`, `file.*`, `lfs`, `sys.*`, `plist`, `json`, `zip`, `http.download`, ảnh, âm thanh, `sqlite3`, mô hình CoreML/ONNX. Khi thư mục
  chính đã là đường dẫn gốc thì chỉ dạng `/var/jb/var/…` còn được dẫn. Chỉ có tác dụng trong script; không mở thêm quyền nào.
- **Quyền ghi** ngoài container do chữ ký quyết định. Chủ dự án cho biết đã được Apple cấp; tệp `.mobileprovision` chưa được xem nên ở đây chưa xác nhận được.
- **Ứng dụng Tệp và Finder không hiện thư mục này**: `UIFileSharingEnabled` chỉ mở `Documents` của container. Dùng trình quản lý tệp trong ứng dụng, Web Control hoặc WebDAV.
- **Dùng chung với bản gốc** nếu máy có cài XXTouch: hai ứng dụng thấy và sửa cùng script, cấu hình, nhật ký.
- **Không tự chuyển dữ liệu**: đổi cách ký làm thư mục chính đổi chỗ thì tệp cũ nằm lại chỗ cũ. Gỡ ứng dụng không xoá `/var/mobile/Media/1ferver`.

### 2b2. Khi ký bằng entitlement bỏ container (`no-container`)

`Entitlements.plist` do chủ dự án đang sửa có `com.apple.private.security.no-container`. Khi đó `Documents`, `Library/Caches` và Keychain
không còn riêng cho ứng dụng mà là chỗ dùng chung của hệ thống. `iOS/AppScope.swift` nhận ra trường hợp này (thư mục nhà không có dạng
`…/Containers/Data/Application/<UUID>`) và chuyển mọi dữ liệu vào thư mục con riêng:

| Dữ liệu | Có container | Không container |
|---|---|---|
| Thư mục chính, `app.data_path()`, `webcontrol.p12` (khi không ghi được đường dẫn gốc, §2b1) | `<Data>/Documents/` | `/var/mobile/Documents/XtouchPR/` |
| Caches, dấu hiệu crash, `clear.caches` | `<Data>/Library/Caches/` | `/var/mobile/Library/Caches/XtouchPR/` |
| `clear.keychain` | mục có nhóm truy cập = `application-identifier` đã ký | như bên trái; không đọc được định danh → không xoá mục nào |

Xoá luôn đi từ thư mục nhà xuống bằng `openat(O_NOFOLLOW)`; gặp liên kết ở giữa đường thì từ chối. Test: `tests/appscope`. Chưa thử trên máy thật.

### 2c. Quyền đọc/ghi/thực thi

- **R (đọc)** và **W (ghi)**: iOS cấp **tự động** cho `Documents/`, `Library/`,
  `Library/Caches/`, `tmp/`; **R** cho bundle `.app`. KHÔNG cần entitlement.
- **X (thực thi)**: iOS áp **W^X** — KHÔNG cho thực thi mã máy nạp từ `Documents`
  (không `dlopen` .so). `.lua` là dữ liệu do trình thông dịch đọc nên nạp được
  (§6) — xem LUA-MODULE-PATHS.md. Không đường dẫn runtime
  nào cần quyền đặc biệt; chỉ các API **ngoài sandbox** (Tầng 4, APPLE-PERMISSION-MATRIX)
  mới đụng đường dẫn hệ thống → PLATFORM-UNSUPPORTED.

## 3. Chỉ đọc vs ghi được

- **CHỈ ĐỌC**: toàn bộ trong `app.bundle_path()` (`.app`). iOS ký bundle → ghi là
  lỗi. Ở đây: AppIcon, `*.lproj`, `Assets.car`, `PrivacyInfo.xcprivacy`. (Khác MKTouch:
  KHÔNG đóng gói `models`/`tessdata` — dùng Apple Vision; `web` nhúng trong code Swift;
  thư viện Lua nằm trong binary qua `package.preload`, không phải file rời.)
- **GHI ĐƯỢC**: `Documents/`, `Library/`, `Library/Caches/`, `tmp/`. Dữ liệu
  người dùng + thư mục tự tạo nằm ở đây → **bảo toàn khi cập nhật app** (chỉ `tmp`
  và `Caches` có thể bị hệ thống dọn).

## 4. Cập nhật app không mất dữ liệu

`Documents/` và `Library/` (trừ Caches) được iOS giữ qua các lần cập nhật IPA/TIPA.
Mọi dữ liệu người dùng (scripts, config, logs, lua lib ghi được) nằm trong
`app.data_path()` → an toàn. Tài nguyên RO luôn lấy từ bundle mới → tự cập nhật.
`/var/mobile/Media/1ferver` nằm ngoài container nên không bị đụng tới khi cập nhật hay gỡ ứng dụng.

## 5. Unicode / tên file tiếng Việt, tiếng Trung

Engine dùng POSIX stdio (`fopen`) với chuỗi UTF-8 nguyên trạng; APFS trên iOS
lưu tên file UTF-8 (chuẩn hóa NFC/NFD do hệ thống). Không chuyển mã, không ASCII
hóa → tên Unicode được giữ. (SOURCE-READY; cần DEVICE-TEST để xác nhận NFC/NFD.)

## 6. Mô hình nạp module (require) — bảo mật

`require` tra `package.preload` nội bộ trước, rồi `.lua` văn bản của người dùng theo
`package.path` = `lua/scripts/?.lua; lua/scripts/?/init.lua; lua/?.lua; lua/?/init.lua`
(PRELUDE trong `iOS/AutoBridge.c`); chạy từ gói thì thêm thư mục gói ở đầu. Bytecode và
module C (`.so`) KHÔNG nạp. Hệ quả cho path:
- Module dựng sẵn (`lfs`, `posix.*` các hàm back được) nạp qua preload — không phụ
  thuộc đường dẫn đĩa.
- Script người dùng đọc/ghi file bằng `file.*` theo đường dẫn tuyệt đối; hệ thống quyết định
  chỗ nào được phép. Đường dẫn của bản gốc được dẫn về thư mục chính (§2b1).
- Xem LUA-MODULE-PATHS.md cho cơ chế tương thích đường dẫn script cũ.

## 7. Kiểm chứng (đã chạy, Linux)

```
grep -rnE '/var/mobile/Containers|Bundle/Application/[0-9A-F-]{36}|/var/jb|/Applications/' iOS/*.swift   # 0 kết quả
grep -rnE '"/var/|"/Applications|/Containers/' iOS/*.c iOS/*.h | grep -vE 'test|tmp'                      # 0 kết quả
grep -rnE '/var/mobile/Media' iOS/*.swift iOS/*.c iOS/*.h Lua/*.c Lua/*.h   # chỉ chú thích, AppScope.original, moc_path_map (Lua/lmochook.c), path.remap_legacy (AutoBridge.c)
```

→ Chỉ một thư mục viết cứng, đúng chủ ý. DEVICE-TEST=0 (chưa cài XtouchPR lên 192.168.5.21; cần macOS/Xcode để build).

## 8. Phân loại chức năng path/runtime (§5 — 6 nhãn)

Nhãn: SOURCE-READY · TEST-PASS (Linux) · ENTITLEMENT-PENDING · SOURCE-INCOMPLETE ·
PLATFORM-UNSUPPORTED · DEVICE-TEST-PENDING. **Không** báo FULL/100% khi chưa có
bằng chứng DEVICE-TEST.

| Hạng mục §4 | Phân loại | Bằng chứng / ghi chú |
|---|---|---|
| Bundle Resources (RO) | SOURCE-READY + DEVICE-TEST-PENDING | project.yml khai đủ (PACKAGE-CONTENT-MANIFEST); đọc trên máy chưa test |
| Documents (RW) | SOURCE-READY, TEST-PASS | `file.*` PASS Linux; `app.data_path` ánh xạ thật cần DEVICE-TEST |
| Scripts | SOURCE-READY, TEST-PASS | tạo/sửa qua Explorer + `file.*`; theo nhu cầu |
| Lua modules | SOURCE-READY, TEST-PASS | preload + `.lua` người dùng theo `package.path`; module `.so` = PLATFORM-UNSUPPORTED |
| Images | SOURCE-READY, DEVICE-TEST-PENDING | `image.*` thuật toán PASS Linux; `load_file` host Vision/ImageIO cần máy |
| OCR models | PLATFORM (N/A tessdata) | dùng Apple Vision → KHÔNG cần model file; không thiếu tài nguyên |
| Logs | SOURCE-READY, TEST-PASS | ghi `Documents`/Caches; Journal UI |
| Configuration | SOURCE-READY | UserDefaults + Keychain + config file |
| Caches | SOURCE-READY | `Library/Caches` (hệ thống có thể dọn) |
| App Group | ENTITLEMENT-PENDING | cần `group.com.xtouchpr.XXTExplorer` (widget + ghi toàn màn hình qua ReplayKit) — chủ dự án xin |
| Liên kết tượng trưng trong thư mục chính | TEST-PASS, DEVICE-TEST-PENDING | tạo/chuyển/chép/xoá chính liên kết; chỉ mở khi đích nằm trong thư mục chính (`iOS/FileOps.swift`, `tests/fileops`) |
| XPP / XUI / snippet / updates | TEST-PASS, DEVICE-TEST-PENDING | bảng 2a, 2b |
| Unicode filenames | SOURCE-READY, DEVICE-TEST-PENDING | UTF-8 nguyên trạng; NFC/NFD APFS cần xác nhận máy |
| Tương thích script cũ | SOURCE-READY, DEVICE-TEST-PENDING | 19/20 biến `XXT_*_PATH` + `path.*`; đường dẫn `/var/mobile/Media/1ferver/…` viết cứng dùng được ngay (§2b1, `tests/handbook/origpath.lua`), không cần `path.remap_legacy(p)` |

## 9. Quyền cần xin Apple (§3 — chủ dự án xử lý)

Phần path/runtime KHÔNG cần entitlement, TRỪ:

| Mục | Loại | Khai ở đâu | Trạng thái |
|---|---|---|---|
| Ghi vào `/var/mobile/Media/1ferver` (ngoài container) | Entitlement + Provisioning | Entitlements.plist (chủ dự án) | chủ dự án cho biết đã được cấp; chưa xem profile, chưa thử trên máy. Không có quyền thì tự dùng Documents |
| App Group (Widget dùng chung container) | Capability + Entitlement + Provisioning | Apple Developer + Entitlements.plist (chủ dự án) | ENTITLEMENT-PENDING |
| (Tham chiếu) usage-description đã khai Info.plist: Camera, Contacts, PhotoLibrary(+Add), LocalNetwork, ATS, BGTaskScheduler | Info.plist key | project.yml (đã có) | SOURCE-READY |

Danh sách quyền ĐẦY ĐỦ cho toàn bộ chức năng (gồm API private HID/accelerometer/
screen-session = PLATFORM/ENTITLEMENT-PENDING): xem `docs/APPLE-PERMISSION-MATRIX.md`,
`docs/ENTITLEMENT-MATRIX.md`, `docs/APPLE-FINAL-PERMISSION-REQUEST.md`.
**Claude KHÔNG sửa Entitlements.plist** — chủ dự án duyệt/xin Apple.
