# 11 — Permission File Map / Bảng file cấu hình quyền (đường dẫn thực tế)

> **Dành cho CHỦ DỰ ÁN** chỉnh SAU khi Apple cấp quyền. AI KHÔNG tự sửa các file này (nhất là `Entitlements.plist`). Đường dẫn tính từ gốc project `Moc/`.

## A. Các file cấu hình/ký trong project (trạng thái hiện tại)
| File | Đường dẫn thực tế | Có sẵn? | Vai trò |
|---|---|---|---|
| App entitlements | `Entitlements.plist` | ✅ có | Entitlement app chính (TrollStore ad-hoc). Hiện: `com.apple.private.hid.client.event-dispatch`, `...service-protected`. |
| Widget/Extension entitlements | `MocWidget/Entitlements.plist` | ❌ chưa | App Group cho widget (chủ dự án tạo). |
| Cấu hình project | `project.yml` | ✅ có | Sinh Xcode project + Info.plist. Khoá `CODE_SIGN_ENTITLEMENTS: Entitlements.plist` (dòng ~45). |
| Info.plist (app) | `Generated/Info.plist` | ⚙️ sinh tự động | Do `xcodegen` tạo từ `project.yml → targets.Moc.info.properties`. **Sửa qua project.yml, KHÔNG sửa trực tiếp.** |
| Info.plist (widget) | `Generated/MocWidget-Info.plist` | ⚙️ sinh tự động | Từ `project.yml → targets.MocWidget.info`. |
| OpenCV framework | `Frameworks/opencv2.xcframework` | ❌ chưa | Chủ dự án build bằng `scripts/build-opencv-xcframework.sh`. |

## B. Cần chỉnh gì, ở đâu, sau khi Apple cấp quyền
| Quyền Apple cấp | File cần sửa (đường dẫn thực tế) | Thay đổi cụ thể | Target |
|---|---|---|---|
| **HID chạm/phím** (`touch.*`,`key.*`) | `Entitlements.plist` | Đã có `com.apple.private.hid.client.event-dispatch` + `...service-protected`. Nếu Apple cấp key khác → thêm key chính thức. | Moc (app) |
| **Chụp toàn màn hình** (`screen.image/snapshot/color`) | `Entitlements.plist` | Thêm key entitlement chụp màn hình Apple cấp (tên chính thức theo Apple — hiện CHƯA xác minh; từng cân nhắc `com.apple.QuartzCore.secure-mode` nhưng đã bỏ vì gây P0 crash — xem `docs/CRASH-P0.md`). | Moc (app) |
| **App Group** (widget đọc trạng thái) | `MocWidget/Entitlements.plist` (tạo mới) + `Entitlements.plist` | Thêm `com.apple.security.application-groups` = `[group.com.xtouchpr.XXTExplorer]` cho CẢ app lẫn widget. | Moc + MocWidget |
| Khai báo App Group vào build | `project.yml` | Target MocWidget: bỏ chú thích dòng ~67, đặt `CODE_SIGN_ENTITLEMENTS: MocWidget/Entitlements.plist`. | — |
| **OpenCV** (không cần quyền Apple) | `project.yml` + `Frameworks/opencv2.xcframework` | Ghép YAML trong `docs/OPENCV-BUILD-CONFIG.md` (dependencies framework + search paths + libc++). | Moc |
| Usage strings (Local Network/Photos) | `project.yml` (đã có) | `NSLocalNetworkUsageDescription`, `NSPhotoLibraryAddUsageDescription`… đã khai ở `targets.Moc.info.properties`. | Moc |

## C. Ký & Provisioning (chủ dự án)
| Việc | Nơi cấu hình |
|---|---|
| TrollStore ad-hoc | `ldid -S Entitlements.plist` trên binary, đóng gói `.tipa` (sau lệnh **DUYỆT BUILD TIPA**). |
| App Store / TestFlight | Signing & Capabilities trong Xcode + Provisioning Profile (cần Team ID). Nhóm entitlement riêng tư (HID/capture) KHÔNG dùng được đường này. |
| Bundle ID | `project.yml → PRODUCT_BUNDLE_IDENTIFIER: com.xtouchpr.XXTExplorer` (app) / `.widget` (widget). |

## D. Nguyên tắc
- KHÔNG vô hiệu hoá sandbox / bỏ `platform-application` / `no-sandbox` (đã gỡ vì gây crash P0).
- AI KHÔNG sửa B/C ở trên — chỉ liệt kê. Chủ dự án thực hiện khi có quyền + lệnh build.
