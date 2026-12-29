# LICENSE-SECURITY

Mô hình bảo mật của XtouchPR License Server, theo checklist §10 của directive.

| Yêu cầu | Cách hiện thực |
|---|---|
| Đường truyền | HTTPS; HSTS; máy chủ chỉ nghe `127.0.0.1`; yêu cầu đến qua HTTP bị chuyển hoặc từ chối. App chỉ có địa chỉ `https`, không theo chuyển hướng |
| Câu trả lời | Ed25519, gắn với mã, máy, khóa của máy, việc, nonce, giờ. Khóa ký có chứng chỉ của khóa gốc ngoại tuyến |
| Máy | Mỗi yêu cầu ký bằng khóa P-256 của máy. Chép id bản cài sang máy khác: `device_mismatch` |
| Chống gửi lại | nonce dùng một lần, giờ lệch tối đa 300 giây |
| Số máy | Đếm và cấp chỗ trong một giao dịch, khóa hàng của giấy phép. Máy đã gỡ chỉ quay lại khi còn chỗ. Máy bị cấm không kích hoạt lại được |
| Mật khẩu | scrypt, muối riêng, so sánh thời gian cố định, tối thiểu 12 ký tự |
| Hai lớp | TOTP, mã khôi phục dùng một lần; bật bắt buộc cho quản trị viên được |
| Phiên | id ngẫu nhiên, lưu mã băm; cookie `__Host-`, HttpOnly, Secure, SameSite=Strict; hết hạn sau 12 giờ hoặc 2 giờ không dùng; xem và kết thúc từng phiên; đổi mật khẩu kết thúc các phiên khác |
| Dò mật khẩu | Đếm theo mạng và theo tài khoản, đếm trước khi so mật khẩu. Người lạ gõ sai không khóa được trình duyệt đã từng đăng nhập |
| CSRF, XSS, SQL | token theo phiên; CSP không cho mã ngoài; mọi giá trị được mã hóa khi hiện; câu SQL luôn có tham số |
| Quyền | `admin` và `client`; khách chỉ thấy dữ liệu của mình. Việc nhạy cảm hỏi lại mật khẩu |
| Nhật ký | mọi thay đổi, đăng nhập đúng và sai, xác nhận mật khẩu sai |
| Bí mật | chỉ trong môi trường; `APP_SECRET` từ 32 ký tự; khóa ký và bí mật TOTP mã hóa AES-256-GCM trong database |

## Tối thiểu hóa dữ liệu
- Nhận `key`, `device`, tùy chọn `appVersion`/`osVersion`/`info` (thông tin máy: tên máy, kiểu máy, số hiệu, số sê-ri, UDID, kích thước màn hình, số build iOS; app tới 0.51 còn gửi ECID, mã chip, MAC).
- Lưu **digest** của key/device; **không** lưu bản thô; IP chỉ dạng hash.
- `info` lưu **bản rõ** trong `devices.info` vì quản trị viên cần đọc: đây là dữ liệu cá nhân, chỉ trang quản trị thấy đủ, không ghi vào nhật ký, xoá license thì xoá theo. Bản sao lưu CSDL cũng chứa nó: giữ riêng.
- Không nhận/không lưu dữ liệu Lua, ảnh OCR hay nội dung trong thiết bị.

## Hardening hệ thống
- systemd: `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `SystemCallFilter=@system-service`, `CapabilityBoundingSet=` (không capability), `PrivateTmp`.
- App bind loopback; chỉ nginx expose công khai.
- `client_max_body_size 128k` tại nginx.

## Không làm (ràng buộc)
- Không public server khi chưa được duyệt; không tự đổi DNS.
- Không vô hiệu hóa xác minh license ở production.
- Không hard-code bí mật; không ghi bí mật ra log.
- Lỗi server không được làm crash app XtouchPR.
