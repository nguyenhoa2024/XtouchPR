# 04 — Entitlement Justification (biện giải cho Apple)

> XtouchPR · `com.xtouchpr.XXTExplorer` · iOS 15.0+ · HEAD `b872ef7` · 2026-12-20.
> Biện giải mục đích sử dụng cho từng quyền cần cấu hình/phê duyệt. Trình bày trung thực; không khẳng định Apple sẽ cấp quyền private. Chủ dự án nộp hồ sơ & cấu hình quyền.

## A. Private entitlement — HID event dispatch (mục 1)
**Entitlement:** `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected`
**Mục đích:** Lõi tự động hoá của XtouchPR bơm sự kiện chạm/phím cấp hệ thống (`IOHIDEventSystemClientDispatchEvent`) để chạy kịch bản thao tác do CHÍNH người dùng viết trên thiết bị của họ — không thu thập dữ liệu, không nhắm người dùng khác.
**Vì sao cần:** iOS không cung cấp API công khai để một app bơm sự kiện cảm ứng ra ngoài phạm vi view của mình. Không có entitlement này, các hàm `screen.tap/swipe` và `key.*` không thể tác động tới hệ thống.
**Trung thực về khả năng cấp:** Đây là entitlement **riêng tư**. Apple **thường không cấp** cho app phân phối qua App Store. Thực tế hiệu lực chỉ đạt khi app được ký qua TrollStore/ldid (cho phép entitlement tuỳ ý) hoặc theo thoả thuận doanh nghiệp/đặc biệt với Apple. **Chúng tôi không tuyên bố Apple sẽ phê duyệt.** Chủ dự án quyết định con đường ký & phân phối.
**An toàn:** Đây là KHAI BÁO quyền, không phải vô hiệu hoá sandbox. Bộ entitlement đã được thu gọn tối thiểu (chỉ 2 khoá HID) sau sự cố P0 (`docs/CRASH-P0.md`) — đã gỡ `platform-application`, `no-sandbox`, `QuartzCore.secure-mode` để tránh app bị SpringBoard từ chối khởi chạy.
**Khi chưa cấp:** app vẫn mở, UI/editor/scheduler/web-control hoạt động; chỉ các lệnh bơm HID trả lỗi gọn — không crash.

## B. Capability — App Groups (mục 7)
**Capability:** `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer`
**Mục đích:** Widget (WidgetKit) đọc trạng thái tóm tắt (đang chạy/đã dừng/nhịp lịch) mà app ghi vào `UserDefaults(suiteName:)` dùng chung.
**Vì sao cần:** Widget extension chạy trong tiến trình riêng; App Group là cơ chế chính thức để chia sẻ dữ liệu nhỏ giữa app và extension.
**Khả năng cấp:** App Groups là capability **tiêu chuẩn**, tự bật trong Apple Developer portal; KHÔNG cần Apple xét duyệt riêng. Cần cấu hình cho CẢ hai target (Moc + MocWidget) và thêm vào Entitlements tương ứng.
**Khi chưa cấu hình:** `MocShared` tự lùi về `UserDefaults.standard`; widget vẫn chạy nhưng hiển thị "chưa cấu hình" — không crash.

## C. Info.plist usage descriptions (mục 2–5) — KHÔNG phải entitlement
Các quyền sau chỉ cần chuỗi mô tả trong Info.plist + người dùng đồng ý; **không cần Apple phê duyệt**:
| Khoá | Chức năng | Chuỗi (đã có trong `project.yml`) |
|---|---|---|
| `NSPhotoLibraryUsageDescription` | Đọc ảnh để OCR/dò mẫu | "XtouchPR đọc ảnh bạn chọn để nhận dạng (OCR) và dò ảnh mẫu." |
| `NSPhotoLibraryAddUsageDescription` | Lưu ảnh kết quả | "XtouchPR thêm bản sao ảnh vào album khi bạn chọn lưu." |
| `NSCameraUsageDescription` | Đèn pin (torch) | "XtouchPR sử dụng đèn flash của camera khi bạn bật đèn pin bằng script." |
| `NSLocalNetworkUsageDescription` | Điều khiển XXTouch LAN + Web Control | "XtouchPR kết nối tới XXTouch trong mạng nội bộ để điều khiển script từ xa." |

## D. Info.plist background modes (mục 6) — KHÔNG phải entitlement
`UIBackgroundModes = [fetch, processing]` + `BGTaskSchedulerPermittedIdentifiers = [com.xtouchpr.XXTExplorer.refresh]`. Dùng `BGTaskScheduler` công khai; hệ thống tự lập lịch. Không cần quyền đặc biệt.

## E. Không xin — các chức năng không có đường cấp quyền chính thức (mục 10 + nhóm PP)
Chụp màn hình app khác, quit/launch/kill app khác, đọc UDID/serial, liệt kê tiến trình, theo dõi chạm toàn máy... **không có API công khai / không có cơ chế cấp quyền**. Chúng tôi KHÔNG xin các quyền này và KHÔNG khẳng định Apple cấp. 17 API thuộc nhóm này được ghi rõ giới hạn tại [10-PLATFORM-LIMITATIONS.md](10-PLATFORM-LIMITATIONS.md) và `docs/PLATFORM-PRIVATE-AUDIT.md`.

## Tóm tắt cho Apple
XtouchPR là công cụ tự động hoá do người dùng tự viết kịch bản, chạy trên thiết bị của chính họ, **không thu thập/không theo dõi dữ liệu** (xem [12-PRIVACY-MANIFEST.md](12-PRIVACY-MANIFEST.md)). Quyền duy nhất cần Apple cân nhắc đặc biệt là entitlement HID riêng tư (mục A); mọi quyền khác là tiêu chuẩn hoặc do người dùng cấp. Chủ dự án chịu trách nhiệm hồ sơ & cấu hình.
