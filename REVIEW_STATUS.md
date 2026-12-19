# REVIEW_STATUS.md

Trạng thái review Claude Code × Codex trên `build/moc-tipa`.

| Mục | Giá trị |
|---|---|
| Codex CLI | 0.179.0, đăng nhập ChatGPT |
| Watcher tự động | CÓ — `tools/codex-watch.sh` (dedup SHA, lock, ≤3 vòng/SHA, start/stop/status). Đã chạy thật. |
| Lượt review gần nhất | 2026-12-19, watcher `once` → `codex review --trust --commit a06e9df` (exit 0, 25s) |
| Commit đã review | a06e9df (utils hex/url + docs); trước: 61f22e3, d831f6f |
| Lỗi phát hiện / đã vá | a06e9df: 1×P3 (số "còn thiếu") → vá. 61f22e3: 1×P2 → vá. d831f6f: 8 → vá 7 (+1 tạo tác). |
| Regression sau vá | `bash tests/run-automation.sh` PASS (vá 61f22e3 chỉ sửa tài liệu) |
| BLOCKER | 1 (ngoài review): workflow origin thiếu bước ldid → .tipa chưa có entitlements; cần token scope `workflow`. Xem `docs/PERMISSIONS.md`. |

## Lịch sử
- Khởi tạo hồ sơ review + governance. Nhật ký từng lượt ở `reviews/<SHA>.md`.
- d831f6f: Codex tìm 2×P0, 3×P1, 3×P2 → Claude vá 7 mục (xem `reviews/d831f6f.md`), test PASS.
- 61f22e3: watcher phát hiện + Codex tìm 1×P2 (hướng dẫn ldid sai vị trí) → vá `PERMISSIONS.md` (xem `reviews/61f22e3.md`).
- a06e9df: Codex tìm 1×P3 (số "còn thiếu" không nhất quán trùng-tên) → vá audit (xem `reviews/a06e9df.md`).
