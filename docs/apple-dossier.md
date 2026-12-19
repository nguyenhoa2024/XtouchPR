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

## 2. Entitlement yêu cầu & lý do
| Entitlement | Dùng cho | API | Vì sao cần |
|---|---|---|---|
| `com.apple.private.hid.client.event-dispatch` | Bơm chạm & phím | `IOHIDEventSystemClientDispatchEvent`, `IOHIDEventCreateDigitizerEvent/FingerEvent`, `IOHIDEventCreateKeyboardEvent` | Tạo sự kiện chạm/phím để tự động hoá thao tác trên thiết bị người dùng |
| `platform-application` | Chạy như app nền tảng | (điều kiện tiên quyết của IOKit HID) | Nhiều API HID yêu cầu — **tạm gỡ (P0 crash), chờ .ips** |
| `com.apple.private.security.no-sandbox` | Chụp toàn màn hình | Framebuffer/IOSurface | Đọc màu/ảnh màn hình — **tạm gỡ (P0 crash), chờ .ips** |

> ⚠️ Bản hiện tại (`Entitlements.plist`) chỉ còn 2 khoá HID (`event-dispatch`, `service-protected`) để app mở được.
> `platform-application`, `no-sandbox`, `QuartzCore.secure-mode` tạm gỡ do nghi gây crash launch — xem `CRASH-P0.md`.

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
- Regression toàn dự án: EXIT=0 (`.ai/tests/linux.sh`). `swiftc -parse` toàn bộ Swift=PASS.

> Lưu ý trung thực: kiểm thử trên là **logic/thuật toán**. Việc HID có thật sự sinh chạm/phím và chụp
> toàn màn hình **chưa** kiểm thử — cần quyền + thiết bị (xem mục 5).

## 5. Chức năng chờ quyền & phương án xác minh sau khi được cấp
| Chức năng | Nguyên nhân chưa test | Quyền cần | Xác minh sau khi có quyền |
|---|---|---|---|
| Chạm (touch.*) | cần entitlement HID + thiết bị | event-dispatch | Chạy `touch.tap/swipe` trên app Settings, quay màn hình xác nhận có chạm |
| Phím (key.*) | như trên | event-dispatch | `key.press('VOLUME_UP')` → quan sát mức âm lượng thay đổi |
| Chụp toàn màn hình | cần no-sandbox/framebuffer | no-sandbox + framebuffer | `screen.snapshot()` app khác → so màu điểm với ảnh chụp tay |

Trước khi có quyền: ba chức năng trên vẫn **có source + backend đầy đủ**; chạy sẽ trả lỗi rõ ("chưa khả dụng / cần quyền") thay vì giả thành công.

## 5b. Phân loại API theo mức truy cập
| Chức năng | Loại API | Quyền | Kiểm thử |
|---|---|---|---|
| OCR (`screen.ocr`) | **CÔNG KHAI** (Vision) | không cần | logic PASS; chạy khi build iOS |
| Chụp cửa sổ của chính app | **CÔNG KHAI** (UIKit/CoreGraphics) | không cần | logic PASS; chạy khi build iOS |
| Thuật toán ảnh (color/find_color/is_colors/find_image/wait_color/tap_color) | **CÔNG KHAI** (C thuần) | không cần | **PASS trên Ubuntu** |
| Giải mã ảnh mẫu | **CÔNG KHAI** (UIImage) | không cần | logic PASS |
| Lua runtime, sys.* (msleep/log/toast/tick/time/clock/rnd), Dừng, trần RAM | **CÔNG KHAI** | không cần | **PASS trên Ubuntu** |
| json.encode/decode, utils.base64_* | **CÔNG KHAI** (C thuần) | không cần | **PASS trên Ubuntu** |
| Điều khiển XXTouch (LAN HTTP) | **CÔNG KHAI** | chuỗi Info.plist (local network) | logic normalize PASS; kết nối thật chờ thiết bị |
| Bơm chạm (`touch.*`) | **HẠN CHẾ** (IOKit HID private) | `com.apple.private.hid.client.event-dispatch` **chưa cấp** | marshaling PASS; hiệu lực thật chờ quyền+thiết bị |
| Bơm phím (`key.*`) | **HẠN CHẾ** (IOKit HID private) | như trên **chưa cấp** | marshaling PASS; chờ quyền+thiết bị |
| Chụp toàn màn hình (app khác) | **HẠN CHẾ** (framebuffer private) | `com.apple.private.security.no-sandbox` + framebuffer **chưa cấp** | thuật toán PASS; nguồn ảnh chờ quyền |

## 6. Môi trường phân phối hiện tại
TrollStore (máy jailbreak của người dùng) cho phép nhúng các entitlement trên bằng `ldid -SEntitlements.plist`
(xem `Moc/Entitlements.plist` + workflow `.github/workflows/build-tipa.yml`). Đây là cách xác minh thực tế
sớm nhất, không chờ Apple.

> ⚠️ **Hiện trạng:** workflow **trên origin** CHƯA có bước `ldid` → `.tipa` đã build nhưng CHƯA nhúng entitlements.
> Phải cập nhật workflow (cần token scope `workflow`) rồi build lại mới có `.tipa` đủ quyền để test HID/capture.
> Xem `PERMISSIONS.md` mục BLOCKER. Các quyền private ở trên vẫn **CHƯA được cấp/ xác minh trên thiết bị** (0 test thật).
