# V6 · Vòng đời Lua trên Linux

Chạy từ gốc repo bằng `bash tests/run-automation.sh`. Để lặp lại riêng bản sanitizer:

```bash
(
  set -eu
  d=$(mktemp -d)
  trap 'rm -f "$d/stability"; rmdir "$d"' EXIT
  clang -std=c11 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all \
    -I Lua -I iOS tests/stability.c iOS/AutoBridge.c tests/hoststub.c \
    Lua/*.c Lua/lpeg/*.c -lm -o "$d/stability"
  ASAN_OPTIONS=detect_leaks=1 "$d/stability"
)
```

Sau 1.024 lần làm nóng để bộ cấp phát và vùng cách ly ASan ổn định, đo RSS
từ /proc/self/statm ở hai đầu 2.000 lần gọi moc_auto_run độc lập. Mỗi lần
kiểm global sạch, JSON, bảng, chuỗi và chuyển ảnh 2×2 sang xám. Ngưỡng tăng
32 MiB tương ứng khoảng 16 KiB mỗi lần. Phép đo chỉ phát hiện tăng trưởng
lớn sau khởi động, không đo đỉnh RAM. Ngoài Linux bỏ qua phép đo RSS.

| Linux | Trước (KiB) | Sau (KiB) | Chênh lệch (KiB) |
|---|---:|---:|---:|
| cc -O1 | 3116 | 3116 | 0 |
| Clang ASan + UBSan | 412956 | 412428 | -528 |

Cả hai PASS. Sanitizer thoát 0, không báo leak, UAF hay UB. Không phát hiện
lỗi engine cần vá. Phạm vi còn gồm:

- 10 chu kỳ dừng vòng vô hạn ở lần kiểm thứ tư và lỗi syntax, runtime, error().
  Mỗi lỗi được kiểm mã trả về, nội dung và chạy ngay VM mới.
- 256 coroutine × 20 lượt xen kẽ, gọi timer.tick mỗi lượt. 128 kết thúc,
  128 còn suspended khi đóng VM. Timer đồng bộ, coroutine hợp tác. Watchdog
  180 giây cho tiến trình. Chưa kiểm đua dữ liệu giữa các luồng native.
- Bảng 1.024 đoạn chuỗi ghép thành 1 MiB qua JSON, plist XML và ZIP STORE
  bằng hoststub. Từ chối chuỗi 257 MiB trên giới hạn Lua 256 MiB.
- Đệ quy không tối ưu đuôi gây stack overflow có kiểm soát. Bảng sâu 2.000
  tầng vượt MOC_JSON_MAXDEPTH 200 (json_enc có lua_checkstack) và giới hạn
  XML plist 64. assert chuyển nil, err của plist.encode thành lỗi Lua để
  kiểm thông điệp. Mỗi trường hợp đều chạy lại script tốt ngay sau đó.
