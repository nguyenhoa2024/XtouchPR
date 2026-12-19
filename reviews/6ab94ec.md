# Codex review — commit 6ab94ec (utils.md5 + đổi tên XtouchPR + chính sách phát hành)

Watcher `tools/codex-watch.sh once` → `codex review --trust --commit 6ab94ec` (Codex 0.179.0). Exit 0, 18s. 1 phát hiện.

| # | Mức | Nội dung | Xác nhận | Xử lý |
|---|---|---|---|---|
| 1 | P2 | Đổi `PRODUCT_BUNDLE_IDENTIFIER` nhưng `simulator.sh:25` vẫn `xcrun simctl launch ... vn.example.Moc` → sai bundle, không mở được app trên simulator | ĐÚNG | **Vá** `simulator.sh`: đọc `CFBundleIdentifier` từ Info.plist của app đã build rồi launch (bền với mọi lần đổi tên) |

Codex xác nhận phần workflow phát hành chỉ là tài liệu "chờ áp", không phải thay đổi runtime. Bản vá: commit kế.
