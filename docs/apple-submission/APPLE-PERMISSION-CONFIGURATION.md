# APPLE-PERMISSION-CONFIGURATION — bản đồ file khai báo quyền

> XtouchPR · HEAD `b872ef7` · 2026-12-20. Đường dẫn THỰC TẾ trên máy Ubuntu + trong repository.
> Phân biệt **[SRC]** file nguồn (chủ dự án chỉnh khi cấu hình quyền) và **[GEN]** file tự sinh khi build (KHÔNG commit, KHÔNG sửa tay).
> **Claude/Codex KHÔNG thay đổi các quyền hiện tại.** Tài liệu này chỉ chỉ chỗ để chủ dự án cấu hình SAU khi Apple phê duyệt.

Repo root (Ubuntu): `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc`

## Bảng file

| Hạng mục | Loại | Đường dẫn repo | Đường dẫn tuyệt đối (Ubuntu) | Vai trò / ghi chú |
|---|---|---|---|---|
| Entitlements (app) | **[SRC]** | `Entitlements.plist` | `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/Entitlements.plist` | 2 private HID entitlement hiện có. CHỦ DỰ ÁN sửa khi ký. Claude/Codex KHÔNG đụng. |
| XcodeGen spec chính | **[SRC]** | `project.yml` | `.../Moc/project.yml` | Chứa Info.plist properties, settings build, `CODE_SIGN_ENTITLEMENTS: Entitlements.plist`, chỗ cắm signing. |
| XcodeGen overlay native | **[SRC]** | `project.native.yml` | `.../Moc/project.native.yml` | Thêm `Frameworks/opencv2.xcframework`. Dùng cho bản native. |
| Info.plist (app) | **[GEN]** | `Generated/Info.plist` | `.../Moc/Generated/Info.plist` | Tự sinh từ `project.yml → targets.Moc.info.properties` khi `xcodegen`. CHƯA tồn tại trên Ubuntu (chưa build). |
| Info.plist (widget) | **[GEN]** | `Generated/MocWidget-Info.plist` | `.../Moc/Generated/MocWidget-Info.plist` | Tự sinh từ `targets.MocWidget.info`. |
| Entitlements (widget) | **[SRC, CHƯA CÓ]** | *(chưa tạo)* | — | `project.yml → MocWidget` để `CODE_SIGN_ENTITLEMENTS` **comment**. CHỦ DỰ ÁN tạo sau khi bật App Group. |
| Privacy manifest (app) | **[SRC]** | `Resources/PrivacyInfo.xcprivacy` | `.../Moc/Resources/PrivacyInfo.xcprivacy` | UserDefaults/FileTimestamp/SystemBootTime reasons; no-collection; no-tracking. |
| Privacy manifest (widget) | **[SRC]** | `Resources/Widget/PrivacyInfo.xcprivacy` | `.../Moc/Resources/Widget/PrivacyInfo.xcprivacy` | UserDefaults reason. |
| Build configuration | **[SRC]** | `project.yml → targets.Moc.settings` + `schemes` | `.../Moc/project.yml` | SWIFT_VERSION, bundle id, deployment target, HEADER/LDFLAGS, minizip flags... |
| Signing configuration | **[SRC, CHƯA CẤU HÌNH]** | `project.yml → settings` | `.../Moc/project.yml` | HIỆN chưa đặt `DEVELOPMENT_TEAM`/`CODE_SIGN_IDENTITY`/`CODE_SIGN_STYLE`. CHỦ DỰ ÁN thêm trên macOS. |
| Provisioning profile | **[SRC, NGOÀI REPO]** | *(không trong repo)* | — | Chủ dự án tạo/cài trên macOS theo App ID + capability đã cấp. |

## Mỗi quyền được cấu hình ở đâu (SAU khi Apple phê duyệt)

| Quyền | File cần sửa (chủ dự án) | Hành động |
|---|---|---|
| HID private entitlement | `Entitlements.plist` | Giữ/khôi phục khoá HID; đảm bảo `CODE_SIGN_ENTITLEMENTS: Entitlements.plist` (đã có trong `project.yml`). |
| App Group | `Entitlements.plist` (app) + Entitlements widget (tạo mới) + App ID capability (portal) | Thêm `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` cho CẢ hai target; bỏ comment `CODE_SIGN_ENTITLEMENTS` ở MocWidget. |
| Usage descriptions (Photo/Camera/LocalNetwork) | `project.yml → info.properties` | Đã khai báo; không cần sửa khi cấp. |
| Background modes | `project.yml → info.properties` | Đã khai báo (`UIBackgroundModes`, `BGTaskSchedulerPermittedIdentifiers`). |
| Signing/provisioning | `project.yml → settings` + portal | Đặt team/identity/profile trên macOS. |

## License Server (cấu hình phía chủ dự án)
| Mục cần cấu hình | Nơi | Hành động |
|---|---|---|
| `MocServerURL` | `project.yml → info.properties` (Info.plist) | Đặt `https://xtouchpr.purysever.com/api/v1/license`. Không đặt = app mở khóa không cần mã (theo thiết kế). |
| Secrets máy chủ | `license-server/.env` (ngoài repo) | `APP_SECRET` (≥32B ngẫu nhiên), `DATABASE_URL`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`; `chmod 600`. |
| DNS + TLS | Nhà cung cấp domain + certbot | Trỏ `xtouchpr.purysever.com`; cấp cert. **Claude/Codex không đổi DNS.** |
| PostgreSQL | Host Ubuntu | Tạo DB/user; `migrate` + `seed`; đổi mật khẩu admin mặc định. |

> License Server **không cần entitlement Apple**. Chỉ dùng HTTPS Internet chuẩn. Chi tiết: [21–27] và `docs/UBUNTU-DEPLOYMENT.md`.

## Lưu ý
- Trên Ubuntu KHÔNG có `Generated/`, `opencv2.xcframework`, provisioning profile — tất cả tạo trên macOS khi build. `release-validate.sh` kiểm tính nhất quán của `project.yml`/`project.native.yml`/privacy manifest mà không cần build.
- Quy trình cấu hình đầy đủ sau phê duyệt: [20-POST-APPROVAL-PROCEDURE.md](20-POST-APPROVAL-PROCEDURE.md).
