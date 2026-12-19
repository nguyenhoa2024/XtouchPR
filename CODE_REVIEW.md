# CODE_REVIEW.md — checklist review cho Moc

Áp dụng cho mọi commit mới trên `build/moc-tipa`. Codex review theo danh mục này; Claude review lại bản vá.

## 1. Đúng đắn / logic
- [ ] Lua C function: kiểm tham số (`luaL_check*`), số lượng trả về đúng, không rò giá trị trên stack.
- [ ] Toạ độ/biên: kiểm bounds trước khi truy cập pixel/buffer.
- [ ] Giá trị trả về lỗi được xử lý (không nuốt lỗi, không giả thành công).

## 2. Bộ nhớ
- [ ] malloc/free khớp nhau; buffer host (capture/decode) được engine free đúng một lần.
- [ ] Không rò rỉ trong vòng lặp (khung ảnh giải phóng mỗi lần chụp mới + cuối run).
- [ ] Trần RAM engine hoạt động; không tràn.

## 3. Thread safety / deadlock
- [ ] Engine chạy trên queue nền, 1 script/lần; log đẩy về main an toàn.
- [ ] Cờ Dừng bảo vệ bằng khóa; không truy cập đồng thời không đồng bộ.
- [ ] `DispatchQueue.main.sync` có guard tránh self-deadlock (capture).

## 4. Tích hợp Lua / C / Swift
- [ ] Chữ ký C↔Swift (@_cdecl) khớp khai báo trong `Bridge.h`.
- [ ] Không phá sandbox văn bản cũ (`moc_run`).

## 5. Build / regression
- [ ] `bash tests/run-automation.sh` PASS.
- [ ] `swiftc -parse iOS/*.swift` (hoặc build macOS) không lỗi.
- [ ] Localization: khóa vi/en khớp.

## 6. An toàn / phạm vi
- [ ] Không lộ token/mật khẩu/định danh thiết bị.
- [ ] Không sửa logic cũ ngoài phạm vi; không thêm phụ thuộc không cần thiết.

## Mức độ
`important` (lỗi mới), `pre_existing` (lỗi cũ), `nit` (nhỏ). Ưu tiên lỗi nghiêm trọng trước.
