# 17 — Test Report (báo cáo kiểm thử)

> XtouchPR · HEAD sau merge final · 2026-12-20. Kiểm thử THỰC TẾ trên Linux (Ubuntu). **Device test = 0/24** (chưa chạy iPhone).

## 1. Regression — `bash tests/run-automation.sh` → **PASS, exit 0**
15 nhóm chức năng + strict-compile + on-device-syntax (17 dòng `PASS:`):
1. engine tap/swipe/key/screen/sys + find_color/is_colors/find_image/ocr/wait_color/tap_color
2. stop flag ngắt vòng lặp vô hạn
3. trần RAM từ chối phình bộ nhớ, không crash
4. json encode/decode + base64 + sys.rnd/time/clock
5. file read/write/append/exists/size/list/mkdir/remove + string ops
6. cv cvt_color/threshold/in_range/bitwise/morphology/canny/match_template/min_max_loc/rectangle/set_to/put_text
7. zip open/add/add_file/count/name/size/read/extract + CHẶN zip-slip + đóng an toàn (STORE object-model)
8. stress biên cv/zip/image/json/base64 (không crash, lỗi gọn)
9. coverage thread/timer/clipboard/pasteboard/dialog/plist/device
10. cv mở rộng (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map) + crypto.hmac/random
11. lpeg require/match/capture/grammar/UTF-8 + module re
12. plist binary/XML encode+decode + round-trip + differential plistlib
13. string.encode_uri_component/compare_version/random + table.deep_copy/deep_dump/load_string/show
14. integration chain (file/json/plist/zip/crypto/base64/http/image/cv/timer/coroutine/lpeg)
15. **ZIP AES/mật khẩu THẬT** (minizip-ng: tạo/giải nén/sai-pw/thiếu-pw/Unicode/CRC/zip-slip/entry-lớn)
16. strict compile (-Wall -Wextra -Werror)
17. cú pháp script on-device

## 2. Sanitizer — ASan + UBSan (detect_leaks) → **SẠCH**
Chạy trên dataapi/apicover/stability/zipaes/codec/cv/lpeg/plistenc/strtableapi/integchain/imgops. 0 leak / 0 UAF / 0 UB. Stability: 2000 vòng + 256 coroutine + error-recovery + RAM-cap.

## 3. Differential & property testing
- plist: khớp Python `plistlib` cả binary lẫn XML (`tests/plist_diff.py`).
- json/base64/string/table: differential vs Python + fuzz (3257+ ca, lệch chủ đích surrogate/overflow).

## 4. Biên dịch & cấu hình
| Kiểm tra | Kết quả |
|---|---|
| strict engine `-Wall -Wextra -Werror` (AutoBridge.c, ZipBackend.c) | PASS |
| `bash tests/swiftparse.sh` (swiftc -parse mọi .swift) | PASS |
| `bash tests/release-validate.sh` (kiểm project.yml/native/privacy + minizip) | PASS |
| minizip-ng compile standalone (không cmake) | PASS |
| `git diff --check` | PASS |

## 5. Native / thiết bị — CHƯA chạy
| Hạng mục | Trạng thái |
|---|---|
| Native compile (Xcode/clang arm64) | ❌ cần macOS |
| XCTest/XCUITest (`NativeTests` scheme) | ❌ cần macOS/simulator |
| opencv2.xcframework build | ❌ cần macOS |
| 24 device test (iPhone) | ❌ **0/24** |
| Benchmark CPU/RAM/tốc độ trên iPhone | ❌ chưa đo |
| Production readiness (5 cổng) | ❌ 0/5 |

## Kết luận trung thực
Toàn bộ **logic khả thi trên Linux PASS** (regression 17/17, ASan sạch, differential khớp). **KHÔNG** coi đây là bằng chứng chạy native/iPhone. Swift-parse ≠ native compile; hoststub ≠ host iOS thật. Hệ thống **CHƯA READY** — chờ build native + 24 device test (xem [09-DEVICE-TEST-PLAN.md](09-DEVICE-TEST-PLAN.md), [19-BUILD-READINESS.md](19-BUILD-READINESS.md), [20-POST-APPROVAL-PROCEDURE.md](20-POST-APPROVAL-PROCEDURE.md)).
