# Functional Gaps (DEEP AUDIT V5) — trung thực, không che bằng OOS

> 2026-12-19 · Mỗi gap: tên · lý do · bằng chứng · ảnh hưởng người dùng · khả năng triển khai · phương án thay thế · trạng thái test. Phân loại: **M** (khả thi, phải làm) · **M-host** (khả thi nhưng cần native host để test THẬT) · **W** (chờ quyền Apple) · **PP** (private/platform, không App Store) · **PL** (platform-limited, iOS sandbox cấm) · **OOS-policy** (từ chối: RCE/FFI/license) · **REPL-partial** (thay thế mất phần nâng cao).

## Đã ĐÓNG trong V5 (trước là gap)
| Gap cũ | Hành động |
|---|---|
| cv wider (blur/resize/rotate/flip/warp/hough/histogram/normalize/median/gaussian) | **ĐÃ LÀM** C thuần — `OPENCV-FULL-COVERAGE.md`, test imgops.c |
| cv response-map idiom | **ĐÃ LÀM** cv.match_template_map |
| crypto hmac | **ĐÃ LÀM** crypto.hmac (RFC2104) |
| crypto AES + keygen + random | **ĐÃ LÀM** crypto.encrypt/decrypt/keygen (CryptoKit, I&U) + crypto.random |
| OCR bbox/confidence/orientation/language | **ĐÃ LÀM** screen.ocr_detail (Vision, I&U) |
| OCR đa ngôn ngữ (hard-code vi/en) | **ĐÃ LÀM** dùng toàn bộ ngôn ngữ thiết bị |
| ZIP UTF-8/CRC/corrupt/large | **ĐÃ LÀM** test + hoststub CRC |

## Gap còn lại (phân loại trung thực)
| Chức năng | Phân loại | Ảnh hưởng người dùng | Khả năng | Thay thế | Test |
|---|---|---|---|---|---|
| OpenCV nâng cao (SIFT/ORB, HoughCircles, homography/perspective, watershed, DNN) | **M-host** | script thị giác nâng cao không chạy | cần opencv2.xcframework + thuật toán; không test được Linux | match_template/contour hiện có cho phần lớn nhu cầu | chờ host |
| crypto RSA/PKEY/ECC-sign, AES-CBC/ECB, PBKDF-to-Lua | **REPL-partial** | script dùng mật mã bất đối xứng/cipher khác GCM | CryptoKit có ECC/HKDF (khả thi thêm); RSA hạn chế | AES-GCM + HMAC + digest đã có; TLS native | `CRYPTO-COMPATIBILITY.md` |
| OCR: chọn vùng ROI nâng cao, Tesseract traineddata tuỳ biến | **REPL-partial** | không nạp traineddata riêng; Vision cố định model | Vision ROI cơ bản có | Vision đa ngôn ngữ | `OCR-COMPATIBILITY.md` |
| HID touch injection, screen capture | **W** | tự động hoá thật cần quyền | khả thi khi Apple cấp | — | device |
| overlay HUD (toast/pose/volume-key) | **W** | overlay hệ thống | cần entitlement | dialog/SwiftUI | device |
| tweak/inject (1feaks/redirect), license guard | **PP/OOS-policy** | — | không App Store / từ chối | — | — |
| posix process (exec/pipe/wait), raw socket | **PL** | script gọi tiến trình/socket | iOS sandbox cấm fork/exec/raw socket | — | require lỗi rõ ràng |
| FFI (alien), http.lua (RCE), lpeg parser | **OOS-policy/OOS** | script dùng FFI/remote-exec/PEG | từ chối/ngoài phạm vi | — | socket require fail test |
| zip mật khẩu | **REPL-partial** | archive mã hoá | ZIPFoundation hỗ trợ hạn chế | — | `ZIP-COMPATIBILITY.md` |

## Nguyên tắc
- **M-host**: ghi `TASK_QUEUE.md`, làm khi có xcframework để test THẬT — KHÔNG viết stub chưa kiểm chứng (quy tắc no-fake).
- **PL/PP/OOS**: có tên + lý do + bằng chứng + thay thế ở trên — KHÔNG gộp im lặng vào "M=0".
- **REPL-partial**: thừa nhận mất phần nâng cao, không mặc định thay thế đủ 100%.
