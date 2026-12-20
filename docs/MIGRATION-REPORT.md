# MIGRATION-REPORT.md — Khởi tạo MAIN từ TEST

> Ngày: 2026-12-20 · Thực thi: Claude (Opus 4.8) · Review chéo: Codex.

## 1. Đường dẫn
- **MAIN:** `/home/hoanguyen/Documents/XtouchPR/` (official source of record)
- **TEST:** `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/` (git root, dev/regression)

## 2. Trước & sau khi sao chép
| Chỉ số | TEST (nguồn) | MAIN (sau copy) |
|---|---|---|
| Git HEAD | `878277e` | `878277e` ✅ khớp |
| Git tree (checksum nội dung tracked) | `52468309…` | `52468309…` ✅ **giống hệt** |
| Git status | clean (trước khi thêm scripts/docs) | clean ✅ |
| File tracked | 475 | 475 ✅ |
| License-server tracked | 36 | 36 ✅ |
| Dung lượng | 356M (gồm `.ai` 209M) | 156M (không `.ai`/`.codex-watch`) |
| Entitlements.plist | — | **giống hệt** (diff rỗng) ✅ |
| git fsck | — | PASS (chỉ 1 dangling commit vô hại, có sẵn ở TEST) |
| symlink MAIN→TEST | — | **không có** ✅ |

Trạng thái MAIN trước copy: thư mục **rỗng** (tạo 2026-12-20, 0 dữ liệu) → không cần backup-trước-ghi-đè; thư mục TEST **không bị xóa/đổi**.

## 3. Phương pháp
`rsync -a` (bảo toàn quyền, thời gian, symlink nội bộ node_modules) từ TEST→MAIN, loại trừ: `/.ai/`, `/.codex-watch/`, `/output/`, `*.tipa`. Đã chép `.git` đầy đủ (lịch sử + config). 7.952 file, 140MB. Bằng chứng toàn vẹn mạnh nhất: **tree-hash hai bên giống hệt** ⇒ mọi file tracked byte-for-byte như nhau.

## 4. License Server
- 36/36 file tracked có mặt ở MAIN (không bỏ sót dù remote GitHub không có License Server).
- Build type-check: `tsc` PASS. Test: **28/28** (gồm PostgreSQL 19.0 thật). 
- DB/secrets/logs/runtime **không** nằm trong source → không bị đồng bộ (đúng yêu cầu). MAIN không chứa `.env`/database.
- Production dir `/opt/xtouchpr-license` độc lập; `deploy.sh` từ nay trỏ `MAIN/license-server`.

## 5. Trạng thái production & domain
- https://xtouchpr.purysever.com/ hiện trả **Cloudflare 521** (origin down): DNS→Cloudflare OK nhưng **chưa có origin phục vụ**.
- Máy dev này **không phải** origin (IP dân dụng 14.176.68.132; đã có server khác ở :80/:443/:3000 — **không đụng tới**). Port **8600 trống**.
- → Triển khai production cần **VPS + sudo của chủ dự án** + chủ dự án cấu hình DNS/Cloudflare origin. Runbook: `license-server/deploy/` + báo cáo kèm theo.

## 6. Kết quả kiểm thử (TEST, trước migration)
- Native regression `tests/run-automation.sh`: **ALL PASSED** (17/17).
- License Server `npm run test:all`: **28/28** (PostgreSQL 19.0 thật).
- `tsc -p` build: PASS.

## 7. Phương án rollback
- Backup MAIN: `scripts/workspace/backup-main.sh` → `…/XtouchPR-backups/XtouchPR-main-<stamp>-<head>.tar.gz` (đã tạo 1 bản `…-878277e.tar.gz`, 9.5M).
- Khôi phục: `scripts/workspace/rollback-main.sh latest --confirm` (dời MAIN hiện tại sang `.failed.*`, extract backup, verify).
- Git: lịch sử đầy đủ trong `MAIN/.git` → `git reset --hard <sha>` về bất kỳ commit nào.

## 8. Công cụ đã tạo (không auto-sync)
`workspace-status.sh`, `workspace-diff.sh`, `verify-main.sh`, `backup-main.sh`, `rollback-main.sh`, `update-main.sh` — ở `scripts/workspace/`. Đã chạy thử: status/verify/backup/rollback(list) OK. `update-main.sh` **từ chối khi không có `--confirm`**.

## 9. Đồng bộ đường dẫn (§6 directive)
- `scripts/workspace/_common.sh` khai báo cố định đường dẫn TEST.
- Path TEST cũng xuất hiện trong **tài liệu** (`docs/LICENSE-SERVER-DEMO.md`, vài doc `apple-submission`) như "repo root dev". **Giữ nguyên** (đúng cho môi trường dev); không thay thế hàng loạt. MAIN là nguồn chuẩn để tạo bản phát hành — đã ghi rõ trong WORKSPACE-ARCHITECTURE.md.
- Không có git hook đang hoạt động.

## 10. Lỗi đã FIX trong đợt này
- Thương hiệu người dùng: tiêu đề màn hình License + chuỗi quyền riêng tư + `admin.html` gốc + chuẩn hoá tên sản phẩm License Server → **XtouchPR** (chi tiết: `docs/BRANDING-AUDIT.md`).
- License Server UI (Codex): thông báo 404, tìm kiếm theo cột hiển thị, khoá phân trang khi tải, bảo vệ modal key một-lần, `renew` chỉ khi có hạn, chống tràn CSS.
- **Review chéo Codex trên tooling** (đã áp + merge): mở rộng exclude secrets (`*.sqlite-*`, `.env`, `*.pem`, `*.key`, `/.git/worktrees/`); `backup-main.sh` `umask 077`; `update-main.sh` từ chối sync nếu MAIN không phải repo độc lập và fail-closed khi `Entitlements.plist` khác; `workspace-diff.sh` an toàn với path có dấu cách.
- **Dọn MAIN sau review** (Claude): gỡ `.git/worktrees/` cũ (trỏ worktree Codex của TEST) + `license-server/dist/` (build output) khỏi MAIN — nội dung tracked **không đổi** (tree hash giữ `52468309…`), status vẫn clean.
- **Gia cố tooling** (Claude): `rollback-main.sh` xác thực archive (gzip/tar đọc được, đúng top-dir, không path-traversal/absolute) **trước** khi dời MAIN; `verify-main.sh` thêm 4 check (không `.env`/`*.sqlite`/`.codex-watch`/`.git/worktrees` cũ) → **11/11 PASS**.

## 11. Hạng mục còn THIẾU / chờ chủ dự án
1. **Triển khai production** (VPS + sudo + DNS/Cloudflare origin) — chưa thể làm từ máy dev. Máy này không phải origin.
2. **Workflow GitHub `build-tipa.yml`** trên remote vẫn tên cũ (`Moc.app`→`Moc.tipa`) ⇒ build sẽ **thất bại**; token không có `workflow` scope nên Claude không đẩy sửa. Chủ dự án cập nhật theo bản local (giữ Manual Only).
3. **iOS build/TIPA** cần macOS + Xcode (không chạy được trên Ubuntu). Chờ lệnh **DUYỆT BUILD TIPA**.
4. **Thiết bị thật iPhone** để test automation native — chưa có.

## 12. Ràng buộc đã tuân thủ
Không xóa thư mục cũ · không có symlink từ MAIN về TEST · không auto-sync · không sửa Entitlements.plist · không xuất TIPA · không đổi Bundle ID · không push/force-push · không upload License Server/secrets/DB · không đụng server khác · không restart production · review chéo Claude×Codex.
