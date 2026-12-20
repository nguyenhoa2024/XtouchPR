# STUB-INVENTORY — khai báo có nhưng chưa chức năng thực (trung thực)

> Ngày 2026-12-20. Mục tiêu: liệt kê MỌI chỗ XtouchPR có TÊN API nhưng hành vi là shim/no-op/giảm-năng-lực,
> để KHÔNG gộp nhầm vào FULL. "Stub" ở đây = không thực thi đầy đủ như bản gốc.

## 1. Lớp shim tương thích luaposix/lfs (PRELUDE, có chủ đích)
Các tên dưới tồn tại để script gốc `require` không lỗi, nhưng hành vi tối giản/giả hằng:
- `posix.openlog/closelog/syslog` — no-op (iOS không có syslog cho app).
- `posix.access` — map qua `file.exists`/quyền tối giản.
- `lfs.chdir` — no-op trả lỗi mềm (sandbox không có cwd ghi được tuỳ ý).
- `lpeg.ptree/pcode` — chỉ có khi LPeg bật debug; không đảm bảo.
Chi tiết: NATIVE-LUA-MATRIX.md.

## 2. CV-stub (mặc định build)
`iOS/CvBridge.mm`: khi KHÔNG nhúng `opencv2.xcframework` (build mặc định, `project.yml`), các hàm `cv.*`
dựa OpenCV (`#if MOC_HAVE_OPENCV`) trả **thất bại gọn** (stub) thay vì kết quả OpenCV thật. 17 hàm cv mở
rộng C-thuần (resize/crop/flip/rotate/blur/…) VẪN chạy thật không cần OpenCV. Full-CV cần build với
`project.native.yml` → **UNTESTED trên thiết bị**. KHÔNG tuyên bố cv tương đương OpenCV gốc 100%.

## 3. Host-gated (stub trên Linux test, thật trên iOS — CHƯA device-test)
Trên Linux các hàm sau dùng hoststub (giá trị tổng hợp), hành vi THẬT chỉ có trên iOS và **chưa chạy thiết bị**:
- `screen.snapshot/image/color/get_color/find_*/ocr/ocr_detail` — cần `moc_host_capture`/Vision.
- `vocr.ocr_image/ocr_obj/ocr_screen` — cần Vision (host trả "MOC-OCR" khi test).
- `touch.*`, `key.*` — cần HID (`moc_hid_*`).
- `device.*` (battery/brightness/orientation/volume/flash/vibrate/play_sound) — cần host iOS.
- `app.*`, `clipboard.*`, `pasteboard.*`, `dialog.*`, `http.*` — cần host iOS.
→ Đây KHÔNG phải stub logic, mà là **UNTESTED trên thiết bị** (logic marshaling đã test Linux).

## 4. KHÔNG phải stub (đã thực thi đầy đủ + test Linux)
file/json/plist/image(RGBA)/cv-C-thuần/utils(crypto/encode)/zip(minizip-ng AES)/lpeg/re/string/table/
color/sys(time/rnd/memory/stat)/file-line-ops → chạy thật, test PASS.

## 5. CỐ TÌNH không làm (tránh báo sai)
- `vocr.report_error` (telemetry đám mây) — KHÔNG giả lập "thành công".
- `cloud_ocr.ocr` — dịch vụ ngoài, không giả.
- `gps.fake`, `app.run/quit`, `device.turn_on_*` — iOS cấm, KHÔNG giả no-op báo thành công.
