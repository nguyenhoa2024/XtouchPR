# 03 — Entitlement Requirements / Danh mục entitlement

> **KHÔNG tự sửa `Entitlements.plist`.** File này chỉ *liệt kê* yêu cầu để chủ dự án khai báo khi ký. Tên entitlement riêng tư nêu dưới đây là theo tài liệu cộng đồng/phân tích tĩnh và **chưa được Apple xác nhận chính thức**.

## Bảng entitlement
| # | Tính năng | Entitlement (nếu đã xác minh tên) | Target | File khai báo | Trạng thái chính thức Apple |
|---|---|---|---|---|---|
| E1 | Bơm HID chạm/phím (`touch.*`, `key.*`) | `com.apple.private.hid.client.event-dispatch (+ com.apple.private.hid.client.service-protected)` *(cộng đồng, chưa Apple xác nhận)* | App chính (XtouchPR.app) | `Entitlements.plist` (chủ dự án) | **Riêng tư** — thường không cấp cho app App Store thường; dùng qua ad-hoc/TrollStore |
| E2 | Chụp toàn màn hình (`screen.snapshot/color` ngoài view) | *(chưa xác minh tên; liên quan IOSurface/CADisplay riêng tư)* | App chính | `Entitlements.plist` | **Riêng tư** — công khai chỉ ReplayKit (chụp nội dung app / broadcast do người dùng khởi tạo) |
| E3 | Khởi chạy/kết thúc app khác (`app.run/kill/…`) | *(FBSOpenApplicationService / SBSLaunchApplication — riêng tư)* | App chính | `Entitlements.plist` | **Riêng tư** — công khai chỉ `UIApplication.open(url)` |
| E4 | Định danh phần cứng (`serial/udid/mac`) | *(MGCopyAnswer / lockdownd — riêng tư)* | App chính | — | **Riêng tư** — công khai chỉ `identifierForVendor` |
| E5 | Widget | `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` | Moc + MocWidget | Chưa khai báo | Chủ dự án cấu hình cả hai profile |

## Khai báo Info.plist (KHÔNG phải entitlement — chỉ usage string)
| # | Tính năng | Khoá Info.plist | Bắt buộc khi |
|---|---|---|---|
| I1 | Web Control LAN | `NSLocalNetworkUsageDescription` (không khai báo Bonjour) | Bật server cục bộ |
| I2 | Lưu ảnh vào thư viện (nếu dùng) | `NSPhotoLibraryAddUsageDescription` | `image` lưu vào Photos |
| I3 | Đèn pin | `NSCameraUsageDescription` | device.flash |
| I4 | Đọc ảnh | `NSPhotoLibraryUsageDescription` | Đọc thư viện |

## Nguyên tắc
- Mọi tính năng ở E1–E4 **mặc định tắt** qua lớp `Capability` (xem `05-TECHNICAL-ARCHITECTURE.md`); nếu entitlement vắng, API trả lỗi `capability_unavailable` thay vì crash.
- Phần A (file/lua/json/image/http/clipboard/dialog/device-public/app-public) **không cần** E1–E4 và đã hoạt động bằng API công khai.
