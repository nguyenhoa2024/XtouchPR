# REPL Compatibility — thư viện native (bản gốc → thay thế)

> 2026-12-19 · Đối chiếu TỪNG hàm. **M=0 trong phạm vi ≠ đủ chức năng bản gốc** — bảng này ghi rõ chức năng BỊ MẤT. Claude: cv/zip/posix/crypto/ev/lpeg. OCR/ảnh: Codex (`REPL-COMPAT-OCR.md`/`REPL-COMPAT-IMAGE.md`). Trạng thái: I&T/I&U/W/PP/OOS/REFUSED.

## 1. cv.so → cv.* (engine C + OpenCV host)
| Hạng mục | Bản gốc (cv.so) | Bản thay thế (cv.*) |
|---|---|---|
| Chức năng | Binding **toàn bộ** OpenCV cho Lua (hàng trăm cv::) + `cv_find_image_old` | 20 hàm C + `cv.put_text` (PRELUDE) |
| API vào/ra | mat/point/scalar OpenCV | `Img` RGBA (engine) ↔ image.*; tham số Lua number/table |
| Hàm cung cấp | — | absdiff, bitwise_and/or/xor/not, bounding_rect, canny, contour_area, cvt_color, find_contours, from_image, get_structuring_element, in_range, match_template, min_max_loc, morphology_ex, rectangle, set_to, threshold, to_image, put_text |
| Tương thích Lua | `image.cv.*`/`cv.*` | **100% bề mặt cv.* mà script bản-gốc-đóng-gói thực gọi (20/20)** — đã verify grep |
| Hiệu năng | native OpenCV | cv ops qua OpenCV host (build pending); rectangle/put_text pixel C |
| **Chức năng MẤT** | Mọi hàm OpenCV NGOÀI 20 trên (blur, resize, warpAffine, HoughLines, findHomography, SIFT…) | Script người-dùng tự viết gọi hàm ngoài 20 sẽ **lỗi** (`cv.xxx` nil). `cv_find_image_old` → thay bằng `match_template`+`min_max_loc`. |
| Giới hạn nền tảng | — | cv ops cần opencv2.xcframework (build macOS); rectangle/put_text không cần |

**Kết luận cv:** đủ cho script đóng gói; **mất** phần OpenCV API rộng (blur/resize/warp/hough…) cho script tuỳ biến → `REPL-COMPAT-IMAGE.md` + `10-PLATFORM-LIMITATIONS.md` gán **M** (thiếu-khả-thi). **Vì sao CHƯA nhúng ngay** (đúng quy tắc no-fake): các hàm này chạy qua OpenCV host, **không test được trên Linux** khi chưa có opencv2.xcframework (build macOS) → nhúng bây giờ chỉ ra stub chưa kiểm chứng = báo hoàn thành giả. Thêm nữa **0 script đóng gói** gọi chúng. Do đó: triển khai khi (a) có OpenCV host để test THẬT và (b) có nhu cầu script cụ thể — ghi vào `TASK_QUEUE.md`, không bỏ quên, không giả PASS.

> Đối chiếu nhãn: doc này & Codex (`REPL-COMPAT-IMAGE.md`) THỐNG NHẤT — "wider OpenCV = M (khả thi nhưng chưa làm)", khác với các REPL khác (posix process/socket = platform-limited iOS cấm; ev/lpeg/openssl-cipher = OOS).

> **CẬP NHẬT DEEP AUDIT V5 (2026-12-19):** phần lớn "wider OpenCV" ĐÃ TRIỂN KHAI bằng **C thuần** (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map — test Linux, không cần host). cv.* 20→33 hàm. Chỉ còn OpenCV nâng cao cần host (SIFT/homography/DNN) = M-host. Xem `docs/deep-audit/OPENCV-FULL-COVERAGE.md`.

## 2. zip.so → zip.* (engine C + ZIPFoundation host)
| Hạng mục | Bản gốc | zip.* |
|---|---|---|
| Hàm | open + API nén/giải nén | open, count/num_entries, name, size, read, add, add_file, extract, close |
| Script gốc gọi | `zip.open` (1 chỗ) | ✓ open + đầy đủ đọc/ghi/giải nén |
| Tương thích | handle-based | object-model (ZIP_MT) + `__gc` |
| An toàn | (tuỳ bản gốc) | **hơn**: chống zip-slip (`zip_safe_join`) + ngân sách zip-bomb (64M/entry, 256M tổng, 20000 entry) |
| Hiệu năng | libzip | ZIPFoundation (device) / STORE-C ref (test Linux) |
| **MẤT** | method nén khác STORE/DEFLATE nếu bản gốc hỗ trợ; mật khẩu zip | STORE ref ở Linux; DEFLATE qua ZIPFoundation device. Không hỗ trợ zip mã hoá mật khẩu. |
| Trạng thái | — | source **I&T** / build pending |

## 3. posix.so (luaposix) → preload subset
| Submodule | Bản gốc đủ | Ta cấp | Script gốc gọi |
|---|---|---|---|
| posix.unistd | đầy đủ | getpid, getppid, getcwd, sleep, access | execp, pipe (KHÔNG cấp) |
| posix.sys.stat | stat/lstat/… | stat, lstat(≈stat) | stat (40 chỗ) ✓ |
| posix.time | đầy đủ | time, gettimeofday | ✓ |
| posix.stdlib | đầy đủ | realpath | ✓ |
| posix.syslog | đầy đủ | openlog/closelog/syslog + LOG_* | ✓ |
| posix.sys.resource | getrlimit/setrlimit | **KHÔNG** | 9 chỗ |
| posix.sys.wait/socket/msg/times/statvfs/utsname | — | **KHÔNG** | gọi rải rác |
| posix.fcntl / glob / fnmatch | open/glob/fnmatch | **KHÔNG** | fcntl.open, glob, fnmatch |

**Chức năng MẤT:** process (`execp`/`pipe`/`wait`) = **không khả thi iOS** (sandbox cấm fork/exec) → OOS/platform-limited. socket = OOS (mạng). resource/fcntl/glob/fnmatch = không cấp (không giả lập). **`require` module không back được LỖI RÕ RÀNG** (test `dataapi.c`: `require('posix.fcntl')` phải false) — không giả PASS.

## 4. openssl.so → crypto.* / base64.* (subset) + CryptoKit (native)
| Hạng mục | Bản gốc (openssl.so cho Lua) | Thay thế |
|---|---|---|
| Lua API | hash + HMAC + cipher (AES/RSA) + PKEY + TLS | `crypto.digest(md5/sha1/sha256)`, `base64.encode/decode` (PRELUDE, back `utils.*`) |
| TLS mạng | openssl trong Lua socket | **CryptoKit/Security native** trong `WebControl.swift`/`WebTLS.swift` (không expose Lua) |
| **MẤT (cho Lua)** | — | cipher đối xứng/bất đối xứng, HMAC, PKEY, ký/giải mã trong Lua |
| Lý do | — | OOS: mã hoá mạnh trong script không thuộc phạm vi automation; TLS做 native an toàn hơn. Hashing cơ bản vẫn cấp. |

## 5. ev.so (libev) → GCD
Event loop async cho copas/websocket. **Thay** bằng `DispatchQueue` native (engine chạy Lua trên background queue). Async kiểu Lua-callback **MẤT** nhưng chỉ phục vụ mạng/remote-control = OOS.

## 6. lpeg.so / lpeglabel.so → (không thay)
Parser PEG cho `re.lua`/`relabel.lua`. **Không expose.** Script dùng `re`/`lpeg` sẽ lỗi. OOS (API automation không cần parser PEG). Khả thi nhúng nếu sau này cam kết.

## Tổng kết trung thực (không gộp bừa M=0)
| REPL | Đủ cho script đóng gói? | Chức năng MẤT | Phân loại phần mất |
|---|---|---|---|
| cv | ✓ 20/20 | OpenCV API rộng cho script tuỳ biến | khả thi-khi-cần (chưa cam kết) |
| zip | ✓ | zip mật khẩu | OOS/ít dùng |
| posix | phần stat/time/unistd cơ bản | process/socket/resource/fcntl/glob | **platform-limited (iOS cấm)** + OOS |
| openssl | hashing+base64 | cipher/pkey/hmac/TLS-cho-Lua | OOS (TLS làm native) |
| ev | — | async Lua | OOS (mạng) |
| lpeg | — | parser PEG | OOS |

**Việc khả thi phát hiện vòng này đã triển khai ngay:** OCR đa ngôn ngữ (Codex vá `Automation.swift` hard-code vi/en — xem `REPL-COMPAT-OCR.md`). Các phần mất còn lại đều **platform-limited (iOS sandbox)**, **OOS (mạng/remote-control/FFI)**, hoặc **khả-thi-khi-cần nhưng chưa thuộc bề mặt API cam kết** — KHÔNG có mục vừa-khả-thi-vừa-trong-phạm-vi bị bỏ sót.
