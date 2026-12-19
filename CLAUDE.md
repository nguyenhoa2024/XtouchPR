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
