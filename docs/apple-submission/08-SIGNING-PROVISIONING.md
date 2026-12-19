# 08 — Signing & Provisioning / Ký & cấp phép

> **Chủ dự án xử lý toàn bộ ký, provisioning, License Server.** AI KHÔNG sửa `Entitlements.plist`, KHÔNG build TIPA cho tới khi có lệnh "DUYỆT BUILD TIPA".

## Hai đường phân phối
| Đường | Ký | Entitlement riêng tư (HID/capture) | Qua xét duyệt Apple |
|---|---|---|---|
| **App Store / TestFlight** | Apple-issued cert + provisioning profile | **Không khả dụng** (entitlement riêng tư không cấp) | Có — App Review |
| **Ad-hoc / TrollStore** (`.tipa`) | ldid ký ad-hoc + `Entitlements.plist` tuỳ biến | Chưa kiểm chứng trên thiết bị | Không qua App Review |

- Chưa xác minh runtime của hai đường. Không suy ra quyền HID từ chữ ký.

## Checklist ký (chủ dự án thực hiện trên macOS)
1. `xcodegen generate` từ `project.yml`.
2. Build `.app` (Xcode / `xcodebuild`).
3. Đường ldid riêng nằm ở `.github/workflows/build-tipa.yml:63-80` (app và extension). Chưa chạy.
4. Với App Store: cấu hình provisioning profile; **loại bỏ** API/entitlement riêng tư (nhóm B/PP tắt qua capability layer).

## Bundle
- **Bundle ID:** `com.xtouchpr.XXTExplorer` · **App name:** XtouchPR · **File:** `XtouchPR.tipa`.
- Không nhúng khoá/chứng chỉ/thông tin đăng nhập của bản gốc.

## Ghi chú về giấy phép thư viện
- **Lua 5.4:** giấy phép MIT — tương thích phân phối.
- **OpenCV:** cần đối chiếu file `LICENSE` của phiên bản được build (OpenCV 4.5.0+ công bố Apache 2.0; bản cũ hơn BSD 3-Clause). Chủ dự án xác minh & kèm thông báo giấy phép (NOTICE) khi phân phối. Xem `docs/OPENCV-INTEGRATION.md §License`.

## Đối chiếu package.sh
Xcode ký Release tự động theo TEAM_ID từ project.yml gốc. Script không loại HID, không gọi ldid, không export App Store. codesign chỉ xác minh. Script kiểm tra profile nhúng của app rồi đóng gói XtouchPR.ipa. Chủ dự án xác minh chứng chỉ, profile riêng cho app và widget, quyền được phép và App Group trên cả hai target trước khi phân phối.
