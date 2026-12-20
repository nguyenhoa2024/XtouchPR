# 09 · Kế hoạch 24 bài trên iPhone · 0/24

Chưa chạy bài nào. Dùng [runbook](../BUILD-RUNBOOK.md), iOS 15 và bản mới,
fixture tổng hợp trong app, ghi OS/model/commit, loại ID, cookie và dữ liệu cá nhân.
Thiếu điều kiện ghi BLOCKED. Chỉ PASS khi đạt toàn bộ tiêu chí trên các máy chỉ định,
sai bất kỳ tiêu chí nào là FAIL. Crash luôn FAIL, giữ .ips và dSYM cục bộ.
Bài 1–18 giữ thứ tự cũ. Bài 19–24 theo [ngân sách](../BENCHMARK-PLAN.md).

|#|Điều kiện|Đầu vào|Mong đợi|Tiêu chí PASS/FAIL|Log & chẩn đoán|Xử lý lỗi|RAM và CPU|
|---|---|---|---|---|---|---|---|
|1|Mac, profile hợp lệ|Moc overlay Debug|App ký kèm widget|Build, bundle và codesign exit 0|native.log, kết quả verify|Đối chiếu slice và profile từng target|Mac, toàn build|
|2|Cài app bài 1|Mở từ Home 3 lần|UI phản hồi|3/3 mở, không treo|Console, .ips|Symbolicate, kiểm init và framework|UI, mỗi lần mở|
|3|Documents trống dành cho test|abc và 3 byte có NUL, liệt kê, copy, move, ZIP|Đọc lại nguyên vẹn|Byte khớp, nguồn move biến mất, chỉ thư mục thử đổi|Danh sách, size, CRC|Kiểm đường dẫn và dung lượng|Trước, trong và sau thao tác|
|4|Tab Tự động hóa|tests/device/selftest.lua|JSON 42, trim abc, pixel 10, SHA256 abc, zip abc, resize 4|Có TOTAL, 0 FAIL, đủ probe|Log và regression Linux|Tách lỗi host khỏi Lua bằng fixture giống nhau|Trước, trong và sau thao tác|
|5|LAN riêng, TLS, danh tính test|P12 sai rồi đúng, lưu và chạy return 7, đợi 2 giờ|Sai không mở listener, đúng chạy, phiên hết hạn|Không fallback, kết quả 7, cần đăng nhập lại|Trạng thái listener, mã HTTP|Kiểm chuỗi tin cậy, TTL và role|Từng pha và chờ TTL|
|6|HTTPS fixture nội bộ tin cậy|GET, POST abc, tải 1 KiB, delay 5 s với timeout 1 s|Echo, file đúng, timeout|200, byte khớp, request trễ trả lỗi trước 5 s|Mã và thời gian|Kiểm ATS, deadline, hủy task|Trước, trong và sau thao tác|
|7|Clipboard thử, đồng ý UI|abc, dialog xác nhận, device và app info|Đọc đúng và UI đóng|abc, đúng nút, model và bundle khớp|Kiểu trả về, ảnh UI giả lập dữ liệu|Kiểm main queue và quyền dán|Trước, trong và sau thao tác|
|8|E1 được duyệt, canvas trong app|tap và down/move/up tại 100,200 px|Điểm đúng|Sai số ≤2 px, có up|Tọa độ, scale|Kiểm chuyển đổi nativeBounds|Trước, trong và sau thao tác|
|9|E1, canvas hai điểm|Hai ngón kéo song song 100 px rồi swipe|Hai đường riêng|Không rớt ID, đủ kết thúc|Trace pha và ID ngón|Kiểm ánh xạ và cleanup|Trước, trong và sau thao tác|
|10|E1, ô nhập thử trong app|Macro phím hỗ trợ, nhập abc và xóa cuối|Còn ab|Đúng thứ tự, không kẹt phím|Chuỗi sự kiện thử|Kiểm layout, mapping và release|Trước, trong và sau thao tác|
|11|E1, Instruments|1000 tap trên canvas|Ổn định|Đủ 1000, 0 leak, p95 100 cuối ≤1,2 lần 100 đầu|Leaks, thời gian|Rà vòng đời sự kiện, chia lô|Đầu/cuối 100 tap|
|12|E2 và backend toàn màn hình được phép|Bảng màu toàn màn hình của app, hai hướng|Ảnh đúng pixel|Kích thước đúng hướng, RGB lệch ≤2, có bằng chứng backend toàn màn hình|Kích thước, mẫu RGB|Kiểm orientation, chỉ capture cửa sổ vẫn BLOCKED|Trước, trong và sau thao tác|
|13|Như 12|Ô đỏ và mẫu duy nhất tại mốc biết trước, 30 frame|find_color và find_image đúng|Sai ≤1 px, ≥10 fps|Tọa độ và ms/frame|Kiểm cache frame và hệ tọa độ|Mỗi 10 frame|
|14|E2, Allocations|100 snapshot và ảnh vượt 64 MiB|Thu hồi, từ chối ảnh quá lớn|Ảnh ≤64 MiB, tổng ảnh engine ≤128 MiB, không leak|VM, native bytes|Kiểm free và giới hạn trước cấp phát|Mỗi 10 frame|
|15|OpenCV 4.10, oracle cùng bản|Bàn cờ xám, threshold 100, Canny 50/150|Khớp ảnh vàng|0 pixel lệch với cùng border và mode|Diff từng bước|Kiểm RGBA và ngưỡng|Trước, trong và sau thao tác|
|16|OpenCV, oracle|Mẫu 2×2 duy nhất tại (3,3) như cvapi.c|match_template và cực đại bản đồ trùng|Đúng (3,3) hệ 1-based, score >0,99|Score và min_max_loc|Kiểm offset và phương pháp|Trước, trong và sau thao tác|
|17|OpenCV, oracle|Dấu cộng 3×3, morphology open và AND/OR/XOR|Khớp mask chuẩn|0 byte lệch cùng kernel|Diff mask và alpha|Kiểm kernel, border, kênh|Trước, trong và sau thao tác|
|18|Hai build cùng cấu hình có và thiếu CV|Đo du và footprint sau lần gọi CV đầu|Chi phí trong ngân sách|Đề xuất tăng ≤100 MiB bundle, tổng peak ≤250 MiB|du, VM Tracker|Kiểm module và framework trùng|Hai build, trước/sau CV|
|19|Vision, XCTest, trang chuẩn|Bộ OCR benchmark và trang trắng|UTF-8 đúng, nhanh|p95 ≤1 s, CER EN ≤2%, khác ≤5%, đạt control|Revision, CER, ms|Kiểm locale và scale, tách capture|Mỗi lượt, bỏ warmup|
|20|Native CV, ảnh 1080p|perf.lua edges và ảnh nhiễu chuẩn|Canny khớp|p5 ≥10 fps và diff 0|ms, ảnh sai khác|Profile từng phép|Mỗi lượt, bỏ warmup|
|21|State Lua mới, module local|10 module preload 4 KiB, require hai lần|Cache giữ cùng bảng|p95 ≤100 ms gồm init, identity đúng|Trace init/require|Kiểm loader và package.loaded|Mỗi lượt, bỏ warmup|
|22|ZIPFoundation, đủ đĩa|bench.zip 100×256 KiB|Giải nén đúng|p5 ≥20 MiB/s, đủ 100 file khớp|ms, count, CRC|Kiểm codec, dung lượng, budget|Mỗi lượt, bỏ warmup|
|23|Instruments App Launch|10 lần mở sau terminate|UI tương tác được|p95 ≤3 s|Launch trace, đánh dấu sau reboot|Rà I/O trên main|UI, mỗi lần mở|
|24|Allocations, VM, Time Profiler|5 phút xen kẽ OCR/CV, nghỉ 30 s|RAM hồi phục|Peak ≤250 MiB, tăng idle ≤15 MiB, CPU trung bình ≤200%|Footprint, CPU, thermal|Khoanh vùng frame và buffer tồn đọng|profile24.lua + Instruments|

### Thu số liệu cho từng hàng

- Bài 1 dùng /usr/bin/time -l trên Mac ghi maximum RSS, user/system và wall time.
  Bài 2–24 dùng Instruments VM Tracker/Allocations và Time Profiler trên tiến trình
  Moc. Đánh dấu khoảng trong cột cuối, ghi baseline, peak và sau nghỉ 30 s
  (physical footprint MiB), CPU trung bình và đỉnh (100% là một lõi), thermal.
  Với bài 5 lấy mẫu đầu/cuối thời gian chờ. Tách lượt đo hiệu năng khỏi lượt
  kiểm leak. Không áp ngưỡng bài 24 cho các bài chỉ thu đường cơ sở.
- Lưu cục bộ mỗi lượt theo mẫu
  `case,commit,model,os,backend,run,elapsed_ms,base_MiB,peak_MiB,idle_MiB,cpu_mean_pct,cpu_peak_pct,thermal,result,trace`.
  Thiếu trace bắt buộc hoặc fixture ghi BLOCKED và chạy lại sau khi bổ sung.
  Giữ log FAIL khi tái thử, không ghi nội dung màn hình vào log.
- Bài 24 chạy riêng tests/device/profile24.lua với UI tổng hợp, CV native và
  capture được phép. Script xen kẽ OCR và Canny 1080p, thu RSS mẫu khoảng 5 s,
  thu gom Lua sau từng vòng. Giữ Instruments thêm 30 s sau khi Lua kết thúc.
  Peak RSS lấy mẫu có thể bỏ sót đỉnh và khác physical footprint.
  Dùng trace cho tiêu chí bài 24, không suy CPU từ sys.tick. Nếu lỗi, đối chiếu
  số vòng cuối với trace, tách OCR và edges trong perf.lua để khoanh vùng.
