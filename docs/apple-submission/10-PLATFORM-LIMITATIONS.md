# 10 — Platform Limitations & Untested Items / Giới hạn nền tảng & hạng mục chưa kiểm thử

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

## A. Giới hạn môi trường build hiện tại
- Môi trường phát triển là **Linux, không có macOS/Xcode** → **không build được Mach-O/iOS**, **không chạy thiết bị**. Mọi test là logic (C+Lua) + `swiftc -parse`.
- **Không cài được `libopencv-dev`** (không quyền sudo) → không biên dịch bridge OpenCV trên Linux; dùng `opencv-python` chỉ làm oracle ngữ nghĩa.
- Hệ quả: **device-tested = 0**, OpenCV bridge **chưa compile**.

## B. Giới hạn nền tảng iOS (không phụ thuộc môi trường build)
| Hạng mục | Giới hạn | Thay thế công khai |
|---|---|---|
| Bơm HID (touch/key) | Cần entitlement riêng tư | Không có API công khai |
| Chụp toàn màn hình (xuyên app) | Riêng tư | ReplayKit (chỉ app/broadcast do người dùng) |
| Khởi chạy/kill app khác | Riêng tư (FBS/SBS) | `UIApplication.open(url)` (chỉ mở) |
| Định danh phần cứng (serial/udid/mac) | Riêng tư | `identifierForVendor` |
| Quản lý tiến trình hệ thống (`sys.kill/wait` app khác) | Sandbox chặn | Không |
| Đặt âm lượng (`device.set_volume`) | API riêng tư | Chỉ đọc `outputVolume` |
| `http.lua` (chạy mã tải về) | **Chủ động bỏ** (bảo mật) | Không |
| `mem_read/write` app khác | **Chủ động bỏ** (bảo mật) | Không |

## C. Chưa đủ bằng chứng (tiếp tục nghiên cứu)
Ghi trong `docs/API-EVIDENCE.md`: `file.take`, `app.input_text`, `thread.run`/`timer.new` (cần run-loop — đã có coroutine/timer thay thế), `sys.socket/msg/task/signal/nohup/port` (luaposix IPC, sandbox hạn chế một phần). Nguồn đã kiểm: 141 tệp `.lua` gốc + `strings libxxtouch.so`; chưa đủ chữ ký/hành vi để triển khai đúng.

## D. Hạng mục chưa kiểm thử (phải test khi có thiết bị)
Toàn bộ nhóm I&U (ảnh codec, clipboard, device/app host, http, dialog, web control) và nhóm W (touch/key/screen). Xem `09-DEVICE-TEST-PLAN.md`.

## E. Thư viện Lua bên thứ ba (quyết định phạm vi, chưa thêm)
`lfs`/`socket`/`copas`/`ffi` bản gốc nhúng là thư viện Lua bên thứ ba, không thuộc API native. Nếu cần tương thích script dùng chúng, thêm là quyết định phạm vi riêng (không tính vào parity native).

## Replacement compatibility / Giới hạn thay thế

Device-tested=0. These findings qualify earlier name counts.

| Area | Status | Lost functionality and remaining verification |
|---|---|---|
| [OCR](../REPL-COMPAT-OCR.md) | I&U | English was the only bundled Tesseract pack. Vision now requests all reported languages, Vietnamese then English first, with system defaults if discovery fails. No traineddata loading, region selection or confidence output. Verify accuracy per device. |
| Screen access | W | Full-screen capture remains permission-dependent. OCR on supplied pixels grants no additional access. |
| [Image and cv](../REPL-COMPAT-IMAGE.md) | I&U | 20/20 direct bundled cv names resolve. Img and tuple returns break the original response-map and named extrema flow. Text rendering uses a wrapper. |
| Wider OpenCV surface | M | Blur, resize, warp and Hough APIs unavailable to Lua. |
| [Performance](../BENCHMARK-PLAN.md) | EV? | Proposed device gates only. No native measurements. |
