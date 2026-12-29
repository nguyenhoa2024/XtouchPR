# Giấy phép trong ứng dụng (từ 0.52)

Giao thức: [LICENSE-API](LICENSE-API.md), mục 0. Không có thư viện ngoài: CryptoKit, Security.

| Tệp | Việc |
|---|---|
| `iOS/LicenseLease.swift` | Luật: kiểm chữ ký, chứng chỉ, thời gian, câu hỏi và câu trả lời. Không cần iOS, chạy được trên Linux |
| `iOS/LicenseVault.swift` | Keychain, khóa của máy, `LicenseGuard` (máy này được chạy không), `LicenseLine` (hỏi máy chủ) |
| `iOS/LicensePolicy.swift` | Chuẩn hóa mã gõ vào, che mã, lưu mã sau khi gỡ gắn |
| `iOS/Moc.swift` | Trang giấy phép |

## Luật

- Chỉ câu trả lời có chữ ký đúng mới mở khóa. Thiếu chữ ký, khóa lạ không có chứng chỉ, sai máy, sai mã, sai nonce: coi như không có câu trả lời.
- App lưu nguyên câu trả lời có chữ ký. Mỗi tiến trình (app, dịch vụ nền, engine chạy riêng) tự kiểm lại chữ ký. Không có cờ hay ngày nào khác mở được khóa.
- Dùng không cần mạng tối đa 7 ngày từ lần máy chủ xác nhận gần nhất, kể cả giấy phép vĩnh viễn. App không vượt 7 ngày dù máy chủ nói dài hơn.
- Giờ: tính theo giờ máy chủ cộng đồng hồ chạy liên tục của máy. Đổi giờ máy không thêm ngày. Khởi động lại rồi lùi giờ hơn một tiếng: phải nối mạng để xác nhận lại.
- Lỗi mạng, lỗi máy chủ, câu trả lời không ký: giữ giấy phép đã xác nhận tới hết hạn của nó. Từ chối có chữ ký: khóa ngay.
- Hết thời gian: script và Web Control dừng, có dòng lý do trong nhật ký. Script, dữ liệu, cài đặt giữ nguyên.
- Dịch vụ nền tự hỏi mỗi ngày một lần khi app đóng.

## Khóa của máy

P-256 trong Secure Enclave; máy không cho dùng Secure Enclave thì khóa nằm trong Keychain. Không mục nào rời khỏi máy (`ThisDeviceOnly`). Mất khóa (khôi phục máy): người bán bấm “Đặt lại” thiết bị trên trang quản trị.

## Dữ liệu gửi đi

Tên máy, kiểu máy, tên thương mại, số hiệu, bản iOS, số sê-ri, UDID, kích thước màn hình. Từ 0.52 không gửi MAC, ECID, mã chip.

## Cập nhật từ 0.51

Mã giấy phép giữ nguyên trong Keychain. Lần mở đầu tiên cần mạng một lần.

## Kiểm thử

- `tests/licenselease/build.sh`: mọi luật với mật mã thật của OpenSSL.
- `tests/licenselease/live.sh`: hỏi License Server thật chạy trên máy tính.
- `tests/licensepolicy`, `tests/native/XtouchPRTests.swift` (CryptoKit của Apple, cần Xcode).

## Giới hạn

Ai sửa được tệp chương trình trên máy của mình thì bỏ qua được mọi kiểm tra trong app. Việc đó không tạo ra quyền nào trên máy chủ.
