# ENTITLEMENT-MATRIX — XtouchPR (Code Signing & quyền theo target)

> Bảng hiện hành, đã đối chiếu với tệp quyền và gói đã đóng: `docs/PERMISSIONS-0.50.md`. Tệp này giữ lại làm lịch sử, nhiều dòng không còn đúng.

> Nguồn: `Entitlements.plist`, `project.yml` (khối `info.properties`). **Claude KHÔNG sửa
> `Entitlements.plist`** — bảng này chỉ MÔ TẢ hiện trạng + chỉ ra việc chủ dự án cần làm.
> Ngày: 2026-12-19. Phân biệt rõ: **ENTITLEMENT** (ký vào Mach-O) ≠ **khoá Info.plist** ≠ **quyền runtime**.

## 1. Code Signing theo target
| Target | `CODE_SIGN_ENTITLEMENTS` | Tệp entitlements | Cách ký dự kiến |
|---|---|---|---|
| **Moc** (app) | `Entitlements.plist` | ✅ có (2 khoá HID) | Apple `codesign` (ipa) **hoặc** `ldid -S` (tipa) |
| **MocWidget** (appex) | *(không đặt)* | ❌ **chưa có** | ad-hoc `ldid -S`; nếu chủ dự án đặt `MocWidget.entitlements` → ký theo tệp đó |

## 2. Entitlement đang khai báo (Entitlements.plist — app Moc)
| Key | Giá trị | Phân loại | Ghi chú |
|---|---|---|---|
| `com.apple.private.hid.client.event-dispatch` | true | 🟠 **MỚI KHAI BÁO · CHƯA XÁC MINH** | bơm sự kiện HID (chạm/phím). CHỈ hợp lệ qua **ldid + TrollStore**; Apple-sign sẽ loại. |
| `com.apple.private.hid.client.service-protected` | true | 🟠 **MỚI KHAI BÁO · CHƯA XÁC MINH** | đi kèm HID event-dispatch. |

> Đã **GỠ có chủ đích** (bản P0 a504c99, gây crash dưới TrollStore): `platform-application`,
> `com.apple.private.security.no-sandbox`, `com.apple.QuartzCore.secure-mode`. Ba khoá này phục vụ
> "chụp toàn màn hình app khác" — HOÃN, source giữ nguyên trong `Automation.swift`. Xem `docs/CRASH-P0.md`.

## 3. Entitlement CẦN nhưng CHƯA có (việc của CHỦ DỰ ÁN)
| Key | Target cần | Vì sao | Trạng thái |
|---|---|---|---|
| `com.apple.security.application-groups` = `[group.com.xtouchpr.XXTExplorer]` | **Moc + MocWidget** (cả hai) | Widget đọc `MocStatus` qua App Group | 🟠 **ĐÃ KHAI BÁO 2026-12-22 · CHƯA XÁC MINH** (`Entitlements.plist`, `MocWidget.entitlements`). Chữ ký không có quyền này thì `MocShared` lùi `.standard`, widget hiện "chưa cấu hình" (không crash) |
| `platform-application` / `no-sandbox` / `QuartzCore.secure-mode` | Moc | Chụp toàn màn hình app khác | ⛔ HOÃN (từng gây crash) |
| `com.apple.locationd.simulation` = `true` | Moc | `require('simulated_location')`: `CLSimulationManager` (CoreLocation) gửi vị trí giả cho `locationd`, và `locationd` chỉ nghe tiến trình có quyền này (`iOS/LocationSim.c`) | 🟠 **ĐÃ KHAI BÁO 2026-12-26** (chủ dự án duyệt thêm vào `Entitlements.plist`). Bản ký không có quyền này thì mọi lệnh vẫn trả `nil` + câu báo thiếu quyền, không giả thành công |

- **Keychain:** `WebControl`/`WebAuth` dùng Keychain mục MẶC ĐỊNH của app → **không cần**
  `keychain-access-groups` riêng. Chỉ cần nếu muốn chia sẻ secret giữa app và widget (hiện không).
- **BGTaskScheduler:** KHÔNG cần entitlement — chỉ cần khoá Info.plist (mục 4).

## 4. Khoá Info.plist (KHÔNG phải entitlement) — đã khai trong project.yml
| Key | Giá trị | Mục đích | Phân loại |
|---|---|---|---|
| `UIBackgroundModes` | `[fetch, processing]` | BGTaskScheduler chạy nền Scheduler | 🟡 khai báo; hệ thống cấp runtime |
| `BGTaskSchedulerPermittedIdentifiers` | `[com.xtouchpr.XXTExplorer.refresh]` | ID tác vụ nền (khớp `BackgroundScheduler.identifier`) | 🟡 khai báo |
| `NSPhotoLibraryUsageDescription` / `…AddUsageDescription` | (mô tả) | OCR/dò ảnh + lưu ảnh | 🟢 quyền runtime (người dùng bấm đồng ý) |
| `NSLocalNetworkUsageDescription` | (mô tả) | Điều khiển XXTouch LAN + Web Control | 🟢 quyền runtime |
| `NSAppTransportSecurity.NSAllowsArbitraryLoads` | true | Cho phép script gọi http:// (trong và ngoài mạng nội bộ) | 🟢 |

> ✅ Chất lượng (đã sửa 2026-12-19): 3 chuỗi `NS*UsageDescription` đã đổi từ "Mộc" sang **"XtouchPR"**.

## 5. Phân loại quyền (theo yêu cầu: đã cấp / mới khai / chưa xác minh)
| Nhóm | ✅ Đã cấp (hợp lệ qua store/TrollStore) | 🟠 Mới khai báo (chưa cấp/chưa bật) | 🔴 Chưa xác minh trên thiết bị |
|---|---|---|---|
| Quyền runtime công khai | Photo Library, Local Network (người dùng đồng ý) | — | hành vi thật chưa test (0 thiết bị) |
| Nền | — | UIBackgroundModes, BGTask identifiers | lịch nền thật chưa test |
| HID riêng tư | — | 2 entitlement HID (chỉ TrollStore) | **toàn bộ** — chưa cài TrollStore lần nào |
| App Group | — | **chưa thêm** (cần cho widget) | widget data-sharing chưa test |

**Kết luận quyền:** 0 entitlement/quyền nào được **xác minh trên thiết bị thật** (0 lần cài). Hai entitlement HID
mới khai báo chỉ khả dụng dưới TrollStore. App Group chưa khai → widget chạy ở chế độ degrade.
