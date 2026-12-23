# DEVICE-TEST-MATRIX — trạng thái kiểm thử iPhone thật

## Thiết bị tham chiếu (SSH read-only, chủ dự án cấp quyền)
- Host: `192.168.5.21` (root key-auth OK; `mobile` bị từ chối).
- Máy: **iPhone 6s (iPhone8,1)**, Apple A9, **2 lõi**, **RAM ~2GB** (2107621376 B).
- iOS: **15.8.8** build **19H422**, Darwin 21.6.0, arm64. Lưu trữ 60Gi (~49Gi trống).
- JB: rootless Dopamine (`/var/jb`), có TrollStore.app. **XtouchPR CHƯA cài.**
- MKTouch tham chiếu: `XXTExplorer.app` tại `/var/containers/Bundle/Application/5AC33359-7E84-4589-8146-B3A42F327715/`.
- Ràng buộc: KHÔNG sửa MKTouch, KHÔNG đổi/xóa dữ liệu máy, KHÔNG truy cập dữ liệu app khác, KHÔNG vượt sandbox.
- → Thiết bị để **đối chiếu** (UI/path/lib). Chạy XtouchPR cần build TIPA (macOS/Xcode + "DUYỆT BUILD TIPA").

> Workflow `build-tipa.yml` ĐÃ có bước `ldid -S`/`ldid -e` + kiểm khớp entitlements (nhúng đúng khi build).
> Tập entitlements và việc xin Apple **do chủ dự án quản lý** (Claude không sửa `Entitlements.plist`).
> Chưa có bản `.tipa` nào được CÀI + TEST trên iPhone thật ⇒ **mọi dòng vẫn = CHƯA TEST THIẾT BỊ (0)**.
> Chỉ đóng gói `XtouchPR.tipa` khi chủ dự án xác nhận "DUYỆT BUILD TIPA".
> Script tự kiểm: `tests/device/selftest.lua`; ổn định: `tests/device/stability.lua`.

| Chức năng | Logic (Ubuntu) | Cần quyền | Test iPhone | Cách xác minh trên máy |
|---|---|---|---|---|
| touch.tap/swipe/drag/down/move/up | ✅ | HID (private) | ❌ | chạy, quay màn hình xác nhận có chạm |
| key.press/down/up | ✅ | HID (private) | ❌ | key.press('VOLUME_DOWN') → xem âm lượng đổi |
| screen.size/snapshot | ✅ plumbing | không(window)/framebuffer(toàn) | ❌ | so kích thước; chụp app khác cần quyền |
| screen.color/find_color/is_colors/find_image | ✅ (thuật toán) | nguồn ảnh | ❌ | so với ảnh chụp tay |
| screen.ocr | ✅ plumbing | không (Vision) | ❌ | OCR ảnh có chữ, so kết quả |
| screen.wait_color/tap_color | ✅ | nguồn ảnh+HID | ❌ | chờ+chạm theo màu |
| sys.msleep/log/toast/tick/time/clock/rnd | ✅ | không | ❌ | selftest kiểm tick/msleep/rnd biên |
| json.encode/decode | ✅ (PASS Ubuntu) | không | ❌ | roundtrip trong selftest |
| utils.base64/hex/url/md5/sha1/sha256/crc32 | ✅ (PASS Ubuntu, vector chuẩn) | không | ❌ | roundtrip + vector trong selftest |
| file.read/write/append/exists/size/remove/mkdir/list/copy/move/read_lines | ✅ (PASS Ubuntu) | không (sandbox container) | ❌ | thao tác tệp trong container app |
| string.trim/split/replace/pad_left/pad_right/lines | ✅ (PASS Ubuntu, UTF-8) | không | ❌ | selftest |
| clipboard.get/set/has_text/clear | ✅ marshaling (PASS Ubuntu stub) | không (UIPasteboard công khai) | ❌ | set→get round-trip thật; iOS 14+ đọc có thể hiện thông báo |
| device.name/model/system_version/battery_*/idiom/screen_* | ✅ marshaling (PASS Ubuntu stub) | không (UIDevice/UIScreen công khai) | ❌ | đọc info thật trên máy; so model/version/battery |
| http.get/post/request | ✅ marshaling (PASS Ubuntu stub echo) | không (URLSession; ATS) | ❌ | GET/POST tới server thật; headers/status/body; timeout |
| dialog.alert/input/confirm | ✅ marshaling (PASS Ubuntu stub) | không (UIAlertController) | ❌ | hiện hộp thoại thật; chọn nút/nhập; huỷ; dừng script giữa chừng |
| app.open_url/can_open/bundle_id/version/build/name | ✅ marshaling (PASS Ubuntu stub) | không (Bundle/UIApplication) | ❌ | mở URL thật (Safari/scheme); đọc info bundle |
| image.new/pixel/crop/compare | ✅ **logic đầy đủ (PASS Ubuntu: overflow/ngân sách/GC)** | không | ❌ | (đã test thuật toán) — chỉ cần xác nhận trên ảnh thật |
| image.load_file | ✅ marshaling (PASS Ubuntu stub) | không (Vision/ImageIO) | ❌ | load PNG/JPG thật rồi pixel/crop/compare |
| Điều khiển XXTouch (LAN) | ✅ normalize | local network (công khai) | ❌ | kết nối máy chạy XXTouch thật |
| Quản lý file / Script / UI / License | — | không/ sandbox | ❌ | thao tác tay trong app |
| Ổn định 1h/6h/24h | — | — | ❌ | stability.lua (DURATION_MIN=60/360/1440), theo dõi RAM/heartbeat |
| key.send_text (IME/HID) | ✅ binding (weak→lỗi rõ) | HID/IME (private) | ❌ | READY-PENDING-PERMISSION; gửi text → xem ô nhập |
| touch.show_pose | ✅ binding | overlay (private) | ❌ | READY-PENDING-PERMISSION |
| accelerometer.simulate/shake/rotate_home_on_* | ✅ binding (ns mới) | mô phỏng cảm biến (private) | ❌ | READY-PENDING-PERMISSION |
| screen.init/keep/unkeep/is_keeped/rotate_xy/init_home_on_* | ✅ binding | phiên chụp (private) | ❌ | READY-PENDING-PERMISSION |

## Quy trình khi có .tipa ĐỦ entitlements
1. (Tiền đề) Cập nhật workflow thêm bước `ldid -SEntitlements.plist` → build lại → tải artifact `Moc-tipa`.
2. Cài qua TrollStore **thủ công** (không dùng TrollStoreHelper/tự động).
3. Mở tab "Tự động hóa" → dán `selftest.lua` → Chạy → đọc PASS/FAIL trong log.
4. Chạy `stability.lua` với DURATION_MIN tăng dần; kiểm không treo/không rò rỉ RAM/không crash.
5. Ghi kết quả thật (chạy được / lỗi source / iOS từ chối quyền) vào bảng này + `FEATURE-PARITY-AUDIT.md`. Không báo PASS khi chưa chạy.

## Quy trình cho đợt FB (2026-12-22) — chuẩn bị sẵn, CHƯA chạy trên máy nào

Mỗi dòng ghi rõ phần nào đã chứng minh được trên Linux và vì sao phần còn lại cần Xcode hoặc iPhone/iPad.

### Bước 0 — build bằng Xcode (cần macOS)
1. `xcodegen` rồi mở scheme `Moc`, chọn máy thật hoặc Simulator, Build. Linux chỉ kiểm kiểu với SDK giả (`tests/typecheck/run.sh`): bắt được sai kiểu, sai cô lập actor và
   API không có ở iOS 15 mà SDK giả khai báo; KHÔNG bắt được chữ ký UIKit/SwiftUI khai sai trong SDK giả, lỗi liên kết, lỗi biên dịch Objective-C++ hay tài nguyên.
2. Chạy scheme `NativeTests`. Ghi số lỗi/cảnh báo thật vào bảng.
3. `plutil -lint Entitlements.plist` phải đạt trước khi ký.

### Bước 1 — trên máy
| Mã | Chức năng | Đã chứng minh trên Linux | Vì sao cần máy | Các bước | Kết quả phải thấy |
|---|---|---|---|---|---|
| FB-01 | iPad hai cột | tính bề rộng cột, giữ bản nháp, hỏi khi còn thay đổi (`tests/splitlayout`) | SwiftUI/UIKit không chạy trên Linux | iPad ngang: mở `.lua`, sửa, chạm tệp khác; xoay dọc; Split View ½ và ⅓; kéo cửa sổ Stage Manager | danh sách bên trái, tệp bên phải; được hỏi trước khi bỏ thay đổi; khi về một cột vẫn đúng tệp và nội dung đang sửa |
| FB-02 | Liên kết tượng trưng | tạo/chuyển/chép/xoá thật trên đĩa, không ra ngoài gốc (`tests/fileops`) | APFS và giao diện | Tệp → giữ vào mục → Tạo liên kết; mở liên kết; chuyển thư mục đích; xoá liên kết | mở đúng đích; sau khi chuyển vẫn đúng; xoá liên kết không xoá đích |
| FB-03 | Kéo thả | gói dữ liệu kéo, chuyển/chép không ghi đè (`tests/fileops`) | `UIDragInteraction` | iPad: kéo tệp vào thư mục, vào thanh đường dẫn; kéo từ ứng dụng Tệp vào XtouchPR và ngược lại; iPhone: giữ rồi kéo trong danh sách | tệp nằm đúng chỗ; trùng tên thì hỏi; không mất tệp nguồn |
| FB-04 | Trình soạn mã | quy tắc thụt lề, ngoặc, chú thích, tô màu theo UTF-16 (`tests/editorcore`) | TextKit, bàn phím, IME | gõ tiếng Việt Telex và tiếng Trung Pinyin giữa dòng mã; Enter sau `then`; gõ `(` `"`; Hoàn tác nhiều lần; tệp 5 000 dòng; bàn phím rời: Tab, ⌘S, ⌘/ ; toàn màn hình | không nhân đôi hay mất ký tự khi đang ghép chữ; hoàn tác về đúng từng bước; cuộn và gõ không giật |
| FB-05 | Một dòng rất dài | phần tính của ứng dụng ≈ 1,1 ms mỗi phím với dòng 256 KiB (Linux) | chi phí dàn chữ của TextKit | mở tệp có một dòng 256 KiB, gõ ở giữa dòng | gõ được; ghi độ trễ đo bằng Instruments |
| FB-06 | Giao diện XUI | mô hình 22 loại ô, quy tắc giá trị khớp `xui.setup` trên 2 400 ô ngẫu nhiên (`tests/xui`) | SwiftUI Form | tạo gói `.xpp` có `.xui` mẫu trong `docs/XPP-XUI-SPEC.md`; mở; đổi từng ô; khởi động lại ứng dụng; chạy script đọc `xui.get` | giá trị giữ nguyên, script đọc đúng; ô sai quy tắc báo lỗi, không lưu |
| FB-07 | Cài và chạy gói | cài `.xpa` tất cả hoặc không gì, chạy gói với engine thật | trình mở tệp của iOS | gửi `.xpa` qua AirDrop → Mở bằng XtouchPR; chạy; chạy script gọi `os.restart(xpp.bundle_path())` | cài đúng một gói, chạy đúng `Executable`; cài lại thay bản cũ |
| FB-08 | Snippet có bộ chọn | định dạng và mã sinh ra (`tests/xui`) | Công cụ ảnh chế độ chọn | đặt `.snippet` vào `snippets/`; trong trình soạn bấm nút chèn; chọn điểm/màu/vùng trên ảnh | mã chèn đúng vị trí con trỏ, đúng toạ độ đã chọn |
| FB-09 | WebDAV | RFC 4918 lớp 1+2 với `http.client` và `curl` (`tests/webdav`) | `NWListener`, quyền Mạng cục bộ | bật trong Cài đặt → Dịch vụ mạng; nối từ Finder, Windows Explorer; chép tệp 200 MB; đổi tên; xoá | thao tác đúng; tắt dịch vụ thì ngắt; ứng dụng vào nền thì báo rõ |
| FB-10 | Tìm thiết bị UDP | trả lời đúng gói tin, đúng nơi (`tests/lansocket`, socket thật) | nghe broadcast cần entitlement multicast | hai máy cùng Wi-Fi: trang `/cc` → Quét | thiếu quyền: màn hình Quyền ghi rõ "Multicast"; thêm bằng IP vẫn dùng được |
| FB-11 | Trang cc / update / upgrade / matrix_dict | WebKitGTK 5 cỡ màn hình, kéo thả, menu, phản hồi lỗi (`tests/webpage/webkit.py`) | Safari khác WebKitGTK ở chạm giữ, bàn phím, tệp | Safari trên iPhone và iPad, Chrome trên PC: chạm giữ mở menu, kéo tay nắm sắp xếp, gửi gói 100 MB, huỷ giữa chừng | không chọn nhầm chữ khi giữ; menu không bị che; danh sách đúng sau khi huỷ |
| FB-12 | `/api/proc-*` | thao tác, byte bất kỳ, đồng thời với script (`tests/procapi.c`, TSan) | máy chủ iOS | chạy script vòng lặp `proc_get`; từ PC gọi `curl` đặt giá trị | script nhận đúng giá trị |
| FB-13 | Ghi toàn màn hình | khung hình qua hai tiến trình, đổi màu (`tests/frameshare.c`) | ReplayKit, App Group, provisioning | build `project.broadcast.yml` sau khi có App Group; bấm ghi; sang ứng dụng khác; chạy script `screen.get_color` ở cả hai hướng màn hình; dừng ghi | màu đúng với ảnh chụp tay; sau khi dừng thì script nhận lỗi rõ ràng, không nhận khung cũ |
| FB-14 | Màn hình Quyền | đọc entitlement đã ký (`tests/entreader.c`) | chữ ký thật | mở màn hình Quyền trên bản ký thường và bản TrollStore | mỗi quyền hiện đúng "có trong chữ ký" / "không có", lần gọi thiếu quyền báo lỗi, không treo |
| FB-15 | Phạm vi dữ liệu khi bỏ container (thư mục chính: FD-18) | `tests/appscope` | bản ký có `no-container` | chỉ trên máy thử nghiệm: tạo dữ liệu ở ứng dụng khác, chạy `clear.caches`, `clear.keychain` | dữ liệu ứng dụng khác còn nguyên. KHÔNG thử trên máy có dữ liệu thật |
| FC-01 | ZIP | mọi loại tệp, AES-256, ZIP hỏng/độc, huỷ (`tests/zipfiles`, minizip-ng với OpenSSL) | iOS dùng CommonCrypto (`mz_crypt_apple.c`) | nén thư mục có ảnh và phim kèm mật khẩu; mở bằng 7-Zip trên PC; giải nén một mục; ZIP tên tiếng Trung tạo trên Windows; ZIP 1 GB rồi bấm Hủy | mở được ở cả hai phía; sai mật khẩu báo rõ; huỷ không để lại gì |
| FC-02 | Trình xem | cây plist/JSON, nhật ký, giao diện màu (`tests/objecttree`, `scriptlog`, `codetheme`) | SwiftUI, WebKit | mở `.plist` nhị phân, JSON 20 MB, `.log` 5 MB, trang `.html` có JavaScript và ảnh cùng thư mục; liên kết http | không treo; tìm được; liên kết mở bằng Safari |
| FC-03 | Trình soạn: giao diện màu, chạy bằng engine | độ tương phản, đọc `.tmTheme` | UIKit | đổi 9 bộ màu ở chế độ sáng và tối; chép một `.tmTheme` vào `themes/`; bấm Chạy bằng engine với script lỗi | màu đổi ngay; con trỏ và vùng chọn nhìn rõ; lỗi hiện dưới trình soạn |
| FC-04 | Chuyển/chép/nén nhiều mục, trình mở mặc định | `tests/fileops`, `tests/openwith` | SwiftUI | chọn 10 mục, sao chép sang thư mục khác, nén; đặt "Luôn mở .json bằng…" rồi mở lại ứng dụng | đủ 10 mục, không ghi đè; trình đã nhớ |
| FC-05 | Quét QR, gợi ý liên kết, ngôn ngữ | ghi khoá cài đặt (`tests/openwith`) | camera, bộ nhớ tạm, khởi động lại ứng dụng | quét QR chứa địa chỉ tệp; chép liên kết trong Safari rồi quay lại; đổi sang English và mở lại | hỏi tải tệp; từ chối quyền camera, bấm Hủy, xoay máy, khoá máy lúc đang quét đều quay lại được và quét lại được; iOS chỉ hỏi quyền dán khi bấm nút; giao diện tiếng Anh, cả hộp thoại quyền |
| FD-01 | Màn khởi động, xoay | tệp ảnh, khoá Info.plist (`release-validate.sh`) | iOS vẽ màn khởi động | mở lạnh ở chế độ sáng và tối, iPhone SE và iPad; xoay | không chớp trắng/đen, logo ở giữa; iPhone 3 hướng, iPad 4 hướng |
| FD-02 | Bản nháp | `tests/drafts` | iOS tắt ứng dụng ở nền | sửa tệp, không lưu, vuốt tắt ứng dụng, mở lại tệp | hiện “Đã khôi phục thay đổi chưa lưu”, nội dung đủ |
| FD-03 | Nhận tệp | `tests/incoming` | AirDrop, iCloud | gửi tệp 500 MB qua AirDrop, mở tệp iCloud chưa tải | có tiến độ, giao diện không khựng, danh sách tự làm mới |
| FD-04 | Thư mục 10 000 mục | đọc ≈ 50 ms, sắp ≈ 380 ms ngoài luồng chính (Linux) | SwiftUI so danh sách trên luồng chính | mở, cuộn, lọc trên iPhone 6s hoặc máy 2 GB | cuộn không giật; ghi số khung hình bằng Instruments |
| FD-05 | Hộp thoại script | `tests/dialogform.c`, `tests/handbook` | UIKit | `sys.alert`, `sys.input_box`, `dialog():show()`, `dialog.engine = "webview"`; bấm Dừng khi đang hiện | trả đúng lựa chọn; Dừng thì hộp đóng ngay |
| FD-06 | Webview của script | kiểm kiểu | WKWebView | webview phủ kín màn hình; trang chạy vòng lặp JavaScript vô hạn; `webview.eval` | nút Dừng nổi luôn bấm được; `eval` quá hạn trả lỗi |
| FD-06b | Cửa sổ của script trên ứng dụng khác | `tests/scriptui.c`, `tests/scriptui`, `tests/uitouch.c`, kiểm kiểu | tiến trình `--script-ui` | `tests/device/input_check.lua` (chạy hai lần) khi Cài đặt ở trước; sau đó đóng XtouchPR từ màn hình đa nhiệm | trang, biểu mẫu, hộp thông báo hiện và bấm được trên Cài đặt; hết script không còn gì; đóng ứng dụng thì tiến trình phụ mất |
| FD-07 | Wi-Fi | host giả (`tests/handbook/device.lua`) | NetworkExtension cần capability | `device.join_wifi`, `wifi_info`, `forget_wifi` — có và không có capability | có quyền: đúng; thiếu quyền: `nil` + lỗi của iOS, không treo |
| FD-07b | VPN | `tests/compat/vpn.lua` chạy `iOS/VpnControl.c` thật với hệ thống giả | NetworkExtension, phiên VPN | `tests/device/vpn_check.lua` (chỉ đọc), rồi `tests/device/vpn_switch_check.lua` (nối và ngắt VPN đang chọn, cần chủ máy đồng ý; `CREATE = true` thử cả tạo, chọn, xoá) | mọi dòng PASS, VPN trở lại như trước |
| FD-08 | Âm lượng, sự kiện cuộc gọi | kiểm kiểu | MPVolumeView, CallKit | `device.set_volume(30)`; đăng ký `xxtouch.call_callback` rồi gọi tới máy | âm lượng đổi; script nhận sự kiện |
| FD-09 | CoreML | hợp đồng với host giả, tensor và hậu xử lý thật | CoreML, Neural Engine | `coreml.compile_model` một `.mlpackage` YOLO11; `new_vision_request`, `new_model_request`; `compute_units` từng giá trị; `image_crop_and_scale_option` 0, 1, 2 | khung đúng chỗ ở cả ba kiểu (kiểu 0 và 1 đang UNVERIFIED); Dừng được khi đang chạy |
| FD-10 | ONNX Runtime | suy luận thật trên Linux | thư viện iOS | dựng `project.onnx.yml`; chạy một mô hình với `{"coreml","cpu"}` | kết quả khớp bản Linux; ghi dung lượng ứng dụng tăng |
| FD-11 | Thư viện đi kèm | `tests/extlibs.c` | CommonCrypto, URLSession, iconv của iOS | chạy `tests/extlibs/*.lua` (đổi địa chỉ), bật/tắt công tắc LuaSocket; `iconv.new("utf-8","gbk")` | kết quả như trên Linux; tắt công tắc thì báo tên mục cài đặt |
| FD-12 | `cv.*` không OpenCV | so với OpenCV thật từng byte | tốc độ CPU của máy | `cv.match_template` mẫu 100×100 trên khung toàn màn hình; `image:cv_detect_templates` | đúng vị trí; ghi thời gian (máy bàn: 0,3 s và 0,2 s) |
| FD-13 | Widget | `tests/widget` | WidgetKit | thêm ba cỡ widget khi chưa có App Group, khi script đang chạy, khi ngôn ngữ là zh-Hans | đúng trạng thái, đúng ngôn ngữ của iOS |
| FD-14 | Giấy phép | `tests/licensepolicy` | Keychain, máy chủ thật | đang có giấy phép: nhập mã sai; gỡ gắn; mất mạng khi kiểm tra | mã sai không khoá ứng dụng; gỡ gắn xong thì khoá ngay |
| FD-15 | Trình soạn thảo sau R60 | logic thật với UIKit giả (`tests/codeeditor`) | UITextView thật, IME | gõ `print("hi")` ở cuối tệp, đợi một nhịp, xoá lùi; đặt con trỏ cạnh `{` mở ở dòng khác rồi gõ; mở tệp có dòng dài bị gói; xoay máy | không sập; chỉ một cặp ngoặc được tô; dòng gói thụt vào ngay lần mở đầu |
| FD-16 | Màu giao diện XUI | kiểm kiểu với SDK giả | SwiftUI, UIKit; iOS 15 và iOS 16+ | gói `.xpp` có `theme` đủ khoá màu ở `docs/XPP-XUI-SPEC.md` §4; mở danh sách chọn, danh sách sửa được, ô nhiều dòng; VoiceOver đi qua dòng có mũi tên đổi màu | mọi khoá có tác dụng; trên iOS 15 nền trang và thanh điều hướng đổi màu; VoiceOver mở được trang con |
| FD-17 | Hộp thoại của trang web | kiểm kiểu với SDK giả | WebKit | trang `.html` gọi `alert`, `confirm`, `prompt`, liên kết `target="_blank"` tới tệp cùng thư mục; vòng lặp `alert`; đóng màn hình lúc hộp đang mở | hộp hiện đúng, trả đúng giá trị; hộp thứ ba có nút chặn; đóng màn hình không sập |
| FD-18 | Thư mục chính đúng đường dẫn gốc | dẫn đường dẫn (`tests/handbook/origpath.lua`); quyền ghi không kiểm được | chữ ký và profile thật | bản ký có quyền: mở ứng dụng, chạy script in `app.data_path()`, ghi `/var/mobile/Media/1ferver/res/a.txt`, xem bằng trình quản lý tệp; mở lại ứng dụng; nếu máy có XXTouch gốc thì chỉ thử với tệp tạo riêng | in đúng `/var/mobile/Media/1ferver`; tệp có thật ở đó; không còn tệp `.moc-probe-…`; dữ liệu của bản gốc còn nguyên |
| FD-19 | Khi hệ thống từ chối đường dẫn gốc | như trên, với thư mục chính ở nơi khác | hộp cát iOS thật | bản ký thường: chạy cùng script FD-18, thêm `io.open`, `require`, `file.list`, `image.load_file` với đường dẫn `/var/mobile/Media/1ferver/…` | `app.data_path()` là Documents; mọi lệnh đọc, ghi đúng tệp trong Documents; ứng dụng Tệp thấy tệp đó |
| FD-20 | Dừng khi đang so mẫu lâu | `tests/handbook.c` (find, match, LPeg quay lui) | tốc độ CPU, nút bấm thật | chạy `string.rep("a", 30):find(string.rep("a?", 30) .. string.rep("a", 30))` với số lần lớn dần tới khi chạy hơn 10 giây; bấm Dừng, Tạm dừng | dừng trong khoảng 1 giây; giao diện không khựng |
| FD-21 | Web Control khi vào nền và trở lại | quy tắc `ServeStep` (`tests/netcore`) | iOS đóng socket, tự khoá màn hình | bật HTTP rồi HTTPS, đăng nhập từ PC; kéo Trung tâm điều khiển; về màn hình chính 1 phút rồi mở lại; để yên quá thời gian tự khoá | kéo Trung tâm điều khiển không ngắt; mở lại thì cùng cổng, PC không phải đăng nhập lại; màn hình không tự khoá khi máy chủ đang chạy |
| FD-22 | Tab Khác trên iPhone | kiểm kiểu với SDK giả, `tests/splitlayout` | TabView thật | iPhone SE và máy lớn, ba ngôn ngữ: mở tab Khác, vào từng mục, quay lại, xoay; iPad: xem thanh bên | năm tab, không hiện danh sách "More" của hệ thống, không có hai thanh điều hướng; iPad có đủ mục ở thanh bên |
| FD-23 | `find_image` trên ảnh thật | ảnh dựng sẵn, `downscale`, mặt nạ, tốc độ (`tests/handbook/findimage.lua`) | màu và khung chụp của máy, CPU | chụp màn hình trong ứng dụng, cắt một biểu tượng, tìm lại với ngưỡng 90, `find_all`, `downscale = 0.5`; đổi chế độ sáng/tối rồi tìm lại; so con số với bản gốc nếu có | đúng toạ độ, đủ số chỗ; biểu tượng không có thì trả `-1, -1`; ghi thời gian và độ tin cậy (công thức của bản gốc đang UNVERIFIED) |

Ghi kết quả bằng: ngày, máy, iOS, cách ký, đạt/không đạt, ảnh hoặc log. Chưa có dòng nào được đánh dấu đạt.

**Tổng đã test iPhone thật: 0 / (tất cả) — chờ .tipa có entitlements.**
