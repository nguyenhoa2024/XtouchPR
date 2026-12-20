# 04 — APPLE ENTITLEMENT MATRIX

> Bảng quyền đầy đủ (đã đối chiếu SOURCE: `Entitlements.plist`, `project.yml`). Chi tiết từng cột: `docs/apple-submission/03-ENTITLEMENT-REQUIREMENTS.md` + `04-ENTITLEMENT-JUSTIFICATION.md`.
> Phân loại: **[USER]** người dùng cấp · **[CAP]** capability tự bật trong Developer portal · **[APPROVE]** cần Apple phê duyệt riêng · **[NONE]** không có cơ chế chính thức.
> **Không khẳng định Apple sẽ cấp quyền private.** Hồ sơ xin quyền ≠ App Store Review.

| Quyền / Capability | Loại | Chức năng | Source file | Target | File cấu hình | Cơ chế Apple | Khi CHƯA cấp |
|---|---|---|---|---|---|---|---|
| `com.apple.private.hid.client.event-dispatch` | **[APPROVE]/[NONE]** | Bơm chạm/phím (lõi automation) | `iOS/HID.c`, `AutoBridge.c` | Moc | `Entitlements.plist` ✓(có) | Private — **không cấp cho App Store thường**; chỉ qua TrollStore/ldid hoặc thỏa thuận riêng | Host hook trả lỗi; app+engine KHÔNG crash |
| `com.apple.private.hid.client.service-protected` | **[APPROVE]/[NONE]** | (kèm trên) | như trên | Moc | `Entitlements.plist` ✓(có) | như trên | như trên |
| `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` | **[CAP]** | Widget đọc trạng thái chung | `Shared/MocShared.swift`, `MocWidget/` | Moc + MocWidget | `Entitlements.plist` ✗(**chủ dự án thêm**) | App Groups tự bật trong portal (không Apple xét riêng) | `MocShared` lùi `.standard`; widget "chưa cấu hình"; không crash |
| `NSPhotoLibraryUsageDescription` | **[USER]** | Đọc ảnh để OCR/dò mẫu | `ImageLab.swift`, `Studio.swift` | Moc | `project.yml`→Info.plist ✓ | User cấp trong Settings | Không đọc ảnh; báo lỗi gọn |
| `NSPhotoLibraryAddUsageDescription` | **[USER]** | Lưu ảnh vào album | `ImageLab.swift` | Moc | `project.yml` ✓ | User cấp | Không lưu; báo lỗi |
| `NSCameraUsageDescription` | **[USER]** | Đèn pin (torch) | `Device.swift` | Moc | `project.yml` ✓ | User cấp | Torch no-op |
| `NSLocalNetworkUsageDescription` + `NSAllowsLocalNetworking` | **[USER]** | Điều khiển XXTouch LAN + Web Control | `XXTouchClient.swift`, `WebControl.swift`, `HttpHost.swift` | Moc | `project.yml` ✓ | User cấp Local Network | Không kết nối LAN; báo lỗi |
| `UIBackgroundModes [fetch,processing]` + `BGTaskSchedulerPermittedIdentifiers` | **[PUB]** (Info.plist) | Scheduler chạy nền | `Scheduler.swift`, `BackgroundScheduler.swift` | Moc | `project.yml` ✓ | Không entitlement; hệ thống lập lịch | Task chỉ chạy foreground |
| Chụp màn hình **app khác** | **[NONE]** | (hoãn) | `Automation.swift` (source giữ) | Moc | — (entitlement đã gỡ ở P0) | Không có đường chính thức | Trả lỗi; không crash |

## Tóm tắt cho Apple
- Chỉ **HID** cần Apple xem xét private entitlement (không chắc chắn được cấp — nêu rõ giới hạn + phương án: app vẫn chạy, automation không bơm input khi thiếu quyền).
- **App Group**: capability thường, chủ dự án tự bật.
- Usage descriptions: người dùng cấp, không cần Apple.
- Chụp màn hình app khác: **không có đường chính thức** → ghi giới hạn, không bịa.
