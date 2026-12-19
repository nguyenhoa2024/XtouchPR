# Hồ sơ kỹ thuật xin entitlement — Ứng dụng "Mộc" (Moc)

> Soạn cho: chủ dự án gửi Apple Developer (bộ phận xét duyệt entitlement) / lưu hồ sơ kỹ thuật.
> Mục đích: xin quyền cho Native Automation Engine. Trung thực: các entitlement bên dưới là **private
> (Apple-internal)**; Apple hiếm khi cấp cho bên thứ ba. Đường phân phối thực tế đang dùng là **TrollStore**
> (cho phép entitlement tùy ý mà không cần Apple cấp). Hồ sơ này để (a) minh bạch kỹ thuật, (b) nếu Apple
> có chương trình cấp quyền phù hợp thì nộp.

## 1. Mô tả ứng dụng
Mộc là ứng dụng tự động hóa thao tác **trên chính thiết bị của người dùng** (cá nhân hoá, kiểm thử, trợ năng).
Người dùng viết script Lua; engine mô phỏng chạm/phím và đọc màn hình để lặp lại thao tác. Không nhắm tới
thiết bị của người khác, không thu thập dữ liệu bên thứ ba, không vượt bảo mật của ứng dụng khác.

- Bundle: `com.xtouchpr.XXTExplorer` · Tên hiển thị: `XtouchPR` · iOS tối thiểu 16.0 · ngôn ngữ vi/en.
- Engine: `iOS/AutoBridge.c` (Lua 5.4), `iOS/HID.c` (IOKit), `iOS/Automation.swift` (host).

## 2. Entitlement & quyền — bản kiểm kê (chủ dự án quyết định việc xin Apple)

> **Phân vai:** quyết định xin/cấp entitlement và nộp Apple **do chủ dự án phụ trách**. Claude **không tự thêm/xóa/sửa
> `Entitlements.plist`**. Bảng dưới chỉ liệt kê đúng những gì **mã nguồn hiện tại** chạm tới, phân loại rõ ràng để
> chủ dự án tự chọn tập quyền sẽ xin.

| Entitlement (private) | Trạng thái với mã hiện tại | Dùng cho | API |
|---|---|---|---|
| `com.apple.private.hid.client.event-dispatch` | **BẮT BUỘC** — `HID.c` gọi trực tiếp | Bơm chạm & phím | `IOHIDEventSystemClientDispatchEvent`, `IOHIDEventCreateDigitizer/Finger/KeyboardEvent` |
| `com.apple.private.hid.client.service-protected` | **BẮT BUỘC** — mở client HID bảo vệ | như trên | `IOHIDEventSystemClientCreate` |
| `platform-application` | **GIẢ ĐỊNH, CHƯA XÁC MINH** — mã không tham chiếu trực tiếp; nhiều client IOKit HID cần khoá này để dispatch có hiệu lực | (điều kiện tiên quyết HID — nghi) | — |
| `com.apple.private.security.no-sandbox` + framebuffer/IOSurface | **CHƯA DÙNG trong mã** — `moc_host_capture` chỉ chụp **cửa sổ của chính Moc** (không cần quyền). Chụp xuyên app khác **chưa được cài đặt** | (chỉ cần nếu sau này thêm chụp app khác) | — |

> Trung thực: **mã nguồn hiện tại chỉ bắt buộc 2 khoá HID.** `platform-application` là giả định cần kiểm chứng bằng
> thiết bị + `.ips`; `no-sandbox`/framebuffer **không** cần cho tính năng đang có (capture = cửa sổ của chính app).

OCR dùng **Vision (công khai)** — KHÔNG cần entitlement. Chụp cửa sổ của chính Moc — KHÔNG cần entitlement.

**Quyền công khai (chỉ cần chuỗi mục đích trong Info.plist, người dùng tự đồng ý — KHÔNG cần Apple duyệt):**
| Khoá Info.plist | Dùng cho |
|---|---|
| `NSLocalNetworkUsageDescription` + ATS `NSAllowsLocalNetworking` | Tab Điều khiển kết nối XXTouch qua HTTP trong LAN |
| `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription` | Đọc ảnh để OCR/dò mẫu; lưu ảnh kết quả |

## 3. API sử dụng (chi tiết)
- Chạm: `IOHIDEventCreateDigitizerEvent` + `IOHIDEventCreateDigitizerFingerEvent` (transducer finger, toạ độ chuẩn hoá 0..1) → `IOHIDEventAppendEvent` → `IOHIDEventSystemClientDispatchEvent`.
- Phím: `IOHIDEventCreateKeyboardEvent` (Consumer usage page 0x0C: HOME 0x40, POWER 0x30, VOLUME_UP 0xE9, VOLUME_DOWN 0xEA…).
- Nạp hàm bằng `dlsym(RTLD_DEFAULT, …)` để build không phụ thuộc symbol; nếu không có quyền/sai iOS thì no-op an toàn (không crash).
- Màn hình: chụp → buffer RGBA8888; thuật toán color/find_color/is_colors/find_image chạy trên buffer; OCR qua `VNRecognizeTextRequest`.

## 4. Kết quả kiểm thử logic (đã chạy thật trên Ubuntu)
- Marshaling Lua↔C (touch/key/sys): PASS — `tap`→down+up, `swipe`→down+move×n+up, `key.press`→down+up.
- Thuật toán ảnh trên khung tổng hợp: `color`=PASS, `find_color`=PASS, `is_colors`(đúng/sai)=PASS, `find_image`=PASS.
- Runtime: nút Dừng cắt vòng lặp vô hạn=PASS; trần RAM 256MB từ chối phình bộ nhớ, không crash=PASS.
- Regression toàn dự án: EXIT=0 (`tests/run-automation.sh`). `swiftc -parse` toàn bộ Swift=PASS.

> Lưu ý trung thực: kiểm thử trên là **logic/thuật toán**. Việc HID có thật sự sinh chạm/phím và chụp
> toàn màn hình **chưa** kiểm thử — cần quyền + thiết bị (xem mục 5).

## 5. Chức năng chờ quyền & phương án xác minh sau khi được cấp
| Chức năng | Nguyên nhân chưa test | Quyền cần | Xác minh sau khi có quyền |
|---|---|---|---|
| Chạm (touch.*) | cần entitlement HID + thiết bị | event-dispatch + service-protected | Chạy `touch.tap/swipe` trên app Settings, quay màn hình xác nhận có chạm |
| Phím (key.*) | như trên | như trên | `key.press('VOLUME_UP')` → quan sát mức âm lượng thay đổi |
| Chụp **cửa sổ của chính Moc** (`screen.snapshot/color/find_*/ocr`) | API công khai, chỉ chờ build iOS thật | **không cần** | `screen.ocr()` trên nội dung Moc → so với văn bản hiển thị |

> Chụp **xuyên app khác** (toàn màn hình) **chưa được cài đặt trong mã** — không phải "chờ quyền" của tính năng đang có.
> Nếu chủ dự án muốn thêm, sẽ cần entitlement framebuffer/`no-sandbox` + mã mới; hiện `moc_host_capture` chỉ render cửa sổ của Moc.

Trước khi có quyền HID: `touch.*`/`key.*` vẫn **có source + backend đầy đủ** và **không crash**. Các hàm bơm
(`moc_hid_touch`/`moc_hid_key`) là `void` nên khi không bơm được sẽ **im lặng no-op**. No-op có thể do **nhiều**
nguyên nhân mà mã **không** phân biệt được, ví dụ: (a) `HID.c resolve()` trả 0 — thiếu symbol IOKit / sai bản iOS /
tạo client thất bại; (b) `resolve()` trả 1 (symbol có, client tạo được) nhưng **dispatch không được cấp quyền**;
(c) tên phím không nằm trong bảng usage, tạo `IOHIDEvent` thất bại, hoặc `moc_host_screen_size` trả kích thước
không hợp lệ (xem `HID.c:87–119`). Tức là no-op **không** đồng nghĩa với "thiếu quyền" — chớ suy ra nguyên nhân từ
giá trị trả về.

> ⚠️ **Giới hạn phát hiện lỗi (quan trọng, không được báo PASS giả):** vì hàm HID là `void` và `l_touch_*`/`l_key_*`
> (AutoBridge.c:82–93) luôn trả 0, **script Lua KHÔNG phân biệt được "đã bơm chạm/phím thật" với "no-op do thiếu
> quyền"** — `pcall` sẽ báo thành công dù không có input nào được gửi. `resolve()` chỉ kiểm tra nạp symbol + tạo
> client, **không** kiểm tra quyền dispatch. Do đó `touch.*`/`key.*` **bắt buộc xác minh bằng quan sát trên thiết bị
> thật** (xem cột "Xác minh" ở bảng trên), không thể kết luận từ giá trị trả về trong script.
>
> Ngược lại, `screen.*` (snapshot/color/find_*/ocr) **có** báo lỗi bắt được: khi chụp chưa khả dụng, tầng C gọi
> `luaL_error(... "cần quyền")` → `pcall` bắt được. Khác biệt này do thiết kế fire-and-forget của HID.

## 5b. Phân loại API theo mức truy cập
| Chức năng | Loại API | Quyền | Kiểm thử |
|---|---|---|---|
| OCR (`screen.ocr`) | **CÔNG KHAI** (Vision) | không cần | logic PASS; chạy khi build iOS |
| Chụp cửa sổ của chính app | **CÔNG KHAI** (UIKit/CoreGraphics) | không cần | logic PASS; chạy khi build iOS |
| Thuật toán ảnh (color/find_color/is_colors/find_image/wait_color/tap_color) | **CÔNG KHAI** (C thuần) | không cần | **PASS trên Ubuntu** |
| Giải mã ảnh mẫu | **CÔNG KHAI** (UIImage) | không cần | logic PASS |
| Lua runtime, sys.* (msleep/log/toast/tick/time/clock/rnd), Dừng, trần RAM | **CÔNG KHAI** | không cần | **PASS trên Ubuntu** |
| json.encode/decode, utils.base64/hex/url/md5/sha1/sha256/crc32 | **CÔNG KHAI** (C thuần) | không cần | **PASS trên Ubuntu** (vector chuẩn) |
| file.copy/move/read_lines + string.replace/pad/lines | **CÔNG KHAI** (C/Lua) | không cần | **PASS trên Ubuntu** |
| clipboard.get/set/has_text/clear | **CÔNG KHAI** (UIPasteboard) | không cần | marshaling PASS Ubuntu; **hành vi thiết bị CHƯA test** |
| device.name/model/system_version/battery_*/idiom/screen_* | **CÔNG KHAI** (UIDevice/UIScreen) | không cần | marshaling PASS Ubuntu; **hành vi thiết bị CHƯA test** |
| http.get/post/request | **CÔNG KHAI** (URLSession) | không cần (ATS mặc định) | marshaling PASS Ubuntu; **mạng thật CHƯA test** |
| dialog.alert/input/confirm | **CÔNG KHAI** (UIAlertController) | không cần | marshaling PASS Ubuntu; **UI thật CHƯA test** |
| app.bundle_id/version/build/name/open_url/can_open | **CÔNG KHAI** (Bundle/UIApplication) | không cần (scheme tuỳ biến cần LSApplicationQueriesSchemes) | marshaling PASS Ubuntu; **hành vi CHƯA test** |
| Điều khiển XXTouch (LAN HTTP) | **CÔNG KHAI** | chuỗi Info.plist (local network) | logic normalize PASS; kết nối thật chờ thiết bị |
| Bơm chạm (`touch.*`) | **HẠN CHẾ** (IOKit HID private) | `com.apple.private.hid.client.event-dispatch` **chưa cấp** | marshaling PASS; hiệu lực thật chờ quyền+thiết bị |
| Bơm phím (`key.*`) | **HẠN CHẾ** (IOKit HID private) | như trên **chưa cấp** | marshaling PASS; chờ quyền+thiết bị |
| Chụp toàn màn hình (app khác) | **CHƯA CÀI ĐẶT trong mã** | (nếu thêm) framebuffer/`no-sandbox` | không áp dụng — tính năng chưa tồn tại |

## 6. Môi trường phân phối hiện tại
TrollStore (máy của người dùng) cho phép nhúng entitlement tùy ý bằng `ldid -SEntitlements.plist` mà không cần Apple cấp.
Workflow `.github/workflows/build-tipa.yml` **đã có** bước `ldid -S` + `ldid -e` + kiểm tra khớp entitlements nhúng với
`Entitlements.plist` (build PASS = đã nhúng đúng). Đây là cách xác minh thực tế sớm nhất, không chờ Apple.

> **Phân vai & hiện trạng (2026-12-19):** tập entitlements trong `Entitlements.plist` **do chủ dự án quản lý**; Claude
> không sửa file này. Các quyền private ở trên vẫn **CHƯA được xác minh có hiệu lực trên thiết bị thật** (chưa có `.ips`/
> chưa test HID thật). Báo cáo chỉ khẳng định PASS cho phần **logic đã chạy** (xem mục 4), không khẳng định tính năng thiết bị.
