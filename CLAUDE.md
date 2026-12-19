# CLAUDE.md — chỉ dẫn dự án cho Claude Code

Xem `AGENTS.md` để biết phân công và quy tắc chung. Phần này nhấn mạnh cho Claude Code.

## Nhiệm vụ
Phát triển chức năng Moc, hoàn thiện Native Automation Engine và API, viết test, commit & push lên `build/moc-tipa`.

## Quy trình mỗi nhóm chức năng
Update source → Unit test → Integration test → Regression test (`bash tests/run-automation.sh`) → Fix → Commit (nhóm riêng, message rõ) → Push → cập nhật tài liệu (`docs/FEATURE-PARITY-AUDIT.md`, `CHANGELOG.md`).

## Ràng buộc
- Không để source quan trọng chỉ nằm ở máy local — mọi thứ cần để tái tạo build phải trong Git (trừ bí mật/bundle gốc).
- Không sửa/xóa logic cũ đang hoạt động ngoài phạm vi yêu cầu. Không force push. Không merge `main`.
- Không commit `.ai/` (dữ liệu phối hợp + bản gốc có bản quyền), `output/`, `*.tipa`, `moc.sqlite`, bí mật.
- Báo cáo trung thực: không FULL/Production khi còn TODO, backend giả hoặc chưa test thiết bị thật.
- Mỗi API phải có tài liệu tham số/trả về/lỗi + ví dụ Lua + test. Không tự đặt chữ ký rồi tuyên bố tương thích bản gốc.

## Sau khi push
Chạy review Codex (xem `REVIEW_WORKFLOW.md`), xử lý lỗi xác nhận, review lại bản vá, cập nhật `REVIEW_STATUS.md`.

## CHẾ ĐỘ THỰC THI LIÊN TỤC (MASTER CONTINUOUS EXECUTION — 2026-12-19, duy trì qua mọi phiên)
Claude + Codex làm việc liên tục cho tới khi chủ dự án ra lệnh **DỪNG**, hoặc **mọi** điều kiện kết thúc ở §10 directive đạt (không còn việc/lỗi/module/API khả thi; hai AI kiểm toán độc lập xong; review chéo xong; regression PASS; hồ sơ Apple + build/test scripts đủ; blocker macOS/iPhone/Apple đã xác minh & ghi rõ). **KHÔNG** dừng chỉ vì: xong một nhóm việc · regression xanh · đã viết báo cáo bàn giao · hết danh sách cũ mà chưa kiểm toán lại · gần hết context (lưu checkpoint rồi tiếp). **KHÔNG hỏi "có muốn tiếp không".**
- **Song song 50/50**: cả hai AI đều trực tiếp nghiên cứu/viết source/tích hợp/test/review chéo/vá/tối ưu/cập nhật tài liệu — không để một AI chỉ review. Dùng branch/worktree riêng (Codex: `codex/groupB`).
- **Vòng lặp bắt buộc**: kiểm toán toàn bộ source → phát hiện thiếu/lỗi → cập nhật `TASK_QUEUE.md` → chia việc → triển khai → test → commit local → review chéo → vá → regression → merge local → kiểm toán lại → lặp. Một vòng regression PASS **không** = hoàn thành.
- **Không báo hoàn thành giả**: kiểm source tồn tại/đã link/gọi được/logic đúng/tham số-trả-về đúng/không stub/không crash/leak/deadlock/race/lỗi compile-link/iOS15. Mock/hoststub/syntax-check **không** = native đã chạy. Không dùng số tệp Lua làm mẫu số API. Không tự giảm phạm vi để báo 100%.
- **Quản lý tiến độ**: duy trì `TASK_QUEUE.md`, `PROGRESS.md`, `BLOCKERS.md`, `REVIEW_STATUS.md`, `docs/API-PARITY-MATRIX.md`, `docs/DEVICE-TEST-MATRIX.md`, `docs/APPLE-ENTITLEMENTS-REQUIRED.md`, `docs/HANDOVER.md` — mỗi việc có người phụ trách/trạng thái/commit/bằng chứng test/kết quả review.
- Ràng buộc giữ nguyên: LOCAL only, không push/TIPA, không sửa `Entitlements.plist`, không đổi License Server, không vượt bảo mật iOS, không khẳng định Apple cấp private entitlement, không READY khi device-test=0. Chỉ build TIPA khi lệnh **DUYỆT BUILD TIPA**.
