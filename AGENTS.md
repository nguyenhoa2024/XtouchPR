# AGENTS.md — hướng dẫn cho AI làm việc trên repo Moc

Repo: `nguyenhoa2024/XtouchPR` · branch phát triển: `build/moc-tipa`.
Moc là app iOS tự viết (SwiftUI + Lua 5.4 + IOKit) — tái tạo phần hợp lệ của XXTouch, chạy không cần key.

## Phân công
- **Claude Code**: phát triển chức năng, hoàn thiện Native Engine, triển khai API, viết test, commit & push.
- **Codex**: review code mới (logic, memory leak, thread safety/deadlock, tích hợp Lua/C/Swift, build & regression), vá lỗi đã xác nhận trong phạm vi dự án, commit bản vá lên branch phát triển.
- Claude review lại bản vá của Codex để chắc không gây regression.

## Quy tắc bắt buộc
- KHÔNG sửa/xóa logic cũ đang hoạt động ngoài phạm vi lỗi.
- KHÔNG force push. KHÔNG tự merge `main`. KHÔNG tạo vòng lặp review vô hạn (tối đa 3 vòng/lỗi → BLOCKER).
- KHÔNG đưa token/mật khẩu/private key/chứng chỉ/định danh thiết bị lên GitHub.
- Mỗi bản vá: commit riêng + kết quả test.
- Giữ nguyên engine hiện có: `sys.tick`, `screen.wait_color`, `screen.tap_color` và toàn bộ chức năng cũ.

## Build & test
- Cấu trúc: `iOS/` (Swift + C), `Lua/` (Lua 5.4.7), `project.yml` (XcodeGen), `.github/workflows/build-tipa.yml` (build .tipa trên macOS).
- Regression automation (Linux/macOS): `bash tests/run-automation.sh` (không cần thiết bị).
- Bridging C↔Swift: `iOS/Bridge.h`. Engine automation: `iOS/AutoBridge.c` (`moc_auto_run`), HID: `iOS/HID.c`, host: `iOS/Automation.swift`.
- Sandbox văn bản cũ (`moc_run` trong `iOS/Bridge.c`) KHÔNG đụng.

## Phạm vi & quyền
- Chức năng cần quyền đặc biệt (HID, chụp toàn màn hình): xem `docs/PERMISSIONS.md`, `docs/apple-dossier.md`. Source hoàn thiện nhưng test thật chờ quyền + thiết bị.
- KHÔNG bẻ/vượt license bản gốc; không dịch ngược binary bên thứ ba.

Tài liệu đối chiếu: `docs/FEATURE-PARITY-AUDIT.md`, `docs/MISSING-FEATURES.md`, `docs/API-COMPATIBILITY-MATRIX.md`, `docs/IMPLEMENTATION-ROADMAP.md`, `docs/DEVICE-TEST-MATRIX.md`.
