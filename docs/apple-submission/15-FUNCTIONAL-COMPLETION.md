# 15 — Functional Completion (mức độ hoàn thiện chức năng)

> XtouchPR · HEAD `b872ef7`→ (sau merge final) · 2026-12-20. Đo trực tiếp từ source/test. **Không tuyên bố tương thích 100% bản gốc. Không tuyên bố READY.**

## Mẫu số API (đo bằng call-site, `tests/apidiff.py`)
- **Tổng API gốc thống kê: 140** (có call-site trong 141 script tham chiếu).
- **Khả thi & đã hiện thực: 123/123** (100% phần khả thi).
- **Giới hạn nền tảng: 17/140** — toàn bộ thuộc nhóm Platform/Private (app.quit/run/uninstall/is_running/all_procs/input_text, device.udid/serial_number/lock_screen/front_orien, sys.kill/killall/nohup/port/signal/task, touch.on). Không có API công khai tương đương (xem [10-PLATFORM-LIMITATIONS.md](10-PLATFORM-LIMITATIONS.md)).
- Số cũ "107" đã **loại bỏ** (probe không đầy đủ).

## Namespace & mức xác minh
| Mức | Ý nghĩa |
|---|---|
| **I&T** | Implemented & Tested trên Linux (logic C/Lua + regression + ASan) |
| **I&U** | Implemented, host iOS chưa verify trên thiết bị (cần macOS/iPhone) |
| **M** | Thiếu/hoãn (host-routed cần dependency hoặc private) |

Namespace đã hiện thực: `screen/image/cv/color/file/string/table/json/plist/crypto/base64/zip/sys/device/app/thread/timer/dialog/clipboard/pasteboard/http/utils` + module `lpeg`/`re`.
- **I&T** (lõi chạy + test Linux): string/table/json/base64/plist/zip(STORE+**AES**)/file/crypto(digest/hmac/pbkdf2 C)/cv(phần C thuần)/lpeg/re/utils/thread/timer/coroutine.
- **I&U** (chờ thiết bị): HID (tap/swipe/key), OCR Vision, screen capture nội bộ, torch, pasteboard ảnh, crypto host (AES-CBC/ECC CryptoKit), cv host nâng cao (morphology_ex/canny/match_template qua OpenCV), Local Network/Web Control, BGTaskScheduler, Widget.
- **M**: 17 API PP; cv SIFT/ORB/watershed/DNN (cần opencv2.xcframework + chưa nối); chụp màn hình app khác (mục 10, hoãn).

## Thành phần ứng dụng (source hiện diện)
Editor/Studio, Explorer (quản lý file), Automation panel, Scheduler + BackgroundScheduler, Widget (WidgetKit), Web Control (NWListener TLS :46980) + Remote Control (client XXTouch LAN), ImageLab (OCR/ảnh), Dialog/Clipboard, CrashMarkers (signal-safe). Tất cả **source-complete**; native build + device verify còn chờ macOS/iPhone.

## V7 mới hoàn thiện
- **ZIP mật khẩu/AES-256** qua minizip-ng 4.0.7 (I&T Linux: tạo/giải nén/sai-pw/thiếu-pw/Unicode/CRC/zip-slip/entry lớn; ASan sạch). Trước V7 là "chưa hỗ trợ".
- Vá an toàn bộ nhớ `reader_enum` (UAF/double-free/overflow). Vá HTTPS-downgrade ở RemoteControl client.

## Trạng thái tổng
| Hạng mục | Giá trị |
|---|---|
| API khả thi | 123/123 ✅ |
| Tổng thống kê | 140 |
| Giới hạn nền tảng | 17 (PP) |
| Regression Linux | 17/17 PASS (exit 0) |
| ASan/UBSan | sạch |
| Native build | 9/20 Linux ✓ · 9 macOS · 2 Apple (chưa compile native) |
| Device test | **0/24** (chưa chạy máy thật) |
| Production readiness | **0/5** |
| **READY?** | **CHƯA** — chờ macOS/Xcode + iPhone + quyền Apple + DUYỆT BUILD TIPA |

Chi tiết: [14-LUA-SDK-COMPATIBILITY.md](14-LUA-SDK-COMPATIBILITY.md), [17-TEST-REPORT.md](17-TEST-REPORT.md), [18-KNOWN-LIMITATIONS.md](18-KNOWN-LIMITATIONS.md), [19-BUILD-READINESS.md](19-BUILD-READINESS.md).
