# NHẬT KÝ SỬA LỖI — XtouchPR

Tệp này trả lời “làm tới đâu rồi”. Cập nhật mỗi lần sửa xong một việc.

- **Tra nhanh:** `python3 scripts/fixlog.py từ khoá` (không cần dấu), ví dụ `fixlog.py am luong`, `fixlog.py dofile`, `fixlog.py unzip`.
- Chi tiết từng bản: `CHANGELOG.md`. So với bản gốc: `docs/ORIGINAL-COMPARISON.md`. Còn thiếu gì: `docs/GAP-AUDIT.md`.
- Trạng thái: ✅ đã thử trên iPhone · 🟡 mới qua bài kiểm trên PC · 🔧 đang làm · ⏳ chờ chủ dự án · ⛔ không làm

## 1. Đang làm và còn lại

Cập nhật: 2026-12-25 11:22

| Mã | Việc | Bản | Trạng thái | Ghi chú |
|---|---|---|---|---|
| 39-01 | Ghi thao tác chạm thành script | 0.39 | ✅ | từ web và từ menu phím âm lượng, dừng bằng phím, lưu, phát lại; nút trong ứng dụng chưa bấm thử |
| 39-02 | Thư mục gốc `/`, quyền và chủ sở hữu tệp | 0.39 | 🟡 | chờ cài lên máy |
| 39-03 | Mở `.ipa/.tipa/.deb/.mobileconfig` từ danh sách tệp | 0.39 | 🟡 | nút “Cài ứng dụng” sẽ không tự thử trên máy |
| 39-04 | Kiểm tra cập nhật | 0.39 | 🟡 | chờ cài lên máy |
| 39-05 | Giữ màn hình sáng khi ứng dụng đóng (`no_idle`, `device.reset_idle`) | 0.39 | 🟡 | cách làm đã thử trên máy với tự khoá 30 giây |
| 39-06 | Tự chạy lại script khi dịch vụ hỏng (`script_on_daemon`) | 0.39 | 🟡 | chờ cài lên máy |
| 39-07 | `sys.task`: `getpid`, `set_args`, `set_exe_path` | 0.39 | 🟡 | câu trả lời lấy từ bản gốc |
| 39-08 | Cửa sổ script khi có ứng dụng khác phủ mờ màn hình | 0.39 | 🟡 | |
| 39-11 | Thứ tự nút của menu phím âm lượng khi hệ thống vẽ hộp | 0.39 | 🟡 | sửa sau bản đang cài |
| 39-09 | Module `unix` đủ 548 tên (đang thiếu 76 hàm, 220 hằng số) | 0.39 | 🔧 | nhánh `task/unix`, đã viết, chờ gộp |
| 39-10 | Module `openssl` đủ 191 hàm (đang thiếu 117) | 0.39 | 🟡 | nhánh `task/openssl`, xong trên PC, chờ gộp và dựng |
| 39-12 | Soát lỗi mã 0.38 và 0.39 | 0.39 | 🔧 | nhánh `task/review39` |
| 39-13 | Rà 689 lệnh trong tài liệu gốc | 0.39 | 🔧 | nhánh `task/handbook` |
| T-01 | Respring, tắt mở nguồn, máy không jailbreak, iPad, chữ cỡ lớn, `device.turn_off_vpn` | — | ⏳ | chưa thử |
| X-01 | Mã hoá `.xxt`, `app.inject`, `app.mem_*`, `app.set_tcc`, `alerthelper`, chặn hộp thoại iOS 12 | — | ⛔ | lý do ở `docs/GAP-AUDIT.md` |

## 2. Đã xong gần đây

| Mã | Việc | Bản | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| 38-01 | Script, web, lịch, phím âm lượng chạy trong tiến trình nền; vuốt đóng ứng dụng không dừng gì | 0.38 | ✅ | 14 bài kiểm trên máy khi ứng dụng đóng; `docs/SERVICE.md` |
| 38-02 | Tiến trình nền hỏng thì tự dựng lại | 0.38 | ✅ | 1,5 giây sau khi bị tắt ngang |
| 38-03 | Lịch chạy đúng giờ khi ứng dụng đóng | 0.38 | ✅ | mỗi phút một lần, 3 lần liền |
| 38-04 | Web trả lời khi khoá màn hình | 0.38 | ✅ | 2.586 lần hỏi trong 150 giây, không mất lần nào |
| 38-05 | Cập nhật bản mới không cần mở ứng dụng | 0.38 | ✅ | web gián đoạn vài giây |
| 38-06 | `app.front_bid` sai trong script nền | 0.38 | ✅ | |
| 38-07 | `device.mute_on`, `device.set_volume`, `device.volume` ngoài ứng dụng | 0.38 | ✅ | |
| 38-08 | Ô nhập chữ của script khi ứng dụng đóng | 0.38 | ✅ | hộp hỏi hiện sau khoảng 1,3 giây |
| 38-09 | Máy khách chờ đóng kết nối mất 2 giây mỗi lệnh | 0.38 | ✅ | còn 0,1 giây |
| 37-01 | Web điều khiển gọn lại trong một khung, các lỗi ghi đè tệp | 0.37 | ✅ | 25 bước dùng thật trên máy |

## 3. Lịch sử theo bản

Phần này do `python3 scripts/fixlog.py` tạo từ `CHANGELOG.md`.

<!-- lich su: bat dau -->
| Bản | Ngày | Số mục | Nội dung chính | Commit |
|---|---|---:|---|---|
| 0.39 | 2026-12-25 | 10 | Thêm những gì bản gốc có mà XtouchPR còn thiếu; Sửa | f536d37 |
| 0.38 | 2026-12-25 | 12 | Chạy nền thật như bản gốc |  |
| 0.37 | 2026-12-25 | 14 | Web điều khiển: gọn và dễ dùng hơn; Sửa lỗi của web điều khiển | aa757d2 |
| 0.36 | 2026-12-25 | 2 | Thêm | 678d87a |
| 0.35 | 2026-12-25 | 8 | Sửa lỗi | d3af931 |
| 0.34 | 2026-12-25 | 2 | Sửa lỗi; Nhanh hơn | 7d04b11 |
| 0.33 | 2026-12-25 | 2 | Thêm | 05f64ea |
| 0.32 | 2026-12-25 | 7 | Sửa lỗi; Khớp bản gốc; Nhanh hơn | b28251a |
| 0.31 | 2026-12-25 | 6 | Sửa sau khi chạy thử và đọc lại mã | d89a7ab |
| 0.30 | 2026-12-25 | 9 | Mạng (so từng byte gửi đi); Script và hộp thoại | 2269616 |
| 0.29 | 2026-12-25 | 26 | Chạy và dừng script; Màn hình, ảnh, màu; Chạm và phím (so từng sự kiện); Mô hình; Tệp và hệ thống (so cả những gì còn lại trên đĩa); Điều khiển từ xa; Trình soạn thảo và nhật ký | c69debd |
| 0.28 | 2026-12-24 | 2 | Khớp bản gốc | c26bcc9 |
| 0.27 | 2026-12-24 | 11 | Khớp bản gốc (ghi lại từng sự kiện chạm trên iPhone với cả hai bản); Cải thiện | 8deec97 |
| 0.26 | 2026-12-24 | 1 | Thêm | 3844bbd |
| 0.25 | 2026-12-24 | 5 | Khớp bản gốc; Sửa lỗi | 12080b2 |
| 0.24 | 2026-12-24 | 4 | Thêm; Khớp bản gốc | 089787a |
| 0.23 | 2026-12-24 | 8 | Khớp bản gốc; Nhanh hơn | 30878e4 |
| 0.22 | 2026-12-24 | 3 |  | 27da04e |
| 0.21 | 2026-12-24 | 4 |  | bf0d74d |
| 0.20 | 2026-12-24 | 10 | Sửa lỗi nghiêm trọng; Khớp bản gốc | 82a4e45 |
| 0.19 | 2026-12-24 | 1 |  | cbf321f |
| 0.18 | 2026-12-24 | 2 |  | faf46a6 |
| 0.17 | 2026-12-24 | 7 |  | 17d37c4 |
| 0.16 | 2026-12-24 | 1 |  | d3efcb2 |
| 0.15 | 2026-12-24 | 5 |  | a40934f |
| 0.14 | 2026-12-23 | 3 |  | 0cfdbb4 |
| 0.13 | 2026-12-23 | 5 |  | 322441e |
| 0.12 | 2026-12-23 | 11 |  | 2c7dfca |
| 0.11 | 2026-12-23 | 6 |  | 46cae66 |
| 0.10 | 2026-12-23 | 13 |  | d91b692 |
| 0.9 | 2026-12-23 | 21 |  | ebb16cd |
| 0.8 | 2026-12-23 | 7 |  | 38b42f3 |
| 0.7 | 2026-12-23 | 8 | Mới; Đổi hành vi theo kết quả đo ở bản gốc; Nhanh hơn | 197f8af |
<!-- lich su: het -->
