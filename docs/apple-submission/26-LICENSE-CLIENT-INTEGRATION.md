# 26 — Tích hợp License Client (iOS)

2026-12-29 · XtouchPR · **CHƯA READY** · Bản 0.52 chưa chạy trên thiết bị thật, máy chủ mới chưa triển khai

Tóm tắt phục vụ xét duyệt. Chi tiết: [LICENSE-CLIENT-INTEGRATION](../LICENSE-CLIENT-INTEGRATION.md), [LICENSE-API](../LICENSE-API.md).

## Cách app tích hợp
- App hỏi `https://xtouchpr.purysever.com/api/v2/license` qua HTTPS. Mỗi yêu cầu được ký bằng khóa P-256 của máy.
- Mọi câu trả lời được ký Ed25519 và kiểm bằng CryptoKit với khóa ghim sẵn trong app.
- App chỉ mở khóa khi có câu trả lời đã ký, đúng mã, đúng máy, còn hạn. Dùng không cần mạng tối đa 7 ngày.

## Tính chất
- Mất mạng hoặc lỗi máy chủ không làm mất giấy phép đã xác nhận còn hạn.
- Hết thời gian: script và Web Control dừng, có lý do. Dữ liệu và script giữ nguyên.

## Quyền và giới hạn nền tảng
- Chỉ dùng API công khai: CryptoKit, Security (Keychain, Secure Enclave), URLSession.
- Không cần entitlement đặc biệt của Apple cho phần giấy phép.

## Kiểm thử
- `tests/licenselease`, `tests/licensepolicy`: chạy trên máy tính.
- `tests/native/XtouchPRTests.swift`: cần macOS/Xcode, chưa chạy cho 0.52.
- Keychain và Secure Enclave thật: chưa kiểm trên iPhone.
