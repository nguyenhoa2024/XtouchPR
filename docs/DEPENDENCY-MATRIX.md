# Dependency Matrix — XtouchPR

> 2026-12-19 · Hợp nhất phụ thuộc native + Lua + resource. Trạng thái: I&T=impl+test-logic-Linux, I&U=impl+chưa device, W=chờ entitlement, PP=platform/private, EV?=thiếu bằng chứng, M=thiếu-khả-thi. **device-tested=0.**

## A. Phụ thuộc đã chủ động nhúng / viết (hợp lệ, cần cho phạm vi)
| Dependency | Nguồn | Dùng cho | Khai báo build | Trạng thái | Giấy phép |
|---|---|---|---|---|---|
| Lua 5.4 | nguồn mở, biên dịch vào target | runtime engine | `project.yml` (source trong iOS/) | I&T | MIT |
| OpenCV (opencv2.xcframework) | build từ nguồn `scripts/build-opencv-xcframework.sh` | `cv.*` | `project.native.yml` (overlay) | source I&T / build pending macOS | Apache-2/BSD |
| ZIPFoundation | SwiftPM/nguồn | `zip.*` host | `project.yml` link | source I&T / build pending | MIT |
| Apple Vision | framework hệ thống | OCR (`screen.ocr`) | linked | I&U | Apple |
| CryptoKit / Security | framework hệ thống | TLS/PBKDF WebControl | linked | I&U | Apple |
| Combine | framework hệ thống | `XXTouchClient` ObservableObject | linked (fix import) | I&U | Apple |
| libc++ (C++14) | toolchain | CvBridge.mm | `project.yml` build settings | cấu hình | — |

## B. Phụ thuộc bản gốc KHÔNG dùng lại (lý do)
| Dependency gốc | Lý do không dùng | Phương án |
|---|---|---|
| libxxtouch.so | bản quyền + là binary gốc | tự viết native 107 API |
| libXUI.dylib | bản quyền + overlay cần tweak | SwiftUI + dialog.* |
| openssl.so | nặng, trùng năng lực hệ thống | CryptoKit/Security |
| ev.so (libev) | async kiểu Unix | GCD/DispatchQueue |
| onnxruntime.so (20M) | ML-captcha ngoài phạm vi | Vision |
| tess_ocr.so + tessdata (7.6M) | nặng, trùng Vision | Apple Vision OCR |
| lpeg/lpeglabel.so | parser PEG không cần | — |
| alien.lua (FFI) | vượt sandbox | TỪ CHỐI |
| socket/ssl/websocket/mqtt/copas/cURL (Lua) | hạ tầng remote-control (RCE) | TỪ CHỐI / WebControl cục bộ |

## C. Phụ thuộc phụ thuộc QUYỀN APPLE (W/PP) — chủ dự án xử lý
| Năng lực | Entitlement/điều kiện | Trạng thái |
|---|---|---|
| HID touch injection | private entitlement (HID) | W — chờ Apple; `APPLE-ENTITLEMENTS-REQUIRED.md` |
| Screen capture (`screen.*`) | ReplayKit/entitlement | W/PP — device-untested |
| Overlay HUD (toast/pose) | window/entitlement | W |
| Tweak/inject (1feaks, redirect) | — | PP — không khả thi App Store, không nhân bản |
| License guard | — | TỪ CHỐI |

## Số lượng
- Dependency hợp lệ đã nhúng/viết: **7** (A)
- Dependency gốc loại bỏ có lý do: **9 nhóm** (B)
- Dependency phụ thuộc quyền Apple/PP/từ chối: **5** (C)
- Dependency "thiếu khả thi" (M): **0** — không có thư viện hợp lệ, trong phạm vi, mà app còn thiếu.
