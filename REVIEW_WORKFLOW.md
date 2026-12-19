# REVIEW_WORKFLOW.md — quy trình Claude Code × Codex

## Công cụ
- Codex CLI: `codex` (0.179.0), đăng nhập ChatGPT. Lệnh review không tương tác:
  - Theo commit: `codex review --trust --commit <SHA>`
  - Theo thay đổi chưa commit: `codex review --trust --uncommitted`
  - Theo base branch: `codex review --trust --base <branch>`
- Watcher tự động: `tools/codex-watch.sh` (phát hiện commit mới trên `build/moc-tipa` → chạy Codex review).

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

## Watcher tự động — `tools/codex-watch.sh`
Vai trò: **phát hiện + review**. Watcher KHÔNG tự vá, KHÔNG commit, KHÔNG push, KHÔNG merge — bản vá do Claude
làm, test và phê duyệt trước khi tích hợp.
- Lệnh: `once` (một chu kỳ), `start [giây]` (chạy nền, mặc định 300s), `stop`, `status`, `reset <sha>`.
- Chỉ repo **XtouchPR**, chỉ branch **build/moc-tipa** (guard từ chối repo khác).
- Dedup theo SHA (`.codex-watch/reviewed`); không chạy chồng chéo (khoá `.codex-watch/review.lock`).
- **Tối đa 3 vòng/SHA**; vượt → ghi `.codex-watch/BLOCKER` và dừng chu kỳ.
- Log: `.codex-watch/watch.log`; log thô Codex: `.codex-watch/reviews/<sha>.log` (thư mục `.codex-watch/` gitignored).
- Stop nhẹ nhàng: đợi review đang chạy xong rồi dừng; khi đang chờ phản hồi trong ~1s.

## Nhật ký review
- Lưu ở `reviews/<SHA>.md` (kết quả từng lượt, do Claude curate từ log thô).
- Trạng thái mới nhất tóm tắt ở `REVIEW_STATUS.md`.

## Giới hạn (trung thực)
- Watcher chạy trong phiên/máy hiện tại; không phải dịch vụ cloud. Khi tắt máy/phiên thì watcher dừng —
  khởi động lại bằng `start`. Chủ ý KHÔNG để AI tự commit/push liên tục không giám sát: watcher chỉ review.
- GitHub `gh` CLI chưa cài trên máy; xác minh commit trên origin qua `git ls-remote` / `git log origin/...`.
