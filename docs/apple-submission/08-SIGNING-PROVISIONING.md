# 08 — Signing & Provisioning / Ký & cấp phép

> **Chủ dự án xử lý toàn bộ ký, provisioning, License Server.** AI KHÔNG sửa `Entitlements.plist`, KHÔNG build TIPA cho tới khi có lệnh "DUYỆT BUILD TIPA".

## Hai đường phân phối
| Đường | Ký | Entitlement riêng tư (HID/capture) | Qua xét duyệt Apple |
|---|---|---|---|
| **App Store / TestFlight** | Apple-issued cert + provisioning profile | **Không khả dụng** (entitlement riêng tư không cấp) | Có — App Review |
| **Ad-hoc / TrollStore** (`.tipa`) | ldid ký ad-hoc + `Entitlements.plist` tuỳ biến | Khả dụng (HID E1 hoạt động) | Không qua App Review |

- Tính năng nhóm A (file/lua/json/image/http/clipboard/dialog/device-public) chạy ở **cả hai** đường.
- Tính năng nhóm B (touch/key HID, chụp toàn màn hình) chỉ chạy ở đường **ad-hoc/TrollStore** với entitlement tương ứng, trừ khi Apple cấp riêng (chưa có xác nhận).

## Checklist ký (chủ dự án thực hiện trên macOS)
1. `xcodegen generate` từ `project.yml`.
2. Build `.app` (Xcode / `xcodebuild`).
3. Với TrollStore: ghi `Entitlements.plist` (E1…) → `ldid -S<Entitlements.plist>` ký ad-hoc → đóng gói `Payload/ → XtouchPR.tipa`.
4. Với App Store: cấu hình provisioning profile; **loại bỏ** API/entitlement riêng tư (nhóm B/PP tắt qua capability layer).

## Bundle
- **Bundle ID:** `com.xtouchpr.XXTExplorer` · **App name:** XtouchPR · **File:** `XtouchPR.tipa`.
- Không nhúng khoá/chứng chỉ/thông tin đăng nhập của bản gốc.

## Ghi chú về giấy phép thư viện
- **Lua 5.3:** giấy phép MIT — tương thích phân phối.
- **OpenCV:** cần đối chiếu file `LICENSE` của phiên bản được build (OpenCV 4.5.0+ công bố Apache 2.0; bản cũ hơn BSD 3-Clause). Chủ dự án xác minh & kèm thông báo giấy phép (NOTICE) khi phân phối. Xem `docs/OPENCV-INTEGRATION.md §License`.
