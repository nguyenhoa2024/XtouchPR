# Codex review — commit ecad614 (vá P2 mô tả HID)

Watcher `once` → `codex review --trust --commit ecad614` (Codex 0.179.0). Exit 0, 17s. 1 phát hiện (P3). Xác nhận P2 trước đã giải quyết.

| # | Mức | Nội dung | Xác nhận | Xử lý |
|---|---|---|---|---|
| 1 | P3 | `apple-dossier.md:66` vẫn viết "thiếu quyền thì `resolve()` trả 0", mâu thuẫn với cảnh báo ngay dưới. `HID.c:51–62` chỉ kiểm symbol + tạo client → `resolve()` có thể trả 1 ngay cả khi dispatch chưa được cấp quyền. | ĐÚNG | **Vá tài liệu**: tách rõ no-op do (a) `resolve()` trả 0 (thiếu symbol/sai iOS), hoặc (b) `resolve()` trả 1 nhưng dispatch không được cấp quyền — mã không phân biệt được. Người test không nhầm "tạo client thành công" = "đã được cấp quyền". |

Không có thay đổi runtime; chỉ tài liệu.
