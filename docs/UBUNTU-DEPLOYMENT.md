# UBUNTU-DEPLOYMENT

Triển khai XtouchPR License Server trên Ubuntu 22.04 (jammy). **Chuẩn bị — không public khi chưa được duyệt, không tự đổi DNS.**

## 0. Tiền đề đã xác minh trên máy dev
- Node 20.20.2 có sẵn ở máy dev (`~/.local/node`) — **chỉ để chạy test cục bộ**. ⚠️ Node 20 "Iron" **EOL từ 2026-04-30**; **production PHẢI dùng Node 24 LTS** (active LTS, EOL 2028-04). `package.json` đặt `engines.node: ">=22"`.
- `libpq5` đã cài; **chưa có** PostgreSQL server và **không có** sudo không mật khẩu → không tự cài DB hệ thống ở máy dev. Test nhanh dùng `pg-mem`; test production-fidelity dùng **PostgreSQL 19 THẬT** chạy userspace (embedded-postgres, không sudo). Production dùng PostgreSQL 16/17 LTS hệ thống.
- Port `8600` còn trống (đã rà danh sách LISTEN để tránh đụng server hiện có).

## 1. Cài phụ thuộc hệ thống (trên host production)
```bash
sudo apt-get update
sudo apt-get install -y postgresql nginx
# Node 24 LTS: dùng nodesource hoặc nvm nếu distro chưa có.
```

## 2. Tạo database + user
```bash
sudo -u postgres psql -c "CREATE USER xtouchpr WITH PASSWORD '<mạnh>';"
sudo -u postgres psql -c "CREATE DATABASE xtouchpr_license OWNER xtouchpr;"
```

## 3. Cấu hình ứng dụng
```bash
sudo mkdir -p /opt/xtouchpr-license
# copy nội dung license-server/ (trừ node_modules, .env, backups)
cp license-server/.env.example /opt/xtouchpr-license/.env
# chỉnh .env: DATABASE_URL, APP_SECRET (>=32 byte ngẫu nhiên), ADMIN_EMAIL, ADMIN_PASSWORD
chmod 600 /opt/xtouchpr-license/.env
```
Biến môi trường chính: xem [`license-server/.env.example`](../license-server/.env.example).

## 4. Deploy bằng script
```bash
cd license-server
bash deploy/deploy.sh "$(pwd)"
```
`deploy.sh`: tạo user hệ thống, snapshot bản cũ (`.prev`), rsync, `npm ci --omit=dev && npm run build`, migrate + seed, cài systemd unit, restart, health-check. **Fail-closed** nếu thiếu `.env`.

## 5. systemd
Unit: `deploy/xtouchpr-license.service` (bind `127.0.0.1:8600`, hardening đầy đủ).
```bash
sudo systemctl status xtouchpr-license
journalctl -u xtouchpr-license -f
```

## 6. nginx + TLS
```bash
sudo cp license-server/deploy/nginx-xtouchpr-license.conf /etc/nginx/sites-available/xtouchpr-license
sudo ln -s /etc/nginx/sites-available/xtouchpr-license /etc/nginx/sites-enabled/
# TLS: certbot (sau khi DNS trỏ đúng — chủ dự án thực hiện)
sudo nginx -t && sudo systemctl reload nginx
```

## 7. Health & monitoring
- `GET /healthz` qua nginx và nội bộ.
- Theo dõi journald; cảnh báo khi service restart hoặc health-check fail.
- Nhật ký nghiệp vụ trong bảng `license_events`; thao tác quản trị trong `audit_log`.

## 8. Backup/restore
Cron gọi `deploy/backup.sh` hằng ngày (user `xtouchpr`). Khôi phục: `deploy/restore.sh <dump> --yes-overwrite`. Xem [BACKUP-RESTORE](BACKUP-RESTORE.md).

## 9. Rollback
`bash deploy/rollback.sh` — hoán đổi `.prev` và restart, health-gated.

## 10. Checklist go-live (chỉ khi được duyệt)
- [ ] DNS `xtouchpr.purysever.com` → host (chủ dự án).
- [ ] TLS cert hợp lệ.
- [ ] `.env` có secret thật, `chmod 600`.
- [ ] migrate + seed xong; đổi mật khẩu admin mặc định.
- [ ] health-check xanh qua HTTPS.
- [ ] backup cron hoạt động.
- [ ] `MocServerURL` trong app trỏ đúng.
