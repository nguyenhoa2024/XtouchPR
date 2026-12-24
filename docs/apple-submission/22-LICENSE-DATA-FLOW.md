# 22 — Luồng dữ liệu License

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

## Dữ liệu rời khỏi thiết bị (client → server)
| Trường | Nội dung | Bắt buộc | Ghi chú |
|---|---|---|---|
| `key` | Mã giấy phép người dùng nhập | Có | Chỉ khi máy chủ được cấu hình và người dùng có mã |
| `device` | Định danh cài đặt dạng UUID ngẫu nhiên (lưu Keychain) | Có | **Không** phải IDFA/serial/IMEI; ẩn danh, theo cài đặt |
| `info` (từ 0.36) | tên máy, dòng máy, mã kiểu máy, số hiệu, bo mạch, số sê-ri, UDID, ECID, mã chip, MAC Wi-Fi/Bluetooth/Ethernet, kích thước màn hình, số build iOS | Không | Để chủ sản phẩm nhận ra máy đã cấp phép; app nói rõ ở trang giấy phép |
| `appVersion` | Phiên bản app | Không | Chỉ để hỗ trợ kỹ thuật |
| `osVersion` | Phiên bản iOS | Không | Chỉ để hỗ trợ kỹ thuật |

**Không** gửi: dữ liệu Lua, ảnh/kết quả OCR, nội dung tệp, danh bạ, vị trí hay nội dung nào khác trong thiết bị.

## Dữ liệu máy chủ lưu
- `key` và `device`: chỉ lưu **digest SHA-256**, không lưu bản thô.
- `info`: lưu bản rõ, chỉ quản trị viên đọc đủ; xoá cùng license.
- IP: chỉ lưu **hash SHA-256** trong nhật ký; không lưu IP thô.
- Nhật ký nghiệp vụ (`license_events`): hành động + kết quả + thời điểm (không chứa nội dung cá nhân).

## Dữ liệu trả về (server → client)
`{ valid, reason, expiresAt, perpetual, maxDevices, deviceCount, expires, licenseId, issuedAt, signature, kid }` — phản hồi được ký Ed25519 để client xác minh tính xác thực.

## Thời điểm trao đổi
- Khi người dùng kích hoạt mã.
- Khi app xác minh lại định kỳ / khi mở lại.
- Không có thu thập nền ngoài các thời điểm trên.

## Lưu trú & vòng đời
- Dữ liệu license nằm trong PostgreSQL trên máy chủ của chủ sản phẩm.
- Khi hủy kích hoạt/thu hồi, bản ghi thiết bị được đánh dấu thu hồi (không xóa lịch sử để kiểm toán).

Đối chiếu: [24-USER-DATA-AND-PRIVACY](24-USER-DATA-AND-PRIVACY.md), [docs/LICENSE-DATABASE.md](../LICENSE-DATABASE.md).
