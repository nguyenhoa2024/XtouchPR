# BACKUP-RESTORE

Sao lưu và khôi phục database của License Server.

## Sao lưu (`deploy/backup.sh`)
- `pg_dump --no-owner --no-privileges` → gzip `-9` → `/opt/xtouchpr-license/backups/xtouchpr_license_<UTC>.sql.gz`.
- `umask 077` (chỉ chủ sở hữu đọc được).
- Giữ 30 bản gần nhất (tự xóa bản cũ hơn).
- Cron ví dụ (user `xtouchpr`):
  ```
  15 3 * * * /opt/xtouchpr-license/deploy/backup.sh >> /var/log/xtouchpr-license/backup.log 2>&1
  ```

## Khôi phục (`deploy/restore.sh`)
- **Phá hủy dữ liệu hiện tại.** Yêu cầu xác nhận tường minh.
  ```
  bash deploy/restore.sh /opt/xtouchpr-license/backups/<file>.sql.gz --yes-overwrite
  ```
- Quy trình: dừng service → `psql --single-transaction` nạp dump → khởi động lại → health-check.
- Luôn tạo một backup mới **trước** khi khôi phục.

## Khuyến nghị
- Sao chép backup sang nơi lưu trữ ngoài host (chủ dự án quyết định đích; không tự đẩy ra dịch vụ ngoài).
- Kiểm thử khôi phục định kỳ trên môi trường test riêng.
- Private key ký nằm trong DB (đã mã hóa bằng `APP_SECRET`); giữ `APP_SECRET` an toàn và cùng vòng đời với backup, nếu không sẽ không giải mã được khóa ký cũ sau khôi phục.

## Thành phần cần sao lưu đầy đủ để tái lập
1. Database dump (ở trên).
2. File `.env` (chứa `APP_SECRET`, `DATABASE_URL`, …) — lưu an toàn, tách khỏi dump.
3. Mã nguồn `license-server/` (đã trong Git).
