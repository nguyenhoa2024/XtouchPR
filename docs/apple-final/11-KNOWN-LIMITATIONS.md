# 11 — KNOWN LIMITATIONS (trung thực)

> Chi tiết: `docs/apple-submission/18-KNOWN-LIMITATIONS.md`, `10-PLATFORM-LIMITATIONS.md`.

## Nền tảng / Apple
1. **17 API giới hạn nền tảng** (app/device/sys/touch) — không có API công khai tương đương đầy đủ. Hành vi: trả lỗi gọn, không crash. (Xem 03.)
2. **HID private entitlement** — lõi automation; **không có đường cấp chính thức cho App Store thường**. Chỉ hiệu lực qua TrollStore/ldid hoặc thỏa thuận riêng với Apple. Không khẳng định Apple cấp.
3. **Chụp màn hình app khác / toàn hệ thống** — không có cơ chế công khai; entitlement đã gỡ để tránh crash khởi chạy (P0). Source giữ nguyên, chờ nếu có đường hợp lệ.

## Quyết định CẦN CHỦ DỰ ÁN
4. **Chữ ký giấy phép**: từ 0.52 bắt buộc; dùng không cần mạng tối đa 7 ngày (chủ dự án quyết định 2026-12-29). Xem `docs/LICENSE-CLIENT-INTEGRATION.md`.
5. **ZIP `discard` không rollback** (`iOS/ZipBackend.c`): writer ghi thẳng vào đích; `discard=1` (kể cả khi GC) không khôi phục nội dung đích cũ. Rollback thật cần ghi tạm → finalize → thay thế → dọn khi lỗi (hệ quả lớn, cần regression create/excl/truncate). Để ngỏ theo ràng buộc sửa tối thiểu; đã ghi nhận. `ZipHost.swift` (nhánh ZIPFoundation) bị loại khỏi build (`project.yml`), không ảnh hưởng app.
6. **Clipboard**: cap 256 MiB cho cấp phát RGBA tường minh là đúng, nhưng KHÔNG đặt trần cho bộ nhớ giải mã ảnh nội bộ của UIKit/CoreGraphics (nằm ngoài tầm kiểm soát).

## Môi trường (blocker)
7. **Thiết bị iOS thật: 0/24** bài device test đã chạy (cần macOS/Xcode/iPhone).
8. **License Server production**: script sẵn nhưng chưa chạy trên server thật (chưa có PostgreSQL hệ thống + sudo); chưa public, chưa đổi DNS. Tải kéo dài nhiều giờ + CPU profiling chưa đo.
9. **Pen-test độc lập toàn diện**: chưa thực hiện (cần môi trường + chuyên trách khi go-live).
