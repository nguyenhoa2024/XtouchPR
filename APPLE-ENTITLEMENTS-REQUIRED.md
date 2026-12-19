# APPLE-ENTITLEMENTS-REQUIRED — XtouchPR

> Tổng hợp quyền/entitlement/khai báo cần cho từng chức năng, để CHỦ DỰ ÁN gửi Apple / khai báo Signing.
> Claude **không** sửa `Entitlements.plist`, không tự cấp quyền, không giả lập PASS. Đây chỉ là bản kê khai.
> Trạng thái nguồn: ✅ source-complete · ◐ một phần · ⛔ chưa làm. Mọi dòng đều **CHƯA kiểm thử thiết bị thật**.

| # | Chức năng | API iOS dùng | Quyền / khai báo | Target | File cấu hình | Nguồn | Ghi chú |
|---|-----------|--------------|------------------|--------|---------------|-------|---------|
| 1 | Touch / Key (HID bơm sự kiện) | IOKit HID (riêng tư) | `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected` | App chính | `Entitlements.plist` (TrollStore/ldid) | ✅ host hook + degrade | Entitlement RIÊNG TƯ — chỉ TrollStore/ký đặc biệt; `package.sh` không tự loại HID. |
| 2 | Chụp toàn màn hình (screen.image full) | ReplayKit / IOSurface riêng tư | tuỳ cơ chế — RIÊNG TƯ | App chính | `Entitlements.plist` | ◐ interface + degrade an toàn | API công khai không cho chụp ngoài app; cần quyền đặc biệt. |
| 3 | Web Control (LAN) | Network.framework NWListener | `NSLocalNetworkUsageDescription` (đã có) | App chính | `Info.plist` (qua project.yml) | ✅ | TN3179: listener TCP nội bộ cần quyền Local Network. KHÔNG cần Bonjour/multicast. |
| 4 | Web Control HTTPS/TLS | NWProtocolTLS + SecPKCS12Import | **Không cần entitlement/ATS thêm** cho listener vào | App chính | — | ✅ (chủ dự án cấp `webcontrol.p12`) | Chứng chỉ + khoá riêng do chủ dự án cấp; app chỉ nạp. |
| 5 | Widget trạng thái | WidgetKit + App Group | `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` | App chính **và** Widget extension | `Entitlements.plist` (cả 2 target) | ◐ degrade "chưa cấu hình" nếu thiếu | Phải bật App Group ở CẢ hai target thì widget mới đọc được trạng thái. |
| 6 | Chạy nền làm mới (Scheduler) | BGTaskScheduler | `UIBackgroundModes` = `fetch`,`processing`; `BGTaskSchedulerPermittedIdentifiers` = `<bundleID>.refresh` | App chính | `Info.plist` | ✅ | iOS quyết định thời điểm chạy; không đảm bảo đúng giờ. |
| 7 | Chọn ảnh (Image Lab) | PhotosUI / PHPicker | `NSPhotoLibraryUsageDescription` (nếu dùng đọc thư viện trực tiếp); PHPicker không cần quyền | App chính | `Info.plist` | ✅ (iOS15: PHPicker) | PHPicker out-of-process không cần quyền; chỉ cần quyền nếu đọc PHAsset trực tiếp. |
| 8 | Đèn flash (device.flash) | AVCaptureDevice.torch | `NSCameraUsageDescription` | App chính | `Info.plist` | ◐ (nhóm B đang làm) | torch cần quyền camera trên iOS. |
| 9 | Rung (device.vibrate) | AudioServices / UIImpactFeedback | Không cần quyền | App chính | — | ◐ | Công khai, không cần khai báo. |
| 10 | Độ sáng (device.brightness/set) | UIScreen.brightness | Không cần quyền | App chính | — | ◐ | Công khai. |
| 11 | Clipboard text | UIPasteboard | iOS ≥14 hiện thông báo dán; PasteButton không cần | App chính | — | ✅ | iOS15 fallback dùng dán do người dùng khởi xướng. |
| 11b | Clipboard URL/ảnh (get/set/has _url/_image) | UIPasteboard.url/image + CoreGraphics | **Không cần entitlement/Info.plist** | App chính | — | ◐ (host Swift, chờ thiết bị) | iOS có thể hiện nhắc dán khi ĐỌC pasteboard; ghi (set) không nhắc. |
| 12 | Giải mã/mã hoá ảnh (image.load_data/img:png, clipboard image) | CoreGraphics + ImageIO (ImageCodec.swift) | **Không cần quyền** | App chính | — | ◐ | Codec trong bộ nhớ; không đụng thư viện ảnh. |
| 13 | device.play_sound | AudioServicesPlaySystemSound | **Không cần quyền** | App chính | — | ◐ | Âm hệ thống công khai. |
| 14 | device.volume (đọc) | AVAudioSession.outputVolume | **Không cần quyền** (chỉ đọc) | App chính | — | ◐ | ĐẶT âm lượng là API riêng tư → KHÔNG triển khai. |
| 15 | device.type/logical_w/h, app.localized_name, sys.language/version/osversion | UIDevice/uname/UIScreen/Bundle/Locale | **Không cần quyền** | App chính | — | ◐ | Thông tin công khai. |
| 16 | sys.stat/statvfs/lchown/lchmod/times, file.find(glob), device.ifaddrs | POSIX (stat/statvfs/lchown/chmod/times/glob/getifaddrs) | **Không cần quyền** | App chính | — | I&T | Thuần C POSIX trong sandbox app; đã test logic Linux. |
| 17 | pasteboard.read/write theo UTI | UIPasteboard dataForPasteboardType | **Không cần entitlement/Info.plist** | App chính | — | ◐ | iOS có thể hiện nhắc dán khi ĐỌC; ghi không nhắc. |
| 18 | cv.* (OpenCV) | — | **(chưa có)** phụ thuộc framework OpenCV | App chính | — | ✗ B-CV-1 | Quyết định phạm vi/nền tảng của chủ dự án; không cần quyền Apple nhưng cần nhúng lib. |

## Lưu ý ký & phân phối
- Bản TrollStore/`.tipa` (ldid ad-hoc + `Entitlements.plist`): HID (mục 1) chưa kiểm chứng trên thiết bị.
- Bản App Store/Apple-dev (`package.sh`): chưa xác nhận ký hoặc chạy.
  - ⚠️ **D6 phát hiện**: `package.sh` hiện KHÔNG strip hai key HID riêng tư cho đường Apple-signed → ký Apple sẽ bị từ chối nếu entitlement vẫn còn. **Chủ dự án** cần cấu hình ký phù hợp (strip HID hoặc dùng profile hỗ trợ) — Claude không sửa `Entitlements.plist`/ký.
  - Widget cần `MocWidget.entitlements` + cấu hình ký riêng; bật App Group (mục 5) cho CẢ app và widget kèm provisioning profile.
- Signing, Provisioning Profile, License Server: **chủ dự án phụ trách** (Claude không đụng).

## Chưa xác minh được trên Linux
Toàn bộ bảng: logic/interface source-complete hoặc một phần; **chưa** có thiết bị iOS/Xcode để xác nhận quyền thực sự được cấp và API chạy. Xem `DEVICE-TEST-MATRIX.md`.
