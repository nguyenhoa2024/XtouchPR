# BUILD-READINESS — XtouchPR (mức sẵn sàng trước build TIPA)

> Kiểm tra TĨNH trước build. **Không build, không xuất TIPA** ở giai đoạn này (chờ "DUYỆT BUILD TIPA").
> Môi trường kiểm tra: Linux (không Xcode) → chỉ `swiftc -parse` + regression C. Ngày: 2026-12-19.

## 1. Trạng thái xác minh (trung thực)
| Hạng mục | Mức xác minh đạt được | KHÔNG khẳng định |
|---|---|---|
| Engine C (Lua + AutoBridge) | ✅ `tests/run-automation.sh` → **ALL AUTOMATION TESTS PASSED** (strict -Werror trên AutoBridge.c) | — |
| Swift (iOS/Shared/MocWidget) | 🟡 `swiftc -parse` (chỉ cú pháp; KHÔNG resolve symbol liên tệp, KHÔNG type-check đầy đủ) | không phải "biên dịch thành công" |
| Link/Mach-O | ❌ chưa (không có Xcode) | không có binary thật |
| Thiết bị thật | ❌ **0 lần** cài/chạy | KHÔNG tuyên bố chức năng nào "chạy được" |

## 2. Cây Payload dự kiến của .tipa
```
Payload/
└── Moc.app/
    ├── Moc                         ← Mach-O arm64 (app chính; Lua+engine+ZIPFoundation link tĩnh)
    ├── Info.plist                  ← Generated (CFBundleDisplayName=XtouchPR, BGTask, UIBackgroundModes…)
    ├── PkgInfo                     ← Xcode sinh
    ├── embedded.mobileprovision    ← CHỈ đường Apple-sign (package.sh); đường ldid/TrollStore không bắt buộc
    ├── _CodeSignature/            ← bản Apple-sign; ldid ad-hoc ký trực tiếp Mach-O
    ├── vi.lproj/Localizable.strings
    ├── en.lproj/Localizable.strings
    ├── zh-Hans.lproj/
    │   ├── Localizable.strings
    │   └── InfoPlist.strings
    ├── Base.lproj/                 ← LaunchScreen (UILaunchScreen rỗng → màn hình trống mặc định)
    ├── (Assets.car)               ← ❌ CHƯA CÓ asset catalog/AppIcon → icon mặc định trống
    └── PlugIns/
        └── MocWidget.appex/
            ├── MocWidget           ← Mach-O arm64 (extension)
            ├── Info.plist
            └── _CodeSignature/
    (Frameworks/  — KHÔNG có: không dylib/framework nhúng)
```
- `package.sh` kiểm: có `Moc` + `Info.plist` + 3 `Localizable.strings`, KHÔNG chứa `.ai/`.
- `build-tipa.yml` ký ad-hoc app + mọi `.appex`, đối chiếu entitlement nhúng, đóng `Moc.tipa`.

## 3. Tương thích iOS / thiết bị
| Mục | Hiện trạng | Kết luận |
|---|---|---|
| Deployment target | **16.0** (cả Moc + MocWidget) | **iOS 16.0+ only** |
| **iOS 15** | ⛔ **KHÔNG hỗ trợ** — target 16.0 ⇒ không cài trên iOS 15 | muốn hỗ trợ: hạ target + bọc guard (mục 4) |
| **iOS 16** | ✅ mục tiêu chính | API iOS 16 (NavigationStack, .scrollContentBackground) dùng hợp lệ, không cần guard |
| iOS 17 | ✅ có `if #available(iOS 17.0)` cho `containerBackground` widget (degrade đúng trên 16) | |
| iOS 13 guard | `if #available(iOS 13.0)` (bộ nhớ engine) | an toàn |
| Thiết bị | arm64, iPhone/iPad iOS 16+; `UIApplicationSupportsMultipleScenes=false` | iPad chạy chế độ 1 scene |
| So bản gốc | gốc `MinimumOSVersion 9.0` | XtouchPR hẹp hơn nhiều (16+) |

## 4. Nếu muốn hạ xuống iOS 15 (CHƯA làm — hạng mục)
Cần: hạ `deploymentTarget` → "15.0" **và** bọc/thay các API iOS 16-only đang dùng ở
`SchedulerPanel.swift`, `Studio.swift`, `Moc.swift`, `Explorer.swift`:
`NavigationStack` → `NavigationView`; `.scrollContentBackground(.hidden)` → bọc `if #available(iOS 16)`; rà
`.presentationDetents`/`AnyLayout`/`Grid` nếu có. **Chưa thực hiện** (đang để iOS 16 làm nền tối thiểu).

## 5. BLOCKER build TIPA
| # | Blocker | Loại | Ai xử lý |
|---|---|---|---|
| B1 | Build cần **macOS + Xcode + xcodegen + ldid**; máy hiện tại là Linux | 🔧 Môi trường (KHÔNG phải lỗi source) | chạy trên macOS/CI |
| B2 | **App Group chưa khai** ở app + widget | ⚙️ Chức năng (widget degrade) | chủ dự án thêm entitlement |
| B3 | HID entitlement chỉ hợp lệ qua **ldid+TrollStore**; nếu dùng `package.sh` (Apple-sign) sẽ bị loại | ⚙️ Chọn đúng đường build | chủ dự án |
| B4 | **Chưa có AppIcon/asset catalog** → icon trống | 🎨 Tài sản | chủ dự án cấp icon |
| B5 | Tên xuất là `Moc.tipa`, yêu cầu `XtouchPR.tipa` | 📝 Đặt tên (nhỏ) | sửa bước đóng gói |
| B6 | 0 kiểm thử thiết bị thật | 🧪 Xác minh | sau khi cài TrollStore |

**Không có blocker nào là lỗi biên dịch source đã biết.** B1 là chặn cứng tại môi trường này; B2–B6 là
cấu hình/tài sản/xác minh thuộc chủ dự án, không yêu cầu sửa logic.

## 6. Hạng mục chất lượng (non-blocker)
- ~~3 chuỗi `NS*UsageDescription` còn tên cũ "Mộc"~~ → ✅ đã đổi "XtouchPR" (2026-12-19).
- `CFBundleDisplayName` của widget = "XtouchPR" (trùng app) → cân nhắc tên riêng cho widget.
- `SchedulerPanel.swift`/`Moc.swift`… dùng API iOS 16 không guard — đúng vì min=16, nhưng ghi nhận cho mục 4.

## 7. Phán quyết
**Source SẴN SÀNG để thử build trên macOS/CI theo đường `build-tipa.yml`** (engine test đạt, Swift parse sạch,
cấu hình target/plist/entitlement nhất quán). **Chưa sẵn sàng tuyên bố chức năng** (0 thiết bị). Trước khi bấm
build nên xử B4 (icon) + quyết B2/B3 (App Group + đường ký). Các việc này là của **chủ dự án**.
