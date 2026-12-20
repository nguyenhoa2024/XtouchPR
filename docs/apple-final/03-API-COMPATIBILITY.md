# 03 — API COMPATIBILITY

> Nguồn: `docs/API-PARITY-MATRIX.md`, `docs/apple-submission/10-PLATFORM-LIMITATIONS.md`. **Không tuyên bố tương thích 100% bản gốc** — chỉ nêu phần khả thi đã hiện thực + phần giới hạn.

| Chỉ số | Giá trị |
|---|---|
| Tổng API gốc thống kê | **140** (call-site trong 141 script tham chiếu) |
| Khả thi & đã hiện thực | **123/123** (100% phần khả thi) |
| Giới hạn nền tảng | **17/140** |

## 17 API giới hạn nền tảng (không có API công khai tương đương đầy đủ)
- **app**: quit, run, uninstall, is_running, all_procs, input_text
- **device**: udid, serial_number, lock_screen, front_orien
- **sys**: kill, killall, nohup, port, signal, task
- **touch**: on

Tất cả thuộc nhóm Platform/Private (cần private API hoặc bị iOS chặn). Mỗi mục: hành vi khi không khả dụng = trả lỗi gọn, **không crash**. Không thêm alias giả để báo "đủ". Phương án hẹp (nếu có) KHÔNG được tính là tương đương đầy đủ.

## Đã kiểm
- Không API nào chỉ có khai báo mà thiếu implementation (trừ nhánh fallback nền tảng trả lỗi).
- Không module nào bỏ sót kiểm toán (26/26 — xem 02).
- Phương án thay thế bằng API chính thức: đã áp dụng ở chỗ khả thi (vd OCR Vision thay cho OCR nền tảng; BGTaskScheduler thay cho daemon nền). Chỗ không có đường chính thức → ghi giới hạn.
