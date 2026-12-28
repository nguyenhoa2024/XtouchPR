# Quyền hệ thống / Apple cần cho Native Automation Engine (Moc)

> Bảng hiện hành, đã đối chiếu với tệp quyền và gói đã đóng: `docs/PERMISSIONS-0.50.md`. Tệp này giữ lại làm lịch sử, nhiều dòng không còn đúng.

> Dành cho chủ dự án liên hệ Apple / cấu hình TrollStore. Đây là **khai báo quyền**, KHÔNG vô hiệu hóa
> cơ chế bảo mật hệ thống. Mỗi dòng: chức năng → API dùng → quyền/entitlement → điều kiện hoạt động.
> File entitlements: `Moc/Entitlements.plist` (nhúng bằng `ldid -SEntitlements.plist` khi đóng gói TIPA).

## 1. Bơm chạm (touch.*) — HID digitizer
- **API:** `IOHIDEventSystemClientCreate`, `IOHIDEventCreateDigitizerEvent`, `IOHIDEventCreateDigitizerFingerEvent`, `IOHIDEventAppendEvent`, `IOHIDEventSystemClientDispatchEvent` (IOKit, private). Nạp bằng `dlsym` trong `iOS/HID.c`.
- **Entitlement:** `com.apple.private.hid.client.event-dispatch`, `platform-application`.
- **Điều kiện:** máy jailbreak + cài qua TrollStore (cho entitlement tùy ý), hoặc Apple cấp quyền HID. App Store KHÔNG cấp.

## 2. Bơm phím cứng (key.*) — HID keyboard/consumer
- **API:** `IOHIDEventCreateKeyboardEvent` + dispatch như trên. Map tên→(usage page 0x0C, usage) trong `HID.c` (HOME/POWER/VOLUME_UP/DOWN/MUTE/PLAY/PAUSE/NEXT/PREV…).
- **Entitlement:** như mục 1.
- **Điều kiện:** như mục 1. Lưu ý usage code có thể khác theo bản iOS — cần kiểm trên máy.

## 3. Chụp màn hình (screen.snapshot/color/find_color/is_colors/find_image/ocr)
- **Phần Moc TỰ chụp được (không cần quyền đặc biệt):** cửa sổ của chính Moc, qua `UIWindow.layer.render(in:)` + `CGContext` (`Automation.swift`). Hoạt động ngay.
- **Phần cần quyền — chụp TOÀN MÀN HÌNH (app khác):**
  - **API:** `IOMobileFramebuffer` / `CADisplay` / `IOSurface` (private) hoặc dịch vụ chụp của hệ thống.
  - **Entitlement:** `com.apple.private.security.no-sandbox` (thoát container) + quyền truy cập framebuffer; tùy bản iOS.
  - **Điều kiện:** jailbreak + TrollStore, hoặc Apple cấp. Khi chưa có, `screen.*` chỉ thấy UI của Moc.
  - ⚠️ **P0:** entitlement `no-sandbox` + `platform-application` + `QuartzCore.secure-mode` đã **tạm gỡ khỏi `Entitlements.plist`** vì nghi gây crash khi mở app trên thiết bị (xem `CRASH-P0.md`). SOURCE giữ nguyên; sẽ khôi phục khi `.ips` xác nhận an toàn.
- **Thuật toán xử lý ảnh (color/find_color/is_colors/find_image):** C thuần trong `AutoBridge.c`, **không cần quyền**, đã test trên Linux. Chạy trên buffer do phần chụp cấp.

## 4. OCR (screen.ocr)
- **API:** Apple **Vision** `VNRecognizeTextRequest` (CÔNG KHAI, không cần quyền đặc biệt) — `Automation.swift`.
- **Điều kiện:** chạy trên ảnh do phần chụp (mục 3) cấp. Bản thân OCR không bị giới hạn quyền.

## 5. Không cần entitlement đặc biệt (chỉ cần chuỗi mục đích trong Info.plist — quyền CÔNG KHAI)
- **Mạng nội bộ** (tab Điều khiển → XXTouch qua HTTP LAN): `NSLocalNetworkUsageDescription` + ATS `NSAllowsArbitraryLoads`. iOS sẽ hỏi người dùng 1 lần. KHÔNG cần Apple duyệt.
- **Thư viện ảnh** (OCR/ImageLab nhập ảnh): `NSPhotoLibraryUsageDescription` (đọc) + `NSPhotoLibraryAddUsageDescription` (lưu). Quyền người dùng, không cần Apple duyệt.

## 6. Không cần quyền gì
- Lua runtime; `sys.msleep/log/toast/tick/time/clock/rnd`; `json.encode/decode`; `utils.base64_*`; trần RAM; nút Dừng; quản lý/soạn/chạy script: thuần trong app, đã test trên Linux.

## 7. Chức năng app-level mới (Scheduler / Web Control / Widget)
- **Lập lịch (Scheduler)** — chạy script theo giờ:
  - **Khi app đang mở:** KHÔNG cần quyền. Timer trên RunLoop main, chỉ chạy khi foreground/khoảng nền ngắn.
  - **Chạy nền thật (app bị treo/khóa máy):** cần `BGTaskScheduler` + `UIBackgroundModes` (processing) + đăng ký
    `BGTaskSchedulerPermittedIdentifiers` trong Info.plist. **Chủ dự án** bật sau; hiện tác vụ tới hạn chạy BÙ khi mở lại app.
    iOS vẫn giới hạn thời điểm/thời lượng nền — không đảm bảo chạy đúng giây khi máy khóa.
- **Web Control** — máy chủ HTTP nhúng trong LAN:
  - **Mạng nội bộ:** `NSLocalNetworkUsageDescription` + ATS `NSAllowsArbitraryLoads` (ĐÃ có trong Info.plist). iOS hỏi 1 lần.
  - **Mật khẩu:** băm PBKDF2-HMAC-SHA256 (CommonCrypto) lưu Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`). KHÔNG cần quyền đặc biệt.
  - **TLS/HTTPS (NỢ KỸ THUẬT):** hiện truyền tải HTTP thường — CHỈ dùng LAN tin cậy. Muốn TLS cần `sec_identity`
    (chứng chỉ) **chủ dự án** cấp; chưa triển khai. iOS treo socket khi app vào nền (server chỉ phục vụ khi app mở).
- **Widget (WidgetKit)** — đọc trạng thái qua App Group:
  - **App Group:** `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` phải có trong Entitlements của
    **CẢ** app chính **lẫn** widget (`MocWidget`). **Chủ dự án** cấp (Claude không sửa Entitlements). Chưa có → widget
    hiển thị "Chưa cấu hình App Group" (không crash; `MocShared` lùi về `.standard`).
  - **Ký extension:** widget `.appex` phải được ký. `package.sh` dùng ký tự động; workflow TIPA đã ldid mọi `*.appex`
    (dùng `MocWidget.entitlements` nếu chủ dự án thêm). Thiếu ký → widget không chạy trên máy bắt buộc chữ ký.

## ⚠️ BLOCKER build: workflow trên origin THIẾU bước nhúng entitlements
Bản `.github/workflows/build-tipa.yml` **đang chạy trên origin KHÔNG có** bước `ldid -SEntitlements.plist "$APP/Moc"`.
Vì vậy `Moc.tipa` do Actions tạo (vd run 50437815910) **chưa nhúng entitlements** → khi cài qua TrollStore, các
quyền HID/no-sandbox **không có hiệu lực** → `touch.*`, `key.*`, chụp toàn màn hình sẽ không hoạt động dù source đủ.
Bản sửa (thêm bước ldid) **đã có ở local** nhưng chưa push được vì Personal Access Token thiếu scope **`workflow`**.
- **Cách xử lý (chọn 1):**
  - (a) cấp token scope `workflow` (classic PAT: tick `workflow`; fine-grained: *Workflows → Read and write*) rồi báo để tao push bản local đã sẵn sàng; **hoặc**
  - (b) tự sửa `.github/workflows/build-tipa.yml` trên GitHub web, 2 chỗ:
    1. Đổi bước cài công cụ: `run: brew install xcodegen` → `run: brew install xcodegen ldid`.
    2. **Trong** bước `Package Payload -> Moc.tipa` (vì biến `$APP` chỉ được gán bên trong bước này), chèn dòng dưới **sau** `test -x "$APP/Moc"` và **trước** `cp -R "$APP" payload/Payload/`:
       ```
       ldid -SEntitlements.plist "$APP/Moc"
       ```
  > Lưu ý: KHÔNG đặt lệnh `ldid` ở một bước (step) đứng trước — ở đó `$APP` chưa tồn tại nên sẽ lỗi.

## Tóm tắt cho Apple
Cần cấp cho bundle (hoặc xác nhận cho TrollStore): **HID event dispatch** (chạm/phím) và **đọc framebuffer toàn màn hình** (chụp app khác). OCR, chụp cửa sổ-của-chính-app, mạng nội bộ, thư viện ảnh, json/utils: KHÔNG cần Apple duyệt.
