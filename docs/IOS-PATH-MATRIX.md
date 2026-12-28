# Đường dẫn của XtouchPR trên iOS

Đối chiếu với mã ngày 2026-12-28 (sau bản 0.49). "Máy" trong bảng là máy thử không jailbreak, iOS 15.8.8, bản 0.49, hỏi bằng script chỉ đọc cùng ngày. "PC" là bài kiểm trên Linux. Ô không ghi gì về máy là chưa hỏi riêng trên máy.

Quy tắc chung: không có UUID container, không có đường dẫn Ubuntu, không mặc định vào thư mục jailbreak. Đường dẫn tuyệt đối duy nhất dùng làm mặc định là thư mục chính của bản gốc `/var/mobile/Media/1ferver` (quyết định của chủ dự án), khi hệ thống cho ghi.

## 1. Hai gốc

| Hỏi bằng | Trả về | Ghi được | Trên máy |
|---|---|---|---|
| `app.bundle_path()` | `Bundle.main.bundlePath`, thư mục `XtouchPR.app` | không | `/private/var/containers/Bundle/Application/<UUID>/XtouchPR.app` |
| `app.data_path()`, `XXT_HOME_PATH` | thư mục chính, `AppScope.documents` | có | `/var/mobile/Media/1ferver` |

Nguồn: `iOS/AppInfo.swift` (`appInfoString`), `iOS/AppScope.swift`.

### Thư mục chính được chọn thế nào

Lúc khởi động `AppScope` tạo `/var/mobile/Media/1ferver` rồi tạo và xoá một tệp thăm dò trong đó.

| Hệ thống trả lời | Thư mục chính |
|---|---|
| ghi được | `/var/mobile/Media/1ferver` |
| từ chối, ứng dụng có container | `<container>/Documents` |
| từ chối, ứng dụng ký không container | `/var/mobile/Documents/XtouchPR` |

Chỉ lỗi về quyền mới đổi chỗ. Đĩa đầy hay hết bộ mô tả tệp thì giữ nguyên, để script không "biến mất". Khi thư mục chính là đường dẫn gốc mà container cũ còn tệp của người dùng, ứng dụng báo một lần nơi còn tệp cũ và cách đưa sang, không tự chuyển. Bài kiểm: `tests/appscope`.

### Đường dẫn viết cứng trong script cũ

`Lua/mocpath.h` và `moc_path_map` (`Lua/lmochook.c`) đổi `/var/mobile/Media/1ferver`, `/private/var/mobile/Media/1ferver` và `/var/jb/var/mobile/Media/1ferver` về thư mục chính, đúng ranh giới thư mục (`1ferverX` không khớp). Áp dụng cho `io`, `os`, `dofile`, `loadfile`, `require`, `file`, `lfs`, `sys`, `plist`, `json`, `zip`, `http.download`, ảnh, âm thanh, `sqlite3`, mô hình CoreML và ONNX.

Sửa sau 0.49 (trước đó các lệnh này mở thẳng đường dẫn gốc nên báo lỗi khi thư mục chính ở chỗ khác): `fs` và `dofile` của `jscore`, `ncnn`, mô hình Paddle, bộ ghi H.264. Bài kiểm: `tests/handbook/origpath.lua`, `tests/compat/js_origpath.lua`, `tests/compat/observed_cv_h264.lua`, `tests/ncnn/net.lua`.

Tệp chỉ root mới mở được thì các lệnh trên hỏi tiến trình root của ứng dụng (`Lua/mocroot.c`).

## 2. Thư mục trong thư mục chính

`AppScope.layout` và phần mở đầu của engine tạo sẵn: `lua/scripts`, `res`, `log`, `lib`, `models`, `tessdata`, `caches`. Các thư mục khác có khi dùng tới.

| Thư mục | Biến | Dùng cho | Máy |
|---|---|---|---|
| `lua/scripts` | `XXT_SCRIPTS_PATH` | script, gói `.xpp` | có |
| `lua` | `XXT_LUA_PATH` | thư viện Lua của người dùng | có |
| `res` | `XXT_RES_PATH` | ảnh và tài nguyên của script | có |
| `log` | `XXT_LOG_PATH` | `sys.log` (tối đa 4000 dòng), `error.log`; đầu ra của script nền | có |
| `lib` | `XXT_LIB_PATH` | tên có như bản gốc; XtouchPR không nạp `.so` | có |
| `models` | `XXT_MODELS_PATH` | mô hình của người dùng, tìm trước mô hình trong gói | có |
| `tessdata` | `XXT_TESSDATA_PATH` | `<ngôn ngữ>.traineddata` của người dùng, tìm trước tệp trong gói | có |
| `caches` | `XXT_CACHES_PATH` | tệp tạm của script và trang `/cc` | có |
| `snippets` | `XXT_SNIPPETS_PATH` | đoạn mã mẫu | có |
| `uicfg` | | giá trị đã lưu của giao diện `xui` | có |
| `daemons` | `XXT_DAEMONS_PATH` | script chạy nền | có |
| `themes` | | màu của trình soạn (`.tmTheme`) | chưa có, tạo khi dùng |
| `updates` | | gói nhận qua trang `/upgrade` | |
| `webcontrol.p12` | | chứng chỉ HTTPS của trang điều khiển | |

`XXT_BIN_PATH`, `XXT_WEB_PATH`, `XXT_UISERVICES_PATH`, `XXT_CERT_PATH` và `XXT_CONF_FILE_NAME` chỉ có tên để script cũ không lỗi. `XXT_EXE_PATH`, `XXT_SYSTEM_PATH`, `XXT_EXPLORER_APP_PATH` là thư mục ứng dụng. `XXT_ADD1S_PATH` và `XXT_IPA_INSTALLER_PATH` chỉ tới chương trình của bản gốc mà XtouchPR không kèm.

## 3. Tài nguyên trong ứng dụng (chỉ đọc)

Danh sách đầy đủ do máy đọc từ gói: `docs/PACKAGE-CONTENT-MANIFEST.md`.

| Tài nguyên | Ở đâu | Máy |
|---|---|---|
| mô hình PaddleOCR | `XtouchPR.app/models/ppocr_ch/` | có, đúng dung lượng |
| dữ liệu Tesseract tiếng Anh | `XtouchPR.app/tessdata/eng.traineddata` | có, đúng dung lượng |
| giấy phép ONNX Runtime | `XtouchPR.app/onnxruntime-notices.txt` | có, đúng dung lượng |
| 11 ngôn ngữ, biểu tượng, màn hình khởi động | `*.lproj`, `Assets.car` | có |
| thư viện Lua, trang web, giấy phép thư viện | trong tệp chạy, không phải tệp rời | |

## 4. Dữ liệu ngoài thư mục chính

| Dữ liệu | Có container | Không container (cách ký hiện nay) |
|---|---|---|
| cài đặt (`UserDefaults`), `XXT_PREFERENCES_PATH` | `<container>/Library/Preferences/` | `/var/mobile/Library/Preferences/com.xtouchpr.XXTExplorer.plist` (đúng như trên máy) |
| bộ nhớ đệm, dấu hiệu lỗi `fatal.bin` | `<container>/Library/Caches/` | `/var/mobile/Library/Caches/XtouchPR/` |
| bản nháp của trình soạn | `Library/Application Support/Drafts/` | `/var/mobile/Library/Application Support/XtouchPR/Drafts/` |
| tệp của tiến trình nền, khoá "về Home sau respring", dấu bật trợ năng | `Library/Application Support/com.xtouchpr.XXTExplorer/` | `/var/mobile/Library/Application Support/com.xtouchpr.XXTExplorer/` |
| lịch chạy | `Library/Application Support/Moc/` | `/var/mobile/Library/Application Support/Moc/` |
| mật khẩu trang điều khiển, giấy phép | Keychain | Keychain; `clear.keychain` không đụng mục của XtouchPR |
| tệp tạm | `tmp/` của container | thư mục tạm của hệ thống, trên máy `/var/tmp` |
| tệp mở từ ứng dụng khác | `Documents/Inbox/` | `/var/mobile/Documents/Inbox/` |

Khi không có container, các thư mục này dùng chung với ứng dụng khác nên XtouchPR chỉ đọc và xoá trong thư mục con của mình. Lệnh xoá bộ nhớ đệm của chính ứng dụng đi từ thư mục nhà xuống, không đi qua liên kết (`AppScope.empty`, `tests/appscope`).

### App Group

`group.com.xtouchpr.XXTExplorer`, có trong `Entitlements.plist` và `MocWidget.entitlements`. Dùng cho trạng thái mà widget hiển thị và khung hình của phần mở rộng ghi màn hình (phần mở rộng này không nằm trong gói hiện nay). Trên máy: `permission.status("app_group")` trả `granted`. Không có quyền thì widget ghi "Chưa cấu hình App Group".

## 5. Tên tệp có dấu và chữ khác

Engine đưa nguyên chuỗi UTF-8 cho hệ thống, phần Swift so đường dẫn theo byte (`iOS/PathBytes.swift`). Trên máy: tạo, liệt kê, đọc lại và xoá tệp có tên tiếng Việt dựng sẵn, tiếng Việt tổ hợp, chữ Hán và biểu tượng cảm xúc đều đúng, tên khi liệt kê giữ nguyên như lúc tạo. Hệ tệp của iOS coi hai cách viết của cùng một chữ có dấu là một tệp; Linux thì không.

Sửa sau 0.49: khi đổi tên script trong trình duyệt tệp root, phần giữ script đang chọn cắt tên theo ký tự thay vì theo byte; nay dùng `PathBytes`.

## 6. Cập nhật, gỡ, sao lưu

- Cập nhật ứng dụng chỉ thay thư mục `XtouchPR.app`. Thư mục chính và các chỗ ở mục 4 nằm ngoài đó nên còn nguyên.
- Gỡ ứng dụng không xoá `/var/mobile/Media/1ferver`, và khi ký không container cũng không xoá các chỗ ở mục 4.
- Đổi cách ký làm thư mục chính đổi chỗ thì tệp cũ nằm lại chỗ cũ. Ứng dụng báo khi container cũ còn tệp; chiều ngược lại thì không báo, vì khi đó nó không đọc được chỗ cũ.
- Ứng dụng không có nút sao lưu toàn bộ. Sao lưu bằng cách nén thư mục chính (trình quản lý tệp, trang điều khiển hoặc WebDAV) và giải nén lại. Cài đặt, lịch và giấy phép không nằm trong thư mục chính nên không theo bản nén.
- `docs/BACKUP-RESTORE.md` nói về máy chủ giấy phép, không phải về ứng dụng.
- Tệp ghi dở vì tiến trình bị tắt giữa chừng được dọn ở lần mở sau (`iOS/TempSweep.swift`).
- Ứng dụng Tệp và Finder chỉ thấy `Documents` của container, không thấy `/var/mobile/Media/1ferver`.

## 7. Đường dẫn hệ thống khác trong mã

Chúng thuộc về chức năng làm việc với chính chỗ đó, không phải chỗ mặc định để lưu dữ liệu:

| Tệp | Đường dẫn | Vì sao |
|---|---|---|
| `iOS/RootBrowser.swift` | `/`, `/var/mobile`, `/Applications`, `/Library`… | lối tắt của trình duyệt tệp root |
| `iOS/RootSystem.c` | bộ nhớ đệm, cookie, dữ liệu ứng dụng | các lệnh `clear.*` |
| `iOS/RootJobs.c` | `/private/var/root/Library/XtouchPR/jobs` | danh sách việc chạy bằng root |
| `iOS/NetConfig.c`, `SystemControl.c`, `CompatSystem.c`, `HID.c`… | framework của iOS | nạp hàm hệ thống |
| `Lua/compat/std_proc.c` | `/var/jb/bin/sh`, `/bin/sh` | tìm `sh` nếu máy có; không có thì dùng shell viết sẵn trong engine |

Kiểm lại:

```
grep -rnE '/home/|Bundle/Application/[0-9A-F-]{36}|Data/Application/[0-9A-F-]{36}' iOS Shared MocWidget MocBroadcast Lua --include=*.swift --include=*.c --include=*.h --include=*.lua
```

## 8. Còn phải thử trên máy

- Thư mục chính không phải đường dẫn gốc (bản ký có sandbox): mới có bài kiểm trên PC.
- Các lệnh sửa sau 0.49 nêu ở mục 1 và mục 5.
