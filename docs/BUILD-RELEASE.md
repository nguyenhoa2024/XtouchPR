# Chính sách build & phát hành XtouchPR.tipa

> Theo chỉ thị chủ dự án: **KHÔNG tự động đóng gói/xuất bản TIPA sau mỗi commit**. Chỉ xuất khi được **DUYỆT BUILD TIPA**.

## Danh tính ứng dụng
- Tên hiển thị (CFBundleDisplayName): **XtouchPR**
- Bundle ID (PRODUCT_BUNDLE_IDENTIFIER): **com.xtouchpr.XXTExplorer**
- Tên file phát hành: **XtouchPR.tipa**
- (Tên target/product Xcode nội bộ giữ `Moc` để không phá cấu hình/CI; người dùng không thấy tên này.)

## Hai workflow
| Workflow | Vai trò | Kích hoạt mong muốn |
|---|---|---|
| `build-tipa.yml` | Đóng gói `.tipa` (bản cài) | **CHỈ `workflow_dispatch`** (thủ công, khi được duyệt). **BỎ** trigger `push`. |
| `verify-moc.yml` | Test Simulator (không xuất TIPA) | Giữ chạy theo `push` để kiểm thử liên tục. Không tạo bản cài. |

## ⚠️ Cần ChatGPT áp trên GitHub (file workflow — token của Claude không push được)
Sửa `.github/workflows/build-tipa.yml`:

1) Chặn auto-export: đổi khối `on:` thành chỉ còn dispatch thủ công
```diff
 on:
-  push:
-    branches: [ build/moc-tipa ]
   workflow_dispatch:
```

2) Đổi tên file/artifact `Moc.tipa` → `XtouchPR.tipa` trong bước *Package Payload -> Moc.tipa* và *Upload artifact*
```diff
-          (cd payload && zip -qry ../Moc.tipa Payload)
-          unzip -tq Moc.tipa
-          unzip -l Moc.tipa | sed -n '1,12p'
-          SIZE=$(stat -f%z Moc.tipa)
-          SHA=$(shasum -a 256 Moc.tipa | awk '{print $1}')
+          (cd payload && zip -qry ../XtouchPR.tipa Payload)
+          unzip -tq XtouchPR.tipa
+          unzip -l XtouchPR.tipa | sed -n '1,12p'
+          SIZE=$(stat -f%z XtouchPR.tipa)
+          SHA=$(shasum -a 256 XtouchPR.tipa | awk '{print $1}')
@@
-            echo "## Moc.tipa"
+            echo "## XtouchPR.tipa"
@@ (bước Upload artifact)
-          name: Moc-tipa
-          path: Moc.tipa
+          name: XtouchPR-tipa
+          path: XtouchPR.tipa
```
(Payload bên trong vẫn là `Moc.app` — TrollStore đọc bundle id + tên hiển thị, không phụ thuộc tên file/target.)

## Quy trình phát hành (khi DUYỆT BUILD TIPA)
1. Chủ dự án xác nhận "DUYỆT BUILD TIPA".
2. Vào Actions → **Build XtouchPR .tipa** → **Run workflow** (dispatch thủ công) trên `build/moc-tipa`.
3. Chờ PASS (assert entitlements khớp). Tải artifact `XtouchPR-tipa`.
4. Cài TrollStore thủ công (xem `TROLLSTORE-INSTALL.md`). Kiểm thử theo `DEVICE-TEST-MATRIX.md`.

## Trong lúc phát triển
- Claude chỉ **biên dịch nội bộ + chạy test** (regression Linux, swiftc -parse). **Không** đóng gói/phát hành TIPA.
- Mỗi push kích hoạt `verify-moc` (test Simulator), **không** tạo bản cài.
