# Quyền hệ thống / Apple cần cho Native Automation Engine (Moc)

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
- **Thuật toán xử lý ảnh (color/find_color/is_colors/find_image):** C thuần trong `AutoBridge.c`, **không cần quyền**, đã test trên Linux. Chạy trên buffer do phần chụp cấp.

## 4. OCR (screen.ocr)
- **API:** Apple **Vision** `VNRecognizeTextRequest` (CÔNG KHAI, không cần quyền đặc biệt) — `Automation.swift`.
- **Điều kiện:** chạy trên ảnh do phần chụp (mục 3) cấp. Bản thân OCR không bị giới hạn quyền.

## 5. Không cần quyền
- Lua runtime, sys.msleep/log/toast, trần RAM, nút Dừng, quản lý/soạn/chạy script: thuần trong app.

## Tóm tắt cho Apple
Cần cấp cho bundle (hoặc xác nhận cho TrollStore): **HID event dispatch** (chạm/phím) và **đọc framebuffer toàn màn hình** (chụp app khác). OCR và chụp cửa sổ-của-chính-app thì không cần.
