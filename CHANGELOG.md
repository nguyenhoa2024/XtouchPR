# CHANGELOG

Dự án Moc. Định dạng theo nhóm chức năng. Ngày theo lịch địa phương.

## [chưa phát hành] — 2026-12-19

### Thêm
- **Native Automation Engine** (`iOS/AutoBridge.c`, engine `moc_auto_run` riêng, không đụng sandbox văn bản `moc_run`):
  - touch: down, move, up, tap, swipe, drag
  - key: down, up, press (phím cứng: HOME/POWER/VOLUME…)
  - screen: size, snapshot, color, find_color, is_colors, find_image, ocr, wait_color, tap_color
  - sys: msleep, log, toast, tick
  - Trần RAM 256MB, nút Dừng (cắt vòng lặp vô hạn), xử lý lỗi qua pcall.
- **Backend HID** (`iOS/HID.c`): bơm chạm (digitizer) + phím (keyboard) qua IOKit, nạp hàm bằng `dlsym` (build không fail dù thiếu symbol). *Chưa test trên thiết bị thật.*
- **Host** (`iOS/Automation.swift`): chạy script nền, log, cờ Dừng; chụp cửa sổ app, OCR Vision, giải mã ảnh.
- **UI**: tab "Tự động hóa" (`iOS/AutomationPanel.swift`) — soạn/Chạy/Dừng, chạm nhanh, chụp/OCR, log + banner lỗi.
- **Điều khiển XXTouch từ xa** (`iOS/XXTouchClient.swift`, `iOS/RemoteControl.swift`): tab "Điều khiển" gọi HTTP API `/api/*` của XXTouch thật (trạng thái máy, chọn/chạy/dừng/tạm dừng script). Không tích hợp license.
- **Entitlements.plist** + nhúng `ldid` trong workflow build (cho TrollStore).
- **Tài liệu**: `docs/` (FEATURE-PARITY-AUDIT, MISSING-FEATURES, API-COMPATIBILITY-MATRIX, IMPLEMENTATION-ROADMAP, DEVICE-TEST-MATRIX, PERMISSIONS, apple-dossier, engine-review, automation-status).
- **Governance review**: AGENTS.md, CLAUDE.md, CODE_REVIEW.md, REVIEW_WORKFLOW.md, REVIEW_STATUS.md.
- **Test**: `tests/run-automation.sh` (+ `tests/auto.c`, `tests/luacheck.c`, `tests/device/*.lua`) — regression engine chạy trên Linux/macOS, không cần thiết bị.

### Trạng thái
- Đã test logic trên Ubuntu (engine, thuật toán ảnh, Dừng, trần RAM, strict compile, cú pháp script). Regression PASS.
- Chờ build iOS (macOS/Actions) và test iPhone thật (0 chức năng đã test thiết bị).
- Chức năng cần quyền Apple (HID, chụp toàn màn hình): source hoàn thiện, hồ sơ ở `docs/`.

### Giữ nguyên
- Sandbox văn bản `moc_run`, Explorer, Studio, ImageLab, Journal, Settings, License server/client — không đổi.
