# XtouchPR — Yêu cầu quyền Apple (VI)

> Bundle ID **com.xtouchpr.XXTExplorer** · App HEAD `ed92253`. Tài liệu xin entitlement/làm rõ quyền. Bảng đầy đủ kèm source: `04-APPLE-ENTITLEMENT-MATRIX.md` + `docs/apple-submission/03-ENTITLEMENT-REQUIREMENTS.md`. **KHÔNG khẳng định Apple sẽ cấp quyền private.**

## 1. Entitlement cần Apple xem xét
**HID event dispatch** — `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected`
- Mục đích: lõi automation (bơm chạm/vuốt/phím) — tính năng định danh của app.
- Source: `iOS/HID.c`, host hook `iOS/AutoBridge.c`; Target: Moc; Cấu hình: `Entitlements.plist` (có, tối thiểu).
- Cơ chế Apple: đây là entitlement PRIVATE. **Không có đường cấp chính thức cho app App Store thường**; chỉ hiệu lực khi ký qua TrollStore/ldid hoặc thỏa thuận riêng với Apple. Xin Apple hướng dẫn; không khẳng định được cấp.
- Khi thiếu: host hook trả lỗi gọn; app + Lua engine KHÔNG crash.
- Tài liệu Apple: không công khai (private IOKit/IOHIDEvent).

## 2. Capability (tự bật, không cần Apple xét)
**App Groups** — `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer`
- Mục đích: widget đọc trạng thái chung. Source: `Shared/MocShared.swift`, `MocWidget/`. Target: Moc + MocWidget.
- Cơ chế: nhà phát triển tự bật trong portal cho cả 2 target; không Apple xét. Chủ dự án thêm vào `Entitlements.plist` của cả 2 target. Tài liệu: Apple "Configuring App Groups".
- Khi thiếu: `MocShared` lùi `.standard`; widget "chưa cấu hình"; không crash.

## 3. Quyền người dùng cấp (usage description; không cần Apple xét)
| Quyền | Sử dụng | Source | Cấu hình |
|---|---|---|---|
| Thư viện ảnh (đọc) | OCR / dò mẫu trên ảnh đã chọn | `ImageLab.swift`, `Studio.swift` | `NSPhotoLibraryUsageDescription` |
| Thư viện ảnh (thêm) | Lưu ảnh kết quả | `ImageLab.swift` | `NSPhotoLibraryAddUsageDescription` |
| Camera | Đèn pin qua script | `Device.swift` | `NSCameraUsageDescription` |
| Local Network | Điều khiển XXTouch LAN + Web Control | `XXTouchClient.swift`, `WebControl.swift`, `HttpHost.swift` | `NSLocalNetworkUsageDescription` + `NSAllowsLocalNetworking` |
Mỗi mục: user từ chối → báo lỗi gọn; không crash.

## 4. API công khai (không cần entitlement)
BGTaskScheduler (khóa Info.plist), Vision OCR, UIPasteboard.

## 5. Không có cơ chế chính thức (ghi giới hạn)
Chụp màn hình app khác / toàn hệ thống: không có API công khai; entitlement private liên quan đã gỡ để tránh crash khởi chạy. Source giữ nguyên; tính năng trả lỗi.

## 6. Ghi chú
Hồ sơ xin quyền/entitlement và App Store Review là HAI quy trình riêng. Bộ này chỉ phục vụ xin quyền.
