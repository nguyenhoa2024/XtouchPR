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

## CHẾ ĐỘ THỰC THI LIÊN TỤC (MASTER CONTINUOUS EXECUTION — 2026-12-19)
Claude + Codex làm liên tục tới khi chủ dự án ra lệnh DỪNG hoặc đạt mọi điều kiện kết thúc (không còn việc/lỗi/module/API khả thi; hai AI kiểm toán độc lập + review chéo xong; regression PASS; hồ sơ Apple + build/test scripts đủ; blocker macOS/iPhone/Apple đã ghi rõ). KHÔNG dừng vì xong 1 nhóm việc / regression xanh / đã viết báo cáo / gần hết context (lưu checkpoint rồi tiếp). KHÔNG hỏi "có tiếp không".
- Song song 50/50: cả hai AI trực tiếp viết source/test/review chéo/vá — không để 1 AI chỉ review. Codex dùng worktree `codex/groupB`.
- Vòng lặp: kiểm toán source → phát hiện thiếu/lỗi → TASK_QUEUE → chia việc → làm → test → commit → review chéo → vá → regression → merge → kiểm toán lại → lặp.
- Không báo hoàn thành giả: mock/hoststub/syntax-check ≠ native chạy; không dùng số tệp Lua làm mẫu số API; không giảm phạm vi để báo 100%; device-test=0 thì chưa READY.
- Progress files duy trì: TASK_QUEUE.md, PROGRESS.md, BLOCKERS.md, REVIEW_STATUS.md, docs/API-PARITY-MATRIX.md, docs/DEVICE-TEST-MATRIX.md, docs/APPLE-ENTITLEMENTS-REQUIRED.md, docs/HANDOVER.md.
- Ràng buộc: LOCAL only; không push/TIPA; không sửa Entitlements.plist; không đổi License Server; không vượt bảo mật iOS; chỉ build TIPA khi "DUYỆT BUILD TIPA".
