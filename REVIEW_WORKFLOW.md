# REVIEW_WORKFLOW.md — quy trình Claude Code × Codex

## Công cụ
- Codex CLI: `codex` (0.179.0), đăng nhập ChatGPT. Lệnh review không tương tác:
  - Theo commit: `codex review --trust --commit <SHA>`
  - Theo thay đổi chưa commit: `codex review --trust --uncommitted`
  - Theo base branch: `codex review --trust --base <branch>`
- Review được chạy thủ công sau mỗi push (chưa có watcher tự động chạy nền — xem "Giới hạn").

## Vòng lặp
1. Claude: Update source → Test (`bash tests/run-automation.sh`) → Commit (nhóm riêng) → Push `build/moc-tipa`.
2. Codex: `codex review --trust --commit <SHA>` → xuất danh sách lỗi.
3. Lỗi đã xác nhận → vá trong phạm vi → commit bản vá riêng + kết quả test.
4. Claude: review lại bản vá, chạy regression → PASS/FAIL.
5. FAIL → trả lỗi cụ thể, lặp lại. **Tối đa 3 vòng/lỗi**; vẫn FAIL → tạo mục BLOCKER trong `REVIEW_STATUS.md` và báo chủ dự án.

## Ràng buộc
- Không force push, không merge `main`, không vòng lặp vô hạn.
- Mỗi bản vá = commit riêng + kết quả test. Không sửa logic cũ ngoài phạm vi lỗi.
- Không đưa bí mật lên GitHub.

## Nhật ký review
- Lưu ở `reviews/<SHA>.md` (kết quả từng lượt).
- Trạng thái mới nhất tóm tắt ở `REVIEW_STATUS.md`.

## Giới hạn (trung thực)
- Chưa thiết lập watcher chạy nền tự kích hoạt review khi có commit. Hiện review là **thủ công sau push**
  (hoặc khi chủ dự án yêu cầu). Watcher tự động có thể bổ sung sau nếu cần, nhưng không nên để một tiến trình
  AI tự commit/push liên tục không giám sát.
- GitHub `gh` CLI chưa cài trên máy; xác minh commit trên origin qua `git ls-remote` / `git log origin/...`.
