# Kiểm toán engine C + CvBridge.mm + Lua API (phần Claude)

> Ngày 2026-12-19. Phạm vi: `iOS/AutoBridge.c`, `iOS/Bridge.c`, `iOS/HID.c`, `iOS/CvBridge.mm`, `Lua/*`, `tests/*`. (Tầng Swift do Codex kiểm — `docs/AUDIT-CODEX.md`.)

## Phương pháp
- Biên dịch chặt `-Wall -Wextra -Werror` cho `AutoBridge.c` (PASS).
- Chạy test dưới **AddressSanitizer + UndefinedBehaviorSanitizer** (gcc): `cvapi`, `dataapi`, `fileapi`, `auto`.
- Rà thủ công: sở hữu bộ nhớ host↔engine, kiểm biên mảng phẳng, an toàn `__gc`, tràn số.
- `CvBridge.mm`: nhánh stub syntax-check C++ (`-Wall -Wextra`); nhánh OpenCV đọc-soát theo API C++ (CHƯA compile — thiếu macOS/OpenCV).

## Lỗi đã vá
1. **`AutoBridge.c` `utils.base64_decode` — UB dịch trái tràn `int`.** UBSan: `left shift of 272634047 by 6 places cannot be represented in type 'int'`. `acc` tích luỹ bit không giới hạn. **Vá**: `acc` → `unsigned` + mask bỏ bit đã tiêu thụ (`acc &= (1u<<bits)-1`). Kết quả decode không đổi; hết UB.
2. **`cv_push_owned` → rò buffer nếu Lua OOM longjmp** (đợt 7, theo review Codex): tách `cv_new_empty` (tạo ud rỗng trước khi gọi host) + `cv_fill_owned`. Đã vá ở commit trước.

## Đã kiểm — KHÔNG thấy lỗi
- **cv.* (20 hàm)**: ASan sạch (không leak/overflow). `cv_fill_owned` chỉ gán `rgba` khi thành công; thất bại → `free`+`nil,err`, `im->rgba=NULL` nên `__gc` không double-free.
- **`l_cv_find_contours`**: parse mảng phẳng `[N,len,x,y,...]` có **kiểm biên chặt** (`idx>=n`, `len<0`, `idx+len*2>n`) trước mỗi lần đọc → không đọc lố.
- **`contour_area` (shoelace) / `bounding_rect`**: thuần C trên bảng điểm; `lua_rawlen`+`lua_rawgeti` an toàn; không cấp phát.
- **`img_create` / image ops / find_color / find_image / ocr marshaling**: ASan `auto` sạch; ngân sách `IMG_MAX_BYTES`/`IMG_RUN_BUDGET` chặn tràn.
- **json/file/sys POSIX**: ASan `dataapi`/`fileapi` sạch.
- **`moc_host_cv_*` tham chiếu (hoststub.c)**: chỉ dùng cho TEST Linux — không phải OpenCV thật (ghi rõ).

## Chưa kiểm được (giới hạn môi trường)
- Nhánh OpenCV của `CvBridge.mm`: cần macOS + `opencv2.xcframework` để biên dịch/chạy; so khớp oracle `opencv-python` trên thiết bị (`docs/apple-submission/09-DEVICE-TEST-PLAN.md §3`).
- `HID.c` bơm sự kiện: cần entitlement + thiết bị.
- Rò bộ nhớ dài hạn / hiệu năng cv trên ảnh lớn: cần Instruments trên thiết bị.

## Kết luận
Engine C **memory-safe** dưới ASan+UBSan cho mọi test chạy được trên Linux; 1 UB thật đã vá. Bridge OpenCV đúng hợp đồng (Codex xác nhận 8/8 + 2 hàm mới). **device-tested = 0.**
