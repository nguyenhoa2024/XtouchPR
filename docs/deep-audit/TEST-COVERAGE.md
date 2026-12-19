# Test Coverage (DEEP AUDIT V5)

> 2026-12-19 · **10 file test C** (1869 dòng) + swiftparse 42 file + ASan/UBSan. `bash tests/run-automation.sh` = **12 nhóm PASS**. hoststub KHÔNG tính là native; swiftparse KHÔNG tính compile/link (chỉ cú pháp). device-tested=0.

## Bộ test (12 nhóm)
| Test | Phủ | Loại |
|---|---|---|
| auto.c | engine cơ bản touch/key/screen/sys, vòng đời moc_auto_run | smoke/integration |
| stop.c | dừng giữa chừng (hook should_stop) | cancellation |
| mem.c | ngân sách bộ nhớ ảnh, GC | resource-exhaustion |
| dataapi.c | json/utils/sys/crypto.digest/base64/require(lfs,posix,socket-fail)/hmac*/random/gen_uuid + biên | boundary + API-compat + module-loading |
| fileapi.c | file.* read/write/append/lines/crc/sha + đường dẫn | invalid-input + boundary |
| cvapi.c | cv.* qua host ref (cvt_color/threshold/bitwise/morphology/canny/match_template/min_max_loc/rectangle/set_to/put_text) | functional |
| **imgops.c** | **cv mở rộng V5** (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map) + crypto.hmac vector RFC + crypto.random | boundary + property + functional |
| zipapi.c | zip open/add/add_file/count/name/size/read/extract + **UTF-8 filename/CRC/archive hỏng/zip-slip/ngân sách sát biên** (-DMOC_TEST_ZIP_LIMITS 4/8MiB) | fuzz + corrupted-recovery + large-file |
| stress.c | ép cv/zip/image/json/base64 trường hợp xấu — báo lỗi gọn, không sập | fuzz + invalid-input |
| apicover.c | thread/timer/clipboard/pasteboard/dialog/plist/device | coverage |
| strict compile | `-Wall -Wextra -Werror` engine | compile-safety |
| swiftparse | 42 file Swift `swiftc -parse` | syntax (KHÔNG phải compile/link) |

## Loại test theo directive §6
| Loại yêu cầu | Phủ | Ở đâu |
|---|---|---|
| Boundary | ✅ | dataapi/imgops (kích thước 0/âm/tràn, crop ngoài biên, warp suy biến) |
| Property-based | ✅ một phần | imgops (blur đồng nhất→giữ, histogram tổng=pixel, normalize min/max, HMAC vector RFC) |
| Fuzz (dữ liệu local) | ✅ | stress.c + zipapi (archive hỏng) |
| Invalid input | ✅ | stress/dataapi/imgops |
| UTF-8 | ✅ | dataapi (base64 UTF-8 roundtrip), zipapi (tên UTF-8) |
| Memory alloc failure | ✅ một phần | mem.c (ngân sách), img_create trả NULL path |
| Large file | ✅ | zipapi (ngân sách sát biên) |
| Resource exhaustion | ✅ | mem.c + ZIP/IMG budgets |
| Concurrent | ⚠️ | engine chạy Lua 1 luồng/queue; thread=coroutine hợp tác (apicover). Đa luồng thật = thiết bị |
| Cancellation | ✅ | stop.c |
| Long-running | ⚠️ một phần | stress lặp; 24h thật = thiết bị |
| API compatibility | ✅ | cvapi/imgops/dataapi khẳng định chữ ký+trả về |
| Module loading | ✅ | dataapi (require lfs/posix thật load + socket OOS lỗi + fcntl lỗi) |
| Startup recovery | ⚠️ | engine khởi tạo lại mỗi run; recovery cấu hình hỏng = Swift host (Scheduler tasksUnreadable) |
| Corrupted config recovery | ✅ một phần | zipapi (archive hỏng), Scheduler decode-fail guard (Swift) |

## Công cụ
- ASan + UBSan: imgops/zipapi/stress/dataapi/cvapi → **0 leak, 0 UB** (chạy `-fsanitize=address,undefined`).
- Chưa chạy được (cần thiết bị): Instruments leak thật, Thread Sanitizer trên luồng thật, long-run 24h, đo RAM/CPU → `PERFORMANCE-AUDIT.md`, `09-DEVICE-TEST-PLAN.md`.

## Khoảng trống test (trung thực)
Concurrent/long-running/startup-recovery device-level + native XCTest (viết ở `tests/native/`, CHƯA chạy vì thiếu Xcode) → `FINAL-BLOCKERS.md`.
