# 09 · Kế hoạch 24 bài trên iPhone · 0/24

Chưa chạy bài nào. Dùng [runbook](../BUILD-RUNBOOK.md), iOS 15 và bản mới,
fixture tổng hợp trong app, ghi OS/model/commit, loại ID, cookie và dữ liệu cá nhân.
Thiếu điều kiện ghi BLOCKED. Chỉ PASS khi đạt toàn bộ tiêu chí trên các máy chỉ định,
sai bất kỳ tiêu chí nào là FAIL. Crash luôn FAIL, giữ .ips và dSYM cục bộ.
Bài 1–18 giữ thứ tự cũ. Bài 19–24 theo [ngân sách](../BENCHMARK-PLAN.md).

|#|Điều kiện|Đầu vào|Mong đợi|Tiêu chí PASS/FAIL|Log & chẩn đoán|Xử lý lỗi|
|---|---|---|---|---|---|---|
|1|Mac, profile hợp lệ|Moc overlay Debug|App ký kèm widget|Build, bundle và codesign exit 0|native.log, kết quả verify|Đối chiếu slice và profile từng target|
|2|Cài app bài 1|Mở từ Home 3 lần|UI phản hồi|3/3 mở, không treo|Console, .ips|Symbolicate, kiểm init và framework|
|3|Documents trống dành cho test|abc và 3 byte có NUL, liệt kê, copy, move, ZIP|Đọc lại nguyên vẹn|Byte khớp, nguồn move biến mất, chỉ thư mục thử đổi|Danh sách, size, CRC|Kiểm đường dẫn và dung lượng|
|4|Tab Tự động hóa|tests/device/selftest.lua|JSON 42, trim abc, pixel 10, SHA256 abc, zip abc, resize 4|Có TOTAL, 0 FAIL, đủ probe|Log và regression Linux|Tách lỗi host khỏi Lua bằng fixture giống nhau|
|5|LAN riêng, TLS, danh tính test|P12 sai rồi đúng, lưu và chạy return 7, đợi 2 giờ|Sai không mở listener, đúng chạy, phiên hết hạn|Không fallback, kết quả 7, cần đăng nhập lại|Trạng thái listener, mã HTTP|Kiểm chuỗi tin cậy, TTL và role|
|6|HTTPS fixture nội bộ tin cậy|GET, POST abc, tải 1 KiB, delay 5 s với timeout 1 s|Echo, file đúng, timeout|200, byte khớp, request trễ trả lỗi trước 5 s|Mã và thời gian|Kiểm ATS, deadline, hủy task|
|7|Clipboard thử, đồng ý UI|abc, dialog xác nhận, device và app info|Đọc đúng và UI đóng|abc, đúng nút, model và bundle khớp|Kiểu trả về, ảnh UI giả lập dữ liệu|Kiểm main queue và quyền dán|
|8|E1 được duyệt, canvas trong app|tap và down/move/up tại 100,200 px|Điểm đúng|Sai số ≤2 px, có up|Tọa độ, scale|Kiểm chuyển đổi nativeBounds|
|9|E1, canvas hai điểm|Hai ngón kéo song song 100 px rồi swipe|Hai đường riêng|Không rớt ID, đủ kết thúc|Trace pha và ID ngón|Kiểm ánh xạ và cleanup|
|10|E1, ô nhập thử trong app|Macro phím hỗ trợ, nhập abc và xóa cuối|Còn ab|Đúng thứ tự, không kẹt phím|Chuỗi sự kiện thử|Kiểm layout, mapping và release|
|11|E1, Instruments|1000 tap trên canvas|Ổn định|Đủ 1000, 0 leak, p95 100 cuối ≤1,2 lần 100 đầu|Leaks, thời gian|Rà vòng đời sự kiện, chia lô|
|12|E2 và backend toàn màn hình được phép|Bảng màu toàn màn hình của app, hai hướng|Ảnh đúng pixel|Kích thước đúng hướng, RGB lệch ≤2, có bằng chứng backend toàn màn hình|Kích thước, mẫu RGB|Kiểm orientation, chỉ capture cửa sổ vẫn BLOCKED|
|13|Như 12|Ô đỏ và mẫu duy nhất tại mốc biết trước, 30 frame|find_color và find_image đúng|Sai ≤1 px, ≥10 fps|Tọa độ và ms/frame|Kiểm cache frame và hệ tọa độ|
|14|E2, Allocations|100 snapshot và ảnh vượt 64 MiB|Thu hồi, từ chối ảnh quá lớn|Ảnh ≤64 MiB, tổng ảnh engine ≤128 MiB, không leak|VM, native bytes|Kiểm free và giới hạn trước cấp phát|
|15|OpenCV 4.10, oracle cùng bản|Bàn cờ xám, threshold 100, Canny 50/150|Khớp ảnh vàng|0 pixel lệch với cùng border và mode|Diff từng bước|Kiểm RGBA và ngưỡng|
|16|OpenCV, oracle|Mẫu 2×2 duy nhất tại (3,3) như cvapi.c|match_template và cực đại bản đồ trùng|Đúng (3,3) hệ 1-based, score >0,99|Score và min_max_loc|Kiểm offset và phương pháp|
|17|OpenCV, oracle|Dấu cộng 3×3, morphology open và AND/OR/XOR|Khớp mask chuẩn|0 byte lệch cùng kernel|Diff mask và alpha|Kiểm kernel, border, kênh|
|18|Hai build cùng cấu hình có và thiếu CV|Đo du và footprint sau lần gọi CV đầu|Chi phí trong ngân sách|Đề xuất tăng ≤100 MiB bundle, tổng peak ≤250 MiB|du, VM Tracker|Kiểm module và framework trùng|
|19|Vision, XCTest, trang chuẩn|Bộ OCR benchmark và trang trắng|UTF-8 đúng, nhanh|p95 ≤1 s, CER EN ≤2%, khác ≤5%, đạt control|Revision, CER, ms|Kiểm locale và scale, tách capture|
|20|Native CV, ảnh 1080p|perf.lua edges và ảnh nhiễu chuẩn|Canny khớp|p5 ≥10 fps và diff 0|ms, ảnh sai khác|Profile từng phép|
|21|State Lua mới, module local|10 module preload 4 KiB, require hai lần|Cache giữ cùng bảng|p95 ≤100 ms gồm init, identity đúng|Trace init/require|Kiểm loader và package.loaded|
|22|ZIPFoundation, đủ đĩa|bench.zip 100×256 KiB|Giải nén đúng|p5 ≥20 MiB/s, đủ 100 file khớp|ms, count, CRC|Kiểm codec, dung lượng, budget|
|23|Instruments App Launch|10 lần mở sau terminate|UI tương tác được|p95 ≤3 s|Launch trace, đánh dấu sau reboot|Rà I/O trên main|
|24|Allocations, VM, Time Profiler|5 phút xen kẽ OCR/CV, nghỉ 30 s|RAM hồi phục|Peak ≤250 MiB, tăng idle ≤15 MiB, CPU trung bình ≤200%|Footprint, CPU, thermal|Khoanh vùng frame và buffer tồn đọng|
