# CAPABILITY-CHECKLIST — XtouchPR (cấu hình build cho Capability)

> Ngày 2026-12-19. Danh sách Capability/khoá cần cho build, phân loại theo cơ chế cấp.
> **Claude KHÔNG sửa Entitlements.plist** — đánh dấu ô cần chủ dự án.

## 1. Phân loại 5 nhóm (mục V–VI)
| Nhóm | Nghĩa | Mục trong dự án |
|---|---|---|
| **DEFAULT SUPPORTED** | dùng được không cần entitlement đặc biệt | file.*, json, utils, color, image, string; device/app/dialog/clipboard (API công khai); sys |
| **CAPABILITY REQUIRED** | bật trong Signing & Capabilities (tự phục vụ, không cần Apple duyệt) | App Groups; Background Modes (fetch/processing) |
| **USER AUTHORIZATION REQUIRED** | người dùng bấm đồng ý lúc chạy | Photo Library; Local Network |
| **APPLE APPROVAL REQUIRED** | cần form/đăng ký đặc biệt với Apple | **KHÔNG CÓ** mục nào trong phạm vi hiện tại |
| **NOT PUBLICLY SUPPORTED** | không có kênh đăng ký chính thức | 2 entitlement HID riêng tư; no-sandbox/framebuffer (chỉ TrollStore) |

## 2. Checklist cấu hình build
| # | Hạng mục | Trạng thái | Ai | Ghi chú |
|---|---|---|---|---|
| 1 | `deploymentTarget` 16.0 (app+widget) | ✅ đã đặt | — | iOS 15 chưa hỗ trợ (BUILD-READINESS §4) |
| 2 | `PRODUCT_BUNDLE_IDENTIFIER` app `com.xtouchpr.XXTExplorer` | ✅ | — | |
| 3 | Widget bundle id `.widget` (prefix bởi app id) | ✅ | — | hợp lệ app-extension |
| 4 | Info.plist: UIBackgroundModes [fetch,processing] | ✅ đã khai | — | CAPABILITY (runtime cấp) |
| 5 | Info.plist: BGTaskSchedulerPermittedIdentifiers | ✅ khớp `identifier` | — | |
| 6 | Privacy strings (Photo/LocalNetwork/ATS) | ✅ có (đã đổi "Mộc"→"XtouchPR" 2026-12-19) | — | |
| 7 | **App Groups** `group.com.xtouchpr.XXTExplorer` ở app | ☐ **CHƯA** | 👤 chủ dự án | thêm vào Entitlements.plist |
| 8 | **App Groups** cùng group ở MocWidget | ☐ **CHƯA** | 👤 chủ dự án | tạo `MocWidget.entitlements` |
| 9 | Entitlement HID (event-dispatch/service-protected) | ✅ khai (app) | — | chỉ dùng qua ldid+TrollStore |
| 10 | **AppIcon / asset catalog** | ☐ **CHƯA** | 👤 chủ dự án | nếu không, icon trống |
| 11 | Code signing: chọn đường (ldid TrollStore vs Apple) | ☐ quyết định | 👤 chủ dự án | HID chỉ sống qua ldid |
| 12 | Tên tệp xuất `XtouchPR.tipa` | ✅ (local) | 👤 cập nhật workflow GitHub (còn tên Moc) | nhỏ |
| 13 | TEAM_ID + provisioning (nếu build .ipa) | ☐ | 👤 chủ dự án | không cần cho ldid |
| 14 | Chạy build trên macOS/CI (`build-tipa.yml`) | ☐ | 👤 chủ dự án | Linux không build được |

## 3. Kiểm tra trạng thái quyền trước khi dùng (đã có trong source)
- App Group: `MocShared.appGroupAvailable` dùng `FileManager.containerURL(...)` → chưa cấp thì lùi `.standard`, widget hiện "chưa cấu hình" (không crash).
- BGTask: `BackgroundScheduler.register()` chỉ đăng ký nếu ID có trong Info.plist; `unavailableReason` báo lý do.
- HID/capture: nếu entitlement vắng, host hook trả lỗi mềm về Lua (không crash). Xem KNOWN-LIMITATIONS.md.

## 4. Kết luận
**Không có hạng mục nào cần Apple phê duyệt đặc biệt.** Việc còn lại để build là tự phục vụ (App Groups,
Background Modes) + tài sản (icon) + chọn đường ký — đều thuộc chủ dự án. Các quyền HID/framebuffer **không có
kênh xin Apple**; chúng thuộc cơ chế TrollStore, không đưa vào danh sách "xin cấp" (xem APPLE-PERMISSION-REQUEST.md).
