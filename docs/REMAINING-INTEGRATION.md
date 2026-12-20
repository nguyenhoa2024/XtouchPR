# REMAINING-INTEGRATION — Còn gì chưa tích hợp

> Ngày 2026-12-19. Trả lời "còn những gì chưa có cần tích hợp". Phân theo **ai làm được + khi nào**. Nguồn: `docs/API-INVENTORY-269.md`, bằng chứng call-site trong `.lua` gốc.

## A. Claude/Codex LÀM ĐƯỢC NGAY trên env hiện tại (còn lại — feasible)
> **TRỐNG** tính tới 2026-12-19. Mọi hạng mục khả thi-trên-Linux đã triển khai + test logic (xem §F). `posix.*` shim đã xong (chuyển xuống §F). `zip.*` đã đánh giá lại → **§B** (lý do bên dưới).

## B. CHỜ MÔI TRƯỜNG macOS (chủ dự án, không làm được trên Linux)
| Hạng mục | Lý do |
|---|---|
| Biên dịch nhánh OpenCV của `CvBridge.mm` | Cần macOS + Xcode + `opencv2.xcframework` (dựng bằng `scripts/build-opencv-xcframework.sh`). |
| Biên dịch nhánh `canImport(ZIPFoundation)` của `ZipHost.swift` | Source zip.* ĐÃ VIẾT + test đầy đủ (host STORE ref); host THẬT deflate cần macOS. Xem `docs/ZIP-INTEGRATION.md`. |
| Build `.app`/`.tipa`, xcodegen, ldid ký | Cần macOS. Chờ lệnh **DUYỆT BUILD TIPA**. |
| **Toàn bộ kiểm thử thiết bị (device-test=0)** | Mọi I&U/W + OpenCV phải verify trên iPhone thật (Instruments leak/RAM, so khớp oracle opencv-python). |

## C. CHỜ QUYỀN APPLE (W/PP — không tự vượt)
| Hạng mục | Nhóm |
|---|---|
| `touch.*` / `key.*` (bơm HID) | W — entitlement `com.apple.private.hid.client.event-dispatch` |
| `screen.image` / `screen.snapshot` / `screen.color` (chụp toàn màn hình) | W — entitlement chụp màn hình (tên chính thức chưa xác minh) |
| `app.run/quit/close/kill/uninstall/is_running/all_procs` | PP — khởi chạy/kết thúc app khác (FBS/SBS riêng tư) |
| `device.serial_number/udid/lock_screen`, `sys.MGCopyAnswer` | PP — định danh/khoá máy (riêng tư; ưu tiên `identifierForVendor`) |
| `sys.task/nohup` | PP — spawn tiến trình (sandbox iOS chặn) |

## D. THIẾU BẰNG CHỨNG / KHÔNG KHẢ THI KIẾN TRÚC (EV? — tiếp tục nghiên cứu)
| Hạng mục | Bằng chứng call-site | Vì sao chưa làm |
|---|---|---|
| `timer.new(opts)` | `timer.new{...}` | Cần vòng lặp sự kiện/scheduler trong engine (hiện đồng bộ one-shot). Làm stub = vi phạm "không mock". Đã có `timer` tick/sleep + coroutine thay thế một phần. |
| `sys.port(...)` | `tonumber(sys.port(...))` | Trả số cổng; ngữ nghĩa/tham số chưa đủ rõ. Cần thêm bằng chứng. |
| `sys.signal(SIGCHLD,SIG_IGN)` | **bị comment** trong script gốc | Không thực sự dùng; luaposix signal, sandbox hạn chế. |
| `app.input_text(...)` | chỉ trong **comment/snippet** | Không gọi thật trong code gốc; nếu cần = nhập text vào app khác → W (HID). |

## E. ĐÃ CHỐT KHÔNG LÀM (bảo mật)
- `http.lua` (tải & chạy mã từ xa), `alien` (FFI = bộ nhớ tuỳ ý), đọc/ghi bộ nhớ app khác. `socket/copas/websocket` (LuaSocket) chưa làm — nặng + rủi ro mạng; cân nhắc riêng nếu chủ dự án yêu cầu.

## F. ĐÃ TÍCH HỢP đợt này (trước ở EV?/thiếu)
`crypto.digest` (md5/sha1/sha256, raw) · `base64.encode/decode` · `sys.zeversion` · `lfs.*` (attributes/dir/mkdir/rmdir/touch/currentdir) · `cv` +4 (absdiff/find_contours/contour_area/bounding_rect) · **`require`/`package.preload` SANDBOX** (chỉ preload nội bộ, KHÔNG nạp file/.so — an toàn tương tự từ chối `http.lua`) · **`posix.*`** (unistd/sys.stat/time/stdlib/syslog) ánh xạ hàm POSIX C đã có · **`zip.*`** (object-model + chống zip-slip/zip-bomb + extract an toàn, host ZIPFoundation, test STORE ref — xem `docs/ZIP-INTEGRATION.md`) · **`screen.ocr_text`** alias · **PrivacyInfo.xcprivacy THẬT** (UserDefaults/FileTimestamp/SystemBootTime khớp hành vi, Tracking=false) — tất cả có test logic trên Linux (`tests/dataapi.c`, `tests/fileapi.c`, `tests/zipapi.c`, PASS + ASan/UBSan sạch).

## G. ĐÃ KIỂM TOÁN LẠI (mẫu số parity)
"269" là SAI → mẫu số chuẩn **107 API native (16 namespace)**, phủ **86/107 ≈ 80%** (≈93,5% trừ 15 PP). M=0 (không hàm nào làm được mà không phải tự đoán chữ ký). Chi tiết: `docs/PARITY-AUDIT.md`.

---
**Tóm tắt**: nhóm **A TRỐNG** — không còn hạng mục khả thi-trên-Linux. Phần còn lại thuộc **B** (macOS/thiết bị + `zip.*` + biên dịch OpenCV + build/ký — chủ dự án) và **C** (quyền Apple). **D** chờ thêm bằng chứng/scheduler. **device-tested vẫn = 0.** Xem `docs/HANDOVER.md` cho bảng bàn giao đầy đủ.
