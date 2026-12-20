# 05 — APPLE PERMISSION → FILE MAP

> Ánh xạ mỗi quyền → file cấu hình + source + target. Chi tiết: `docs/apple-submission/11-PERMISSION-FILE-MAP.md`, `APPLE-PERMISSION-CONFIGURATION.md`.

## File cấu hình (trạng thái thực tế trong repo)
- `Entitlements.plist` (app) — **hiện có**: 2 khóa HID private. **KHÔNG** có App Group (chủ dự án thêm). Claude KHÔNG sửa file này.
- `project.yml` → `info.properties` — usage descriptions + background modes + BGTask identifiers + `NSAllowsLocalNetworking`. Sinh ra `Generated/Info.plist` khi build (macOS).
- `Resources/PrivacyInfo.xcprivacy` (app) + `Resources/Widget/PrivacyInfo.xcprivacy` (widget) — **hiện có**.
- Widget entitlements — **chủ dự án thêm** khi cấu hình App Group.

## Ánh xạ
| Quyền | File cấu hình | Target | Source dùng |
|---|---|---|---|
| HID private ×2 | `Entitlements.plist` | Moc | `iOS/HID.c`, `iOS/AutoBridge.c` |
| App Group | `Entitlements.plist` (app+widget) *cần thêm* | Moc + MocWidget | `Shared/MocShared.swift`, `MocWidget/MocWidget.swift` |
| Photo (read/add) | `project.yml`→Info.plist | Moc | `iOS/ImageLab.swift`, `iOS/Studio.swift` |
| Camera (torch) | `project.yml`→Info.plist | Moc | `iOS/Device.swift` |
| Local Network | `project.yml`→Info.plist | Moc | `iOS/XXTouchClient.swift`, `iOS/WebControl.swift`, `iOS/HttpHost.swift` |
| Background (BGTask) | `project.yml`→Info.plist | Moc | `iOS/Scheduler.swift`, `iOS/BackgroundScheduler.swift` |
| Privacy manifest | `Resources/PrivacyInfo.xcprivacy` | Moc + MocWidget | — |

## Cần chỉnh SAU khi Apple cấp (chủ dự án)
- App Group được cấp → thêm `com.apple.security.application-groups` vào `Entitlements.plist` của **cả 2** target.
- HID được cấp (nếu có) → giữ nguyên; verify entitlement thực trên binary đã ký.
- Xem `12-POST-APPROVAL-PROCEDURE.md`.
