# BINARY-ARCHITECTURE — XtouchPR (dự kiến sau compile + link)

> Phân tích TĨNH từ `project.yml`, `package.sh`, `.github/workflows/build-tipa.yml` và source.
> **Chưa biên dịch trên máy này** (Linux không có Xcode) → mọi mô tả là **DỰ KIẾN theo cấu hình**,
> không phải kết quả đo từ Mach-O thật. Ngày: 2026-12-19.

## 1. Target & dependency (từ project.yml)
| Target | Loại | Nền tảng | Deployment | Nguồn | Phụ thuộc |
|---|---|---|---|---|---|
| **Moc** | `application` | iOS | **16.0** | `iOS/`, `Lua/`, `Shared/` | ZIPFoundation (SPM), target `MocWidget` |
| **MocWidget** | `app-extension` | iOS | **16.0** | `MocWidget/`, `Shared/` | — |

- **SPM:** `ZIPFoundation` ghim revision `e7048f0569…` (reproducible).
- **Lua 5.4.7:** 28 tệp `.c` trong `Lua/` biên dịch THẲNG vào binary app (không tách lib rời).
  `extras/` (7 tệp: linit, loadlib, ldblib, liolib, lmathlib/lcorolib/loslib bản cũ) **KHÔNG** nằm trong
  `sources` → không link. (math/coroutine/os bản dùng nằm ở `Lua/`, đã mở có kiểm soát.)
- **Shared/** (`MocShared.swift`) biên dịch vào **CẢ hai** executable.
- Bridging header `iOS/Bridge.h`; `HEADER_SEARCH_PATHS=$(SRCROOT)/Lua`.
- `ARCHS` không override → mặc định **arm64** (thiết bị iOS). Không arm64e.

## 2. Sơ đồ kiến trúc binary (dự kiến)
```
┌──────────────────────── Moc.app (app chính) ─────────────────────────┐
│ Mach-O:  Moc           arm64, PIE, dynamically linked                 │
│                                                                       │
│  [LINK TĨNH — gộp trong 1 executable]                                 │
│    • Swift app:  iOS/*.swift  + Shared/MocShared.swift                │
│    • C engine:   iOS/Bridge.c (sandbox text) + iOS/AutoBridge.c       │
│    • Lua 5.4.7:  Lua/*.c (28 tệp)                                     │
│    • ZIPFoundation (SPM, sản phẩm static)                             │
│                                                                       │
│  [LINK ĐỘNG — framework hệ thống, nằm trong iOS, KHÔNG nhúng]         │
│    Foundation · SwiftUI · UIKit · Combine · Vision · CoreGraphics     │
│    ImageIO · Network · Security · BackgroundTasks · Photos/PhotosUI   │
│    UniformTypeIdentifiers · libSystem(CommonCrypto) · libswift* (OS)  │
│                                                                       │
│  [NHÚNG]  PlugIns/MocWidget.appex                                     │
└───────────────────────────────────────────────────────────────────────┘
        │ nhúng
        ▼
┌──────────────── PlugIns/MocWidget.appex (extension) ─────────────────┐
│ Mach-O:  MocWidget     arm64, app-extension                          │
│   • Swift: MocWidget/*.swift + Shared/MocShared.swift (biên dịch lại) │
│   • Link động: WidgetKit · SwiftUI · Foundation                      │
│   • Chia sẻ dữ liệu với app qua App Group (cần entitlement — xem      │
│     ENTITLEMENT-MATRIX.md); chưa có → lùi .standard ("chưa cấu hình") │
└───────────────────────────────────────────────────────────────────────┘
```

## 3. Phân loại artefact
| Loại | XtouchPR | Ghi chú |
|---|---|---|
| **App chính** | `Moc.app/Moc` (Mach-O arm64) | tên sản phẩm nội bộ vẫn là *Moc*; display name = **XtouchPR** |
| **App-extension** | `PlugIns/MocWidget.appex/MocWidget` | WidgetKit (systemSmall + systemMedium) |
| **Static library (gộp, không xuất tệp)** | Lua 5.4.7 (28 .c), AutoBridge.c, Bridge.c, ZIPFoundation | link tĩnh vào executable |
| **Dylib (.dylib) nhúng** | **KHÔNG** | khác bản gốc (gốc: `libXUI.dylib`, `libxxtouch.so`, `1feaks.dylib`) |
| **Framework (.framework) nhúng** | **KHÔNG** | Swift runtime lấy từ OS (iOS ≥ 12.2); không `Frameworks/` |
| **Helper executable** | **KHÔNG** | khác gốc (gốc có `opainject`, `fastPathSign`, `ReportCrash`, `reg1sterapp`, `add1s`, `bin/XXTUIService.app`) — đây là lõi tiêm/đặc quyền của bản jailbreak; XtouchPR **chủ đích không tái tạo** |
| **Resource bundle** | `.lproj` ×3 (vi/en/zh-Hans) + `InfoPlist.strings` | **chưa có** `Assets.car`/AppIcon, chưa có `.bundle` con |

> Khác biệt kiến trúc cốt lõi so với bản gốc: XtouchPR là **một app + một extension, không dylib/helper/injection**.
> Bản gốc dựa trên nhiều dylib + helper đặc quyền (tiêm tiến trình). Đây là lựa chọn thiết kế hợp pháp, không
> phải thiếu sót — xem FEATURE-PARITY-AUDIT.md mục H.

## 4. Hai đường build (khác chữ ký → khác khả năng)
| Đường | Lệnh | Ký | Sản phẩm | Entitlement riêng tư (HID) |
|---|---|---|---|---|
| Dev/App Store | `package.sh` | `codesign` (Apple, cần TEAM_ID + provisioning) | **Moc.ipa** | **bị loại** → touch/key KHÔNG chạy |
| TrollStore | `.github/workflows/build-tipa.yml` | `ldid -S Entitlements.plist` (ad-hoc) | **Moc.tipa** | **giữ** → touch/key có cơ hội chạy |

- `build-tipa.yml` ký ad-hoc **mọi** `PlugIns/*.appex` (dùng `<tên>.entitlements` nếu chủ dự án đặt, ví dụ
  `MocWidget.entitlements`), và **đối chiếu** entitlement nhúng khớp `Entitlements.plist` (fail nếu lệch).
- ⚠️ Tên tệp xuất hiện là **`Moc.tipa`**; thông tin cố định dự án yêu cầu **`XtouchPR.tipa`** → cần đổi tên bước
  đóng gói (không chặn build).

## 5. Giới hạn trung thực
- Chưa có Mach-O thật để `otool -L` / `lipo -info` / `size` → **symbol, kích thước, danh sách dylib thực tế
  CHƯA đo**; bảng trên suy ra từ `import` + cấu hình link.
- `import Glibc` chỉ kích hoạt khi `canImport(Glibc)` (đường parse Linux); **không** vào binary iOS. `Darwin`
  vào binary iOS. Cả hai chỉ dùng cho tiện ích nhỏ.
- iOS 16/17 compat & thiết bị: xem BUILD-READINESS.md.
