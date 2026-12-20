# BRANDING-AUDIT.md — Rà soát thương hiệu & tên gói XtouchPR

> Ngày: 2026-12-20 · Phạm vi: toàn dự án (app iOS + build/package + UI + License Server + hồ sơ Apple).
> Nguyên tắc: **tách thương hiệu hiển thị khỏi định danh kỹ thuật nội bộ** — KHÔNG find&replace mù.

## 0. Thông tin chính thức
| Mục | Giá trị |
|---|---|
| App Name / Display Name / Package Name | **XtouchPR** |
| Bundle ID (app) | **com.xtouchpr.XXTExplorer** |
| Bundle ID (widget) | com.xtouchpr.XXTExplorer.widget |
| App Group | group.com.xtouchpr.XXTExplorer |
| Tên file TIPA dự kiến | **XtouchPR.tipa** (payload `Payload/XtouchPR.app`) |
| License Server domain | https://xtouchpr.purysever.com/ |
| iOS tối thiểu | 15.0 |

## 1. Những vị trí ĐÃ SỬA (thương hiệu hiển thị → XtouchPR)

### App iOS (chuỗi người dùng thấy)
| File | Trước | Sau |
|---|---|---|
| `iOS/en|vi|zh-Hans.lproj/Localizable.strings` (dòng ~34) | key `"...; Moc không lưu..."` | `"...; XtouchPR không lưu..."` |
| `iOS/RemoteControl.swift:130` | `tr("...; Moc không lưu...")` | khớp key XtouchPR mới |
| `iOS/Moc.swift:219` (tiêu đề màn hình Kích hoạt/License) | `tr("Kích hoạt Mộc")` | `tr("Kích hoạt XtouchPR")` |
| `iOS/en|vi|zh-Hans.lproj/Localizable.strings:100` | key `"Kích hoạt Mộc"` | `"Kích hoạt XtouchPR"` (giá trị đã là XtouchPR) |

### License Server (UI + hiển thị)
| File | Trước | Sau |
|---|---|---|
| `admin.html` (trang admin cũ, gốc repo) | `<title>Mộc · …`, `<small>MỘC / QUẢN TRỊ` | `XtouchPR · …`, `XtouchPR / QUẢN TRỊ` |
| `license-server/src/routes/admin.ts` | `p.name AS product_name` | `CASE … bundle_id='com.xtouchpr.XXTExplorer' AND name IN ('Moc','Mộc','MOC','MỘC') THEN 'XtouchPR'` (chuẩn hoá hiển thị, **không đổi dữ liệu**) |
| `license-server/src/routes/client.ts` | `p.name AS product_name` | như trên (My Licenses) |
| `license-server/src/routes/admin.ts` (/products) | `p.name` | như trên (Products) |

> `license-server/public/` (admin.html mới, app.js, i18n.js, styles.css) đã sạch thương hiệu cũ từ trước.

### Build / đóng gói (output = XtouchPR.tipa)
| File | Trạng thái |
|---|---|
| `package.sh` | ✅ đã tạo `XtouchPR.app` / `XtouchPR.ipa` (không có "Moc") |
| `.github/workflows/build-tipa.yml` (LOCAL) | ✅ tên "Build XtouchPR .tipa", đóng `XtouchPR.app` → `XtouchPR.tipa`; `workflow_dispatch` (Manual Only) |
| `project.yml` | ✅ `PRODUCT_NAME: XtouchPR`, `CFBundleDisplayName: XtouchPR` (app + widget) |

### Tài liệu
| File | Sửa |
|---|---|
| `README.md:81` | `Payload/Moc.app và Moc.ipa` → `XtouchPR.app và XtouchPR.ipa`; `API Mộc` → `API XtouchPR` |
| `docs/KNOWN-LIMITATIONS.md` | mục tên TIPA: đánh dấu đã xuất `XtouchPR.tipa` (local) |
| `docs/CAPABILITY-CHECKLIST.md` | mục 12: ✅ (local) |

### License Server — cải thiện UI do Codex vá (kèm trong đợt này)
- `app.js`: thêm thông báo lỗi 404; tìm kiếm chỉ trên cột hiển thị + so khớp theo giá trị đã định dạng; vô hiệu nút phân trang khi đang tải; modal "License mới" chặn nút Back + Escape để không mất key một-lần; hành động `renew` chỉ hiện khi license có hạn; gộp xử lý prev/next.
- `styles.css`: `form label` thêm `grid-template-columns:minmax(0,1fr); min-width:0` chống tràn.

## 2. Định danh "Moc" CÒN GIỮ LẠI (nội bộ — KHÔNG đổi) + lý do
| Định danh | Nơi | Lý do giữ |
|---|---|---|
| Project/target/scheme `Moc`, target `MocWidget` | `project.yml`, Xcode | Đổi = vỡ build/pbxproj; `PRODUCT_NAME` đã là XtouchPR nên không ảnh hưởng tên hiển thị |
| `MocServerURL` (Info.plist key), env `MOC_SERVER_URL` | `project.yml`, Swift | Khoá cấu hình đọc runtime; đổi = app không đọc được URL |
| Keychain service `MocLicense`, `MocWebControl` | Swift | Đổi = mất license/mật khẩu web đã lưu trên máy người dùng |
| `appendingPathComponent("Moc")` (đường dẫn dữ liệu) | Swift | Đổi = mất dữ liệu người dùng đã lưu |
| DispatchQueue `Moc.scheduler.storage`, `vn.moc.automation` | Swift | Nhãn nội bộ; không hiển thị |
| Swift types `MocApp/MocShared/MocStatus/MocEntry/MocProvider` | Swift | Tên kiểu nội bộ; không hiển thị |
| C/ABI `moc_host_*`, `moc_hid_*`, `moc_run`, `moc_auto_run` | C/Swift bridge | Ký hiệu liên kết; đổi = vỡ link |
| Lua registry/metatable `moc.zip`, `moc.image`, `moc.json.*`, `moc.status.v1` | AutoBridge.c | Khoá nội bộ engine; không hiển thị |
| `Moc.swift`, `MocWidget/` (tên file/thư mục) | repo | Đổi tên file không đổi thương hiệu; rủi ro vô ích |
| `Moc.xcodeproj` (sinh từ project.yml) | docs build | Tên project nội bộ |
| Chuỗi test `"Mộc"` trong `tests/*.c`, `test_lua.c` | test fixtures | Dữ liệu test Unicode/diacritic, không phải thương hiệu |
| `Bundle IDs com.xtouchpr.XXTExplorer*`, App Group | project.yml | Theo lệnh: KHÔNG đổi Bundle ID |

> Các tham chiếu "Moc" trong `docs/apple-submission/`, `docs/apple-final/` là **tên target `Moc`** và **đường dẫn repo `…/Moc/`** thật → giữ nguyên (đúng về kỹ thuật); thương hiệu app trong các tài liệu này đã là XtouchPR.

## 3. Kết quả kiểm thử (sau khi vá)
| Kiểm tra | Kết quả |
|---|---|
| License Server `tsc -p` build | ✅ PASS (exit 0) |
| License Server `npm run test:all` | ✅ **28/28** (engine pg-mem 9 + http 7 + PostgreSQL thật 12 — gồm restart/persist) |
| PostgreSQL thật | ✅ PostgreSQL 19.0, cổng 5433 (embedded, userspace) |
| Native regression `tests/run-automation.sh` | ✅ **ALL AUTOMATION TESTS PASSED** (lpeg/plist/strtable/integchain/zipaes/strict-compile -Werror/syntax device) |
| iOS build thật | ⚠ KHÔNG chạy được (cần macOS + Xcode) |
| Localizations còn "Moc/Mộc" | ✅ sạch (chỉ còn fixtures test) |
| Guard `Entitlements.plist` mỗi commit | ✅ không stage lần nào |

## 4. ⚠ VẤN ĐỀ CẦN CHỦ DỰ ÁN XỬ LÝ — workflow GitHub còn tên cũ
`.github/workflows/build-tipa.yml` **trên GitHub** (remote `07e6b95`) vẫn mang tên cũ: đóng `Moc.app` → `Moc.tipa`. Vì bundle thực tế là **XtouchPR.app**, bước này sẽ **tìm không thấy `Moc.app` và build THẤT BẠI**.
- Bản **LOCAL** đã đúng (XtouchPR.app → XtouchPR.tipa, Manual Only).
- Token push **không có `workflow` scope** nên Claude **không thể** đẩy sửa file workflow. → **Chủ dự án** cập nhật file workflow trên GitHub theo bản local (giữ `on: workflow_dispatch`).

## 5. Commit (local, build/moc-tipa)
```
17eb8ef merge(codex/groupB): XtouchPR branding + License Server UI hardening
11e59a7 brand+ui(codex): XtouchPR display name + License Server UI hardening
6b91607 brand: License screen title + README use XtouchPR (not Mộc/Moc)
300ea8b brand(ui): user-facing string uses XtouchPR, not Moc
```
**HEAD cuối cùng: `17eb8ef`**

## 6. Ràng buộc đã tuân thủ
LOCAL only · không push · không chạy Actions · không xuất TIPA (chưa có "DUYỆT BUILD TIPA") · không sửa Entitlements.plist · không đổi Bundle ID · License Server còn nguyên 36 file (không upload GitHub) · review chéo Claude×Codex 50/50.
