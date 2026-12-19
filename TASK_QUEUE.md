# TASK_QUEUE — XtouchPR (chế độ thực thi liên tục)

> Hàng đợi công việc khả thi. Trạng thái: ⬜ chưa làm · 🔄 đang làm · ✅ xong (test+Codex hội tụ) · ⛔ BLOCKER (ghi lý do, bỏ qua, làm tiếp).
> Mẫu số parity = bản gốc ≥269 (xem docs/API-PARITY-MATRIX.md). Cập nhật PROGRESS.md sau mỗi module.

## A. API Lua khả thi còn thiếu (~141)
- ✅ A1 file line-ops (get_lines/line_count/get_line/set_line/insert_line/remove_line/find/is_link)
- ✅ A2 file metadata (md5/sha1/sha256/crc32/name/dir/ext/base/mode/mtime/type)
- ✅ A3 sys POSIX (free_disk_space/getpid/getppid/realpath/utsname)
- 🔄 A4 http variants (put/delete/head) + screen.get_color_rgb alias
- ⬜ A5 string extras (pure Lua, testable): reverse/upper/lower có sẵn → thêm explode/count/capitalize/title/starts/ends đã có; rà tên gốc
- ⬜ A6 json variants (encode pretty / null handling) nếu khớp gốc
- ⬜ A7 screen host metrics (scale_factor/logical/rotate_xy) — cần host hook (I&U)
- ⬜ A8 image variants (png/load_data/new_text_image/width/height) — cần host decode/encode (I&U)
- ⬜ A9 device host đọc thêm (những cái công khai còn thiếu) (I&U)
- ⬜ A10 app host công khai còn thiếu (bundle_path/data_path/is_front…) — phần công khai (I&U)
- ⬜ A11 dialog variants (I&U)
- ⬜ A12 plist read/write (parser — đánh giá độ rủi ro; có thể BLOCKER nếu quá phức tạp)
- ⬜ A13 touch/key phần state không cần HID (nếu có) — phần lớn chờ quyền
- ❌ http.lua (chạy code tải về) — KHÔNG làm: rủi ro bảo mật (chạy mã từ xa)

## B. Nhóm Platform/Private (~30) — rà soát + phương án thay thế
- ⬜ B1 docs/PLATFORM-PRIVATE-AUDIT.md: từng hàm (device toggle, định danh, app mem_*, run/kill) + API công khai thay thế / kết luận "không có cơ chế công khai"

## C. Chức năng chờ quyền — hoàn thiện phần source độc lập
- ⬜ C1 touch/key: interface + xử lý thiếu quyền (đã có host hook) — rà soát hoàn thiện
- ⬜ C2 screen chụp toàn màn hình: interface rõ, degrade an toàn (source giữ)

## D. Hạng mục ứng dụng lớn
- ⬜ D1 AppIcon chính thức (tự thiết kế, asset catalog đủ size, wire project.yml)
- ⬜ D2 HTTPS Web Control (TLS qua Network.framework + cert test tself-signed + cơ chế nạp cert)
- ⬜ D3 Tương thích iOS 15 (hạ deployment target + guard API iOS16: NavigationStack/.scrollContentBackground…)
- ⬜ D4 Rà soát toàn bộ UI/UX
- ⬜ D5 Rà soát Engine / Widget / Scheduler
- ⬜ D6 Build configuration (đã đổi PRODUCT_NAME; rà soát còn lại)

## E. Kiểm thử & tối ưu
- 🔄 E1 Regression sau mỗi module (đang duy trì: ALL PASS)
- 🔄 E2 Codex review chéo mỗi commit (đang duy trì)
- ⬜ E3 Rà soát hiệu năng/bộ nhớ tổng thể (tĩnh — Instruments cần thiết bị)

## Điều kiện DỪNG
Hết A–E khả thi · Codex audit · regression PASS · không lỗi nghiêm trọng tồn · hoặc BLOCKER thực sự (ghi nhận, làm tiếp phần khác).
