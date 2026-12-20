# APPLE-PERMISSION-REQUEST — XtouchPR

> Ngày 2026-12-19. Tổng hợp quyền toàn dự án + nội dung gửi Apple (tiếng Anh). Nguyên tắc (mục VI):
> **không đưa quyền nội bộ không có kênh đăng ký chính thức vào danh sách xin cấp.**

## A. Bảng tổng hợp đầy đủ (mỗi quyền 14 thuộc tính)
| Entitlement / Capability | Kiểu | Giá trị hợp lệ | Target | Module | Chức năng | API | Framework | Lý do | iOS | Điều kiện cấp | Quy trình | Tài liệu Apple | Trạng thái |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| App Groups `com.apple.security.application-groups` | array<string> | `[group.com.xtouchpr.XXTExplorer]` | Moc + MocWidget | MocShared, MocWidget | chia sẻ `MocStatus` cho widget | MocShared API | Foundation/WidgetKit | widget đọc trạng thái app | 8.0+ | tự phục vụ | Xcode → Signing & Capabilities → App Groups | developer.apple.com/.../adding-capabilities (App Groups) | 🟡 **CAPABILITY REQUIRED — chưa bật** |
| Background Modes (Background fetch/processing) | Info.plist `UIBackgroundModes` | `[fetch, processing]` | Moc | BackgroundScheduler | chạy lịch nền | BGTaskScheduler | BackgroundTasks | chạy tác vụ đã lên lịch khi nền | 13.0+ | tự phục vụ | Info.plist + Capabilities | BGTaskScheduler docs | 🟢 **đã khai** (runtime cấp) |
| Privacy — Photo Library | Info.plist `NSPhotoLibraryUsageDescription` (+Add) | chuỗi mô tả | Moc | ImageLab/OCR | đọc ảnh để OCR/dò ảnh, lưu ảnh | PhotosUI | Photos/PhotosUI | người dùng chọn ảnh | 6.0+/11+ | người dùng đồng ý | runtime prompt | Requesting authorization (Photos) | 🟢 **USER AUTH — đã khai** (đổi tên "Mộc") |
| Privacy — Local Network | Info.plist `NSLocalNetworkUsageDescription` | chuỗi mô tả | Moc | XXTouchClient, WebControl, http.* | điều khiển XXTouch LAN + Web Control | URLSession/Network | Network | kết nối thiết bị cùng mạng | 14.0+ | người dùng đồng ý | runtime prompt | NSLocalNetworkUsageDescription | 🟢 **USER AUTH — đã khai** |
| ATS local networking | Info.plist `NSAppTransportSecurity.NSAllowsLocalNetworking` | bool true | Moc | http.*, WebControl | cho phép HTTP nội mạng | URLSession | — | XXTouch dùng HTTP LAN | 10.0+ | tự phục vụ | Info.plist | ATS docs | 🟢 đã khai |

## B. KHÔNG thuộc danh sách xin Apple (NOT PUBLICLY SUPPORTED)
Các quyền sau **không có form/kênh đăng ký chính thức** với Apple → **không đưa vào thư xin cấp**:
| Entitlement | Vì sao không xin được | Cơ chế duy nhất |
|---|---|---|
| `com.apple.private.hid.client.event-dispatch` | private, không bán qua Developer Program | **ldid + TrollStore** (người dùng tự chịu) |
| `com.apple.private.hid.client.service-protected` | private | ldid + TrollStore |
| `platform-application` / `com.apple.private.security.no-sandbox` / `QuartzCore.secure-mode` | private; từng gây crash → đang HOÃN | ldid + TrollStore (khi khôi phục) |

> Đây là ranh giới trung thực: **touch/key/chụp toàn màn hình app khác KHÔNG thể phân phối qua App Store**. Chủ dự
> án quyết định mô hình phân phối (TrollStore). XtouchPR không giả định có được các quyền này.

## C. KHÔNG có quyền nào cần "Apple Approval" đặc biệt
XtouchPR **không** dùng entitlement thuộc nhóm cần Apple duyệt qua form (CarPlay, HealthKit nhạy cảm, Critical
Alerts, Multitasking Camera Access, Managed App…). Mọi quyền hợp lệ đều là **tự phục vụ** hoặc **người dùng đồng ý**.

## D. Nội dung gửi Apple (English — App Review / capability justification)
> Dùng khi điền App Privacy / phần mô tả quyền. Mô tả ĐÚNG mục đích sử dụng thực tế.

**App Groups.**
> XtouchPR uses an App Group container (`group.com.xtouchpr.XXTExplorer`) solely to share a small, non-personal
> status record (current automation state, last-run timestamp, next scheduled time) between the main app and its
> WidgetKit extension, so the Home Screen widget can display up-to-date status. No user content or credentials are stored there.

**Background Modes (fetch / processing).**
> The app schedules user-created automation tasks. Background fetch/processing lets a due task run at its scheduled
> time when the app is not in the foreground. Background execution is gated by an explicit in-app toggle and runs
> only brief, user-configured tasks; no continuous background activity is performed.

**Photo Library usage.**
> With the user's permission, the app reads images the user explicitly selects to perform on-device text
> recognition (OCR) and template image matching, and optionally saves a processed copy back to the library.
> Images are processed on-device and are not uploaded.

**Local Network usage.**
> The app connects to a user-specified device on the same local network (the user's own XXTouch host) to send
> script-control commands, and optionally serves a small local control page. No scanning beyond the user-provided
> address/port is performed; nothing is sent to external servers.

## E. Việc chủ dự án cần làm (từ bảng A)
1. Bật **App Groups** (cùng group id) ở CẢ Moc và MocWidget trong Entitlements.
2. Điền privacy descriptions (đã có; nên đổi "Mộc"→"XtouchPR").
3. Quyết mô hình phân phối cho HID/capture (App Store không nhận → TrollStore).
