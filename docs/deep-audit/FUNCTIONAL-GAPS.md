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

## Đã ĐÓNG vòng "COMPLETE ALL GAPS" (2026-12-19, sau 366bf38)
| Gap cũ | Hành động |
|---|---|
| OpenCV: biến đổi phối cảnh (perspective/homography) | **ĐÃ LÀM** `cv.warp_perspective` C thuần (nghịch đảo 3x3 + bilinear) — test imgops.c |
| OpenCV: morphology không cần host | **ĐÃ LÀM** `cv.erode`/`cv.dilate` C thuần (lọc rect min/max theo kênh) — test imgops.c |
| OpenCV: phát hiện vòng tròn (HoughCircles) | **ĐÃ LÀM** `cv.hough_circles` C thuần (tích luỹ (cx,cy,r)) — test imgops.c (tâm+bán kính đúng) |
| crypto: dẫn xuất khoá PBKDF | **ĐÃ LÀM** `crypto.pbkdf2` (RFC2898 trên hmac) — vector PBKDF2-HMAC-SHA256 chuẩn, chạy THẬT Linux |
| crypto: AES-CBC | **ĐÃ NỐI Lua (I&U)** `crypto.aes_cbc_encrypt/decrypt` → `moc_host_cbc` (CommonCrypto PKCS7); Linux báo lỗi gọn, chờ thiết bị |
| crypto: chữ ký bất đối xứng ECC | **ĐÃ NỐI Lua (I&U)** `crypto.ecc_sign/ecc_verify` → `moc_host_p256` (CryptoKit ECDSA P-256) |
| Parser PEG (lpeg/re) — trước xếp OOS | **ĐÃ LÀM** nhúng LPeg 1.1.0 (MIT) tĩnh → `require('lpeg')`/`require('re')`; test `tests/lpeg.c`, I&T. Xem `DEPENDENCY-SECURITY.md` |

## Gap còn lại (phân loại trung thực)
| Chức năng | Phân loại | Ảnh hưởng người dùng | Khả năng | Thay thế | Test |
|---|---|---|---|---|---|
| OpenCV nâng cao CÒN LẠI (SIFT/ORB, watershed, DNN) | **M-host** | script thị giác đặc trưng/ML không chạy | cần opencv2.xcframework + thuật toán; không test được Linux | perspective/hough_circles/erode/dilate/match_template/contour (ĐÃ LÀM) cho phần lớn nhu cầu | chờ host |
| crypto RSA/PKEY, AES-ECB/raw, AAD streaming | **REPL-partial** | script dùng RSA/cipher thô | CryptoKit KHÔNG có RSA raw/EVP; ECB không khuyến nghị | PBKDF2 (ĐÃ LÀM) + AES-GCM/CBC + ECDSA P-256 + HMAC/digest đã có; TLS native | `CRYPTO-COMPATIBILITY.md` |
| OCR: chọn vùng ROI nâng cao, Tesseract traineddata tuỳ biến | **REPL-partial** | không nạp traineddata riêng; Vision cố định model | Vision ROI cơ bản có | Vision đa ngôn ngữ | `OCR-COMPATIBILITY.md` |
| HID touch injection, screen capture | **W** | tự động hoá thật cần quyền | khả thi khi Apple cấp | — | device |
| overlay HUD (toast/pose/volume-key) | **W** | overlay hệ thống | cần entitlement | dialog/SwiftUI | device |
| tweak/inject (1feaks/redirect), license guard | **PP/OOS-policy** | — | không App Store / từ chối | — | — |
| posix process (exec/pipe/wait), raw socket | **PL** | script gọi tiến trình/socket | iOS sandbox cấm fork/exec/raw socket | — | require lỗi rõ ràng |
| FFI (alien), http.lua (RCE) | **OOS-policy** | script dùng FFI/remote-exec | từ chối (vượt bảo mật/RCE) | — | socket require fail test |
| zip mật khẩu | **REPL-partial** | archive mã hoá | ZIPFoundation hỗ trợ hạn chế | — | `ZIP-COMPATIBILITY.md` |

## Nguyên tắc
- **M-host**: ghi `TASK_QUEUE.md`, làm khi có xcframework để test THẬT — KHÔNG viết stub chưa kiểm chứng (quy tắc no-fake).
- **PL/PP/OOS**: có tên + lý do + bằng chứng + thay thế ở trên — KHÔNG gộp im lặng vào "M=0".
- **REPL-partial**: thừa nhận mất phần nâng cao, không mặc định thay thế đủ 100%.
