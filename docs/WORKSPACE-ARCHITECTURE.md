# WORKSPACE-ARCHITECTURE.md — MAIN & TEST của XtouchPR

> Ngày: 2026-12-20 · Ubuntu (`hoanguyen-desktop`).

## 1. Hai môi trường

| | MAIN (chuẩn) | TEST (phát triển) |
|---|---|---|
| Đường dẫn | `/home/hoanguyen/Documents/XtouchPR/` | `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/` |
| Vai trò | Nguồn source **chính thức, đầy đủ nhất** | Nơi phát triển, sửa lỗi, regression, kiểm thử |
| Ai sửa | **Không** tự sửa / tự build / tự cập nhật | Claude + Codex phát triển, vá, commit local, review chéo 50/50 |
| Cập nhật | **Chỉ** qua `update-main.sh` khi có lệnh **"UPDATE MAIN"** | Tự do commit local |
| Git | Repo riêng, đầy đủ lịch sử local | Repo gốc (git root) |

Hai cây source là bản sao vật lý riêng (hai `.git` độc lập). Không symlink nào từ MAIN trỏ về TEST; chỉ có symlink nội bộ tương đối trong `node_modules`. Sửa TEST **không** ảnh hưởng MAIN. (Dọn sau migration: đã gỡ `.git/worktrees/` cũ trỏ tới worktree Codex của TEST và `license-server/dist/` build output khỏi MAIN; nội dung tracked không đổi — tree hash giữ nguyên. `update-main.sh` loại trừ cả hai nên sẽ không tái sinh.)

## 2. Những gì ĐƯỢC sao chép sang MAIN
iOS source · Native Core (C) · Lua Engine + `Lua/` + `extras/` · thư viện/deps (gồm `license-server/node_modules`) · **License Server đầy đủ (36 file tracked)** · UI Admin + Client · `.git` + toàn bộ lịch sử local + git config · build scripts (`package.sh`, `.github/workflows/`) · test scripts (`tests/`) · `Entitlements.plist` **nguyên trạng** · `project.yml` · Info.plist (sinh từ project.yml) · tài liệu Apple (`docs/apple-submission/`, `docs/apple-final/`) · báo cáo kiểm thử · tài liệu API · cấu hình triển khai server (`license-server/deploy/`) · file ẩn cần thiết (`.gitignore`, `.gitattributes`, `.github/`).

## 3. Bộ lọc của update-main.sh (những gì KHÔNG đồng bộ)

> **Từ 2026-12-22**: `update-main.sh` không dùng `rsync --delete` nữa mà fast-forward bằng Git, nên không xoá tệp nào ngoài kho. `license-server/` không còn trong Git của TEST và chỉ nằm ở
> MAIN (dịch vụ `xtouchpr-license` chạy thẳng từ đó); script so mã băm trước và sau, lệch là dừng. Bảng dưới là các mục không bao giờ được đưa sang.
>
> **Sự cố 2026-12-22**: `tests/appscope` xoá `~/Documents/XtouchPR` vì tin rằng `setenv("HOME")` trong chương trình đổi được thư mục nhà. MAIN được dựng lại từ bản sao lưu 2026-12-20 14:31, đúng commit
> `8c31d2b` như trước khi mất. Bài kiểm nay chạy với thư mục nhà giả và từ chối chạy khi Documents là thư mục thật.

`rsync --delete` + các exclude dưới: mục bị loại trừ **không** được truyền sang và **không** bị xoá nếu đã có sẵn trong MAIN (rsync bảo vệ file khớp exclude khi không có `--delete-excluded`). `Entitlements.plist` được loại khỏi sync và bắt buộc giống hệt giữa TEST/MAIN trước khi sync (automation không bao giờ ghi nó).
| Loại | Lý do |
|---|---|
| `.ai/` (209M) | Bản gốc có bản quyền + dữ liệu tạm; **không** phải source XtouchPR; theo chính sách không commit |
| `.codex-watch/` | Log review Codex — chỉ thuộc TEST |
| `output/`, `*.tipa` | Sản phẩm build |
| `*.sqlite`, `*.sqlite-*`, `.env`, `*.pem`, `*.key`, `license-server/backups/` | Database / secrets / dữ liệu runtime — **tách khỏi source** |
| `license-server/dist/` | Build output (tái tạo bằng `npm run build`) |

> MAIN **không** chứa database/secrets production. Production chạy ở `/opt/xtouchpr-license` (xem §5), tách hẳn khỏi source.

## 4. Công cụ quản lý (`scripts/workspace/`)
| Script | Chức năng | Ghi/chỉ đọc |
|---|---|---|
| `workspace-status.sh` | HEAD/tree/status/đếm file/dung lượng của MAIN + TEST | đọc |
| `workspace-diff.sh` | Commit TEST vượt MAIN + khác biệt nội dung tracked | đọc |
| `verify-main.sh` | fsck, clean, license-server=36, Entitlements, không symlink về TEST, không có `.ai` | đọc |
| `backup-main.sh` | tar.gz MAIN (kèm `.git`, bỏ node_modules) vào `…/XtouchPR-backups/`, giữ 10 bản | ghi (ngoài MAIN/TEST) |
| `rollback-main.sh` | Khôi phục MAIN từ backup; cần `--confirm`; dời MAIN hiện tại sang `.failed.*` | ghi (có xác nhận) |
| `update-main.sh` | **Promote TEST→MAIN**: cần `--confirm`; regression trừ khi có `--skip-tests`; backup trước; rsync excludes; verify sau | ghi (có xác nhận) |

**Không auto-sync theo lịch.** Không git hook tự động. Có thể cập nhật hoặc khôi phục MAIN bằng hai lệnh có xác nhận ở trên.

## 5. License Server & production
- Domain: https://xtouchpr.purysever.com/ · app bind `127.0.0.1:8600` · nginx public TLS.
- **Thư mục chạy production: `/opt/xtouchpr-license`** (FHS chuẩn) — **độc lập** với cả MAIN lẫn TEST.
- `deploy.sh <RELEASE_SRC>` nhận nguồn build qua tham số → từ nay trỏ vào **`MAIN/license-server`**.
- `deploy.sh` rsync `--exclude .env --exclude backups --exclude node_modules --exclude .git` → **DB/secrets/logs không bị source ghi đè**. Logs ở `/var/log/xtouchpr-license`, secrets ở `/opt/xtouchpr-license/.env` (chmod 600).
- Rollback production: `deploy/rollback.sh` (giữ `/opt/xtouchpr-license.prev`). Backup DB: `deploy/backup.sh` (pg_dump, giữ 30). Restore: `deploy/restore.sh … --yes-overwrite`.
- **Chưa** chạy production ở máy này (máy dev không phải origin; domain đang Cloudflare 521 — xem MIGRATION-REPORT.md). Không có 2 server trùng port. Không tự restart production.

## 6. Quy tắc GitHub (không đổi)
Repo `nguyenhoa2024/XtouchPR`, branch `build/moc-tipa`, Actions Manual Only. Không upload License Server/secrets/database. Không force push. Không tự push. Không mất lịch sử local.
