# XtouchPR · Cấu hình build iOS

Đọc project.yml và các script tại worktree. Không chạy XcodeGen, Xcode hay đóng gói. Không có lỗi chắc chắn cần sửa trong project.yml nên giữ nguyên.

| Hạng mục | Kết quả tĩnh |
|---|---|
| App | Target và scheme Moc. CFBundleDisplayName và PRODUCT_NAME đều là XtouchPR. Dự kiến XtouchPR.app/XtouchPR theo mặc định executable, trùng kiểm tra trong .github/workflows/build-tipa.yml:55–64. Bundle ID com.xtouchpr.XXTExplorer. |
| Widget | MocWidget, com.xtouchpr.XXTExplorer.widget, tên hiển thị XtouchPR cả trong plist và configurationDisplayName. NSExtensionPointIdentifier com.apple.widgetkit-extension. Giữ tên sản phẩm extension riêng. |
| Phiên bản | Cả hai iOS 15.0, Swift 5.0, MARKETING_VERSION 0.3. Widget đặt CURRENT_PROJECT_VERSION 1. App không đặt tường minh. Kiểm CFBundleVersion và CFBundleShortVersionString thực tế của cả hai sau sinh plist trước khi quyết định đồng bộ. |
| Info | XcodeGen dùng info.properties → Generated/Info.plist và Generated/MocWidget-Info.plist. App có UILaunchScreen, một scene, vi/en/zh-Hans, developmentLanguage vi, MocServerURL lấy từ biến build. |
| Nền | App khai fetch và processing, cho phép com.xtouchpr.XXTExplorer.refresh khớp BackgroundScheduler.swift. Chỉ thấy BGAppRefreshTaskRequest tại dòng 82,96. Xác minh nhu cầu processing trước khi bỏ. |
| Riêng tư | NSCameraUsageDescription cho đèn pin, NSPhotoLibraryAddUsageDescription cho lưu, NSPhotoLibraryUsageDescription cho đọc, NSLocalNetworkUsageDescription cho XXTouch. Rà lại mô tả LAN để bao quát WebControl nhận kết nối. ATS NSAllowsLocalNetworking bật. Widget không khai các mô tả này. |
| Liên kết | App lấy iOS, Lua, Shared, bridging header iOS/Bridge.h, header search Lua, ZIPFoundation ghim revision và target MocWidget. Widget lấy MocWidget, Shared. Không có danh sách SDK link thủ công. Swift import SwiftUI, UIKit, Vision, Photos/PhotosUI, ImageIO, CoreGraphics, AudioToolbox, AVFoundation, Network, Security, BackgroundTasks và WidgetKit ở extension. Kiểm autolink và ký hiệu C/C++ bằng log linker trên macOS. Không khai opencv2.xcframework nên dự kiến dùng stub. |
| Ký | App trỏ Entitlements.plist có khóa HID riêng tư. Widget chưa đặt CODE_SIGN_ENTITLEMENTS. Không thấy App Group trong entitlement app. Khai trong source không chứng minh quyền đã cấp. |

## Dấu vết tên cũ

Quét file văn bản được Git theo dõi toàn repo bằng `git grep -inIE 'mộc|moc|XXTExplorer|vn\.example|group\.|\.sqlite'`. Phân loại theo tác động, không thay hàng loạt.

- **Sai đường dẫn thực thi** — simulator.sh:16,26 vẫn cài và đọc plist ở Moc.app. Đề xuất đổi cả hai sang XtouchPR.app. README.md:78,81 còn ví dụ vn.example.mocdemo trái với package.sh:5 và Payload/Moc.app, Moc.ipa.
- **Hiển thị** — Moc.swift:196 fallback Mộc, :215 Kích hoạt Mộc, RemoteControl.swift:130 câu có Moc, cả ba Localizable.strings:34,100, AutomationPanel.swift:15 toast Moc automation. Đổi sang XtouchPR cùng khóa dịch khi được sửa UI. Bridge.c:51,74 và AutoBridge.c:2680 dùng tên chunk Moc/MocAuto có thể xuất hiện trong lỗi Lua.
- **Ngoài app** — admin.html:2,7 còn Mộc/MỘC, server.py:62 realm Moc. Không sửa License Server. Tài liệu có Moc.app gồm docs/ARCHITECTURE.md, BINARY-ARCHITECTURE.md, BUILD-READINESS.md, BUILD-RELEASE.md, FEATURE-PARITY-AUDIT.md và PROCESS-ARCHITECTURE.md. XXTExplorer.app trong bảng đối chiếu là sản phẩm tham chiếu.
- **Giữ** — Moc.xcodeproj, scheme/target Moc, MocWidget và kind, MocApp, hàng đợi vn.moc.*, MocServerURL, X-Moc, biến MOC_*, tên test và vn.example.MocUITests trong verify-moc.yml. XXTExplorer trong ID app, widget và .refresh là định danh hiện hành. Không thấy ID app cũ thay thế ID chính trong project.yml.
- **Cần kế hoạch migration nếu đổi** — Shared/MocShared.swift group.com.xtouchpr.XXTExplorer và moc.status.v1, Scheduler.swift schedulerBackground, schedulerEligibleUntil và thư mục Moc, Keychain MocLicense và MocWebControl, server.py MOC_DB mặc định moc.sqlite. Giữ nguyên toàn bộ.

Các lỗi đường dẫn và chuỗi hiển thị nằm ngoài phạm vi vá project.yml.
