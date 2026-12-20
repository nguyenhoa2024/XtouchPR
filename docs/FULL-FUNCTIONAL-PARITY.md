# FULL-FUNCTIONAL-PARITY — XtouchPR vs XXTouch 1.3.8 (bản gốc)

> Ngày 2026-12-20. Mẫu số = **176 API native** bản gốc (xem ORIGINAL-FUNCTIONAL-INVENTORY.md §2).
> Đối chiếu theo TÊN HÀM + năng lực, không chỉ tên. **device-tested = 0** (chưa chạy trên iPhone thật).
> Phân biệt rõ: SOURCE-READY ≠ TEST-PASS ≠ BUILD-SUCCESS ≠ DEVICE-TEST-PASS.

## 1. Con số tổng (sau đợt FIX 2026-12-20)
- **Khớp tên trực tiếp: 78 / 176 (44.3%).**
- Thiếu 98, phân loại trung thực:
  - **54 — PLATFORM-LIMIT / PP:** iOS không cho app làm (điều khiển/đọc app khác, bật/tắt radio, xoá
    dữ liệu hệ thống/keychain/ảnh, giả GPS) hoặc định danh riêng tư (udid/serial/wifi_mac). **Không app
    sideload/App Store nào làm được** — đây là giới hạn nền tảng, không phải nợ kỹ thuật.
  - **23 — APPLE:** cần entitlement/permission hoặc HID/automation (bơm chạm/phím; quản lý phiên chụp
    màn hình; Contacts/Camera/Photos; IME). Phần chạm/phím/chụp màn hình XtouchPR **đã có kiến trúc**,
    bị khoá chờ quyền; phần Contacts/QR-scanner/video chưa dựng.
  - **21 — SCOPE:** khả thi nhưng chưa làm (overlay webview, ftp, cloud OCR, mô hình thread đầy đủ,
    qr_encode, launch_args, net_time).

**Tỷ lệ tương thích THỰC TẾ (loại 54 bất khả thi trên iOS):** mẫu khả thi = 176 − 54 = **122**;
đã làm 78/122 = **64%**. Nếu tính cả 23 phần đã có kiến trúc chờ quyền Apple là "có đường chạy", phần
còn thiếu khả thi thực sự chỉ là **21 (SCOPE)** → XtouchPR phủ **78/(78+21) = 79%** bề mặt khả-thi-không-cần-Apple.

## 2. Trạng thái theo namespace
| Namespace | Khớp/Tổng | Trạng thái | Ghi chú |
|---|---:|---|---|
| json | 2/2 | **FULL** | + null/EMPTY_ARRAY/EMPTY_OBJECT/array_mt |
| pasteboard | 2/2 | **FULL** | |
| plist | 2/2 | **FULL** | binary + XML, round-trip test |
| image | 6/6 | **FULL** | + compare/merge; oper_merge alias |
| file | 14/14 | **FULL** | reads/writes/appends + line ops (get/set/insert/remove/count + set_lines/insert_lines bó) |
| http | 6/6 | **FULL** | get/post/put/delete/head/download (URLSession) |
| sys | 13/14 | **FULL** | thiếu net_time (NTP, SCOPE) |
| key | 3/4 | **APPLE/HID** | down/up/press có; send_text (IME) chờ quyền |
| vocr | 3/4 | **FULL** | ocr_image/ocr_obj (OCR object ảnh, THẬT) + ocr_screen; report_error = SCOPE |
| screen | 8/17 | **PARTIAL + APPLE** | color/image/ocr/find_* FULL; init/keep/unkeep/rotate_xy chờ quyền chụp |
| device | 13/39 | **PARTIAL + PLATFORM** | thông tin/điều khiển máy của CHÍNH app: FULL; radio/khoá/định danh: bất khả thi |
| touch | 1/3 (+down/move/up) | **APPLE/HID** | down/move/up/tap/swipe/drag có (gated HID); on/show_pose thiếu |
| app | 5/23 | **PARTIAL + PLATFORM** | info app CHÍNH: FULL; chạy/kết thúc/cài/gỡ/đọc-ghi RAM app khác: iOS cấm |
| utils | 0/8 | **MISSING/khác-tên** | utils gốc = Contacts/QR/Photos/launch (APPLE/SCOPE); utils XtouchPR = crypto/encode (giá trị thêm) |
| thread | 0/8 | **MISSING (SCOPE)** | chỉ có `thread.start` (coroutine); mô hình đa luồng/sự kiện chưa dựng |
| accelerometer | 0/6 | **APPLE/HID** | mô phỏng cảm biến/xoay — cần HID/riêng tư |
| webview | 0/5 | **MISSING (SCOPE)** | overlay WKWebView — khả thi, chưa làm |
| clear | 0/8 | **PLATFORM-LIMIT** | xoá keychain/ảnh/cookies/caches app khác — iOS cấm |
| gps | 0/2 | **PLATFORM-LIMIT** | giả toạ độ — cần developer disk/riêng tư |
| ftp | 0/2 | **MISSING (SCOPE)** | khả thi qua Lua, chưa làm |
| cloud_ocr | 0/1 | **MISSING (SCOPE)** | dịch vụ ngoài |

## 3. XtouchPR CÓ mà bản-gốc-codemirror KHÔNG liệt kê (giá trị thêm / tương đương khác tên)
- **cv** — 37 hàm xử lý ảnh (20 parity gốc + 17 mở rộng C thuần: resize/crop/flip/rotate/blur/
  gaussian/median/normalize/histogram/warp_affine/warp_perspective/hough_lines/hough_circles/
  erode/dilate/match_template_map). Bản gốc dùng `cv.so` OpenCV thật; XtouchPR mặc định **CV-stub
  linkable** (C thuần) + tuỳ chọn nhúng OpenCV xcframework.
- **dialog** (alert/input/confirm), **color** (10), **clipboard** (10, giàu hơn pasteboard),
  **crypto/base64** (digest/hmac/pbkdf2/random — CryptoKit/CommonCrypto), **zip** (AES, minizip-ng).

## 4. Phân loại trạng thái (định nghĩa §5 directive)
- **FULL** (có + test logic Linux): json, pasteboard, plist, image, file, http, sys(13/14), vocr, cv(C-thuần + 20 parity), color, dialog, clipboard, crypto/base64, zip.
- **APPLE** (chờ quyền/HID, kiến trúc có): touch, key, screen-capture, accelerometer.
- **PARTIAL**: device (public subset), app (own-app), screen (capture-session mgmt thiếu).
- **MISSING (SCOPE, khả thi)**: webview, ftp, cloud_ocr, thread-model, utils.qr_encode/launch_args, sys.net_time.
- **PLATFORM-LIMIT/PP**: app-management app khác, device radios/locks/identifiers, clear.*, gps.*.
- **UNTESTED**: TẤT CẢ đường chạy cần thiết bị (touch/key/screen-capture/OCR Vision/device sensors) — **device-tested = 0**.

## 5. Kết luận
XtouchPR phủ **toàn bộ** các API không-cần-quyền có thể test trên Linux (file/json/plist/image/http/
sys/cv-C/crypto/zip/lpeg/string/table) và **kiến trúc sẵn** cho nhóm cần quyền Apple. Khoảng cách còn lại
so với bản gốc chủ yếu là (a) 54 API iOS vốn **cấm**, (b) 23 API **chờ quyền Apple**, (c) 21 API **SCOPE**
có thể bổ sung dần. **Không tuyên bố 100%.** Chi tiết: MISSING-FUNCTIONS.md, STUB-INVENTORY.md,
APPLE-PERMISSION-MATRIX.md, LUA-API-PARITY.md, NATIVE-LIBRARY-PARITY.md, FINAL-TEST-REPORT.md.
