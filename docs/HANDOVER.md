# HANDOVER — XtouchPR (bàn giao trạng thái)

> Ngày 2026-12-19. Điều kiện bàn giao: **đã hết hạng mục kỹ thuật khả thi trên môi trường hiện tại** (Linux, không macOS/Xcode/iPhone, không quyền Apple). Tài liệu này báo cáo **trung thực**: cái gì xong, cái gì mới test logic, cái gì chưa test, cái gì chờ build/thiết bị/Apple.

## 0. Từ vựng trạng thái (dùng nhất quán)
| Nhãn | Nghĩa |
|---|---|
| **I&T** | Đã triển khai + **test logic trên Linux** (compile C `-Werror`, chạy Lua thật, ASan/UBSan sạch). KHÔNG phải test thiết bị. |
| **I&U** | Đã triển khai, **chưa test thiết bị** (cần iPhone). |
| **W** | Chờ **entitlement Apple** (HID/chụp màn hình). Code có nhưng không thể chạy khi chưa được cấp quyền. |
| **PP** | API **riêng tư/nền tảng** — Apple chưa xác nhận cấp. Không tự vượt. |
| **BUILD?** | Chỉ compile/link được trên **macOS+Xcode** (chưa chứng minh trên Linux). |
| **device-tested = 0** | **Chưa chạy trên iPhone thật lần nào.** Không có hạng mục nào READY-for-production. |

## 1. Môi trường hiện tại CHỈ kiểm chứng được tới đâu
- `bash tests/run-automation.sh` → compile engine C (`-Werror` trên AutoBridge.c) + Lua thật + chạy `tests/*.c` (auto/dataapi/fileapi/cvapi/**zipapi**) → **ALL AUTOMATION TESTS PASSED**.
- ASan+UBSan (`gcc -fsanitize=address,undefined`) → **sạch** (rò rỉ/UB = 0) trên dataapi/fileapi/cvapi/auto.
- `bash tests/swiftparse.sh` → `swiftc -parse` **CHỈ cú pháp** — KHÔNG phải compile/link. `ALL SWIFT PARSE OK`.
- Oracle `opencv-python-headless` (venv) chỉ để **đối chiếu ngữ nghĩa** thuật toán cv, KHÔNG phải OpenCV native của iOS.
- **KHÔNG có trên env này:** macOS, Xcode, iPhone, `ldid`, `libopencv-dev` (không sudo), valgrind.

## 2. ĐÃ XONG + test logic Linux (I&T)
- **Engine automation** (`iOS/AutoBridge.c`): Lua 5.3 sandbox trên queue nền; `require`/`package.preload` **chỉ nội bộ** (không nạp file/.so); `os.*` lọc an toàn.
- **API nhóm thuần-tính-toán**: `file.*`, `sys.*` (phần không-quyền), `utils.*` (md5/sha1/sha256/base64/hex), `crypto.digest`, `base64.*`, `string/table/math` mở rộng, `json`, `image.*` (RGBA, budget RAM), `lfs.*`, `posix.*` (unistd/sys.stat/time/stdlib/syslog ánh xạ POSIX C).
- **`cv.*` (OpenCV) phía engine**: 20 hàm (cvt_color/threshold/in_range/bitwise*/morphology/canny/match_template/min_max_loc/rectangle/set_to/get_structuring_element/put_text/from_image/to_image/absdiff/find_contours/contour_area/bounding_rect). Logic đối chiếu oracle opencv-python; pattern ownership P2a chống rò rỉ khi Lua OOM longjmp. **Lưu ý: chỉ reference-C trong `tests/hoststub.c` được chạy; nhánh OpenCV THẬT (`CvBridge.mm`) CHƯA biên dịch.**
- **`zip.*`** (`iOS/AutoBridge.c` + `iOS/ZipBackend.c`): object-model (open/add/add_file/read/extract/close) + chống zip-slip + ngân sách zip-bomb; host STORE ref test sạch (host deflate ZIPFoundation chờ macOS — xem bảng §3).
- **Client điều khiển XXTouch thật** (`iOS/XXTouchClient.swift`, `RemoteControl.swift`): clamp port, chống race refresh, `import Combine` (ObservableObject) — swiftparse OK; chưa compile/device.
- **PrivacyInfo.xcprivacy** (app + widget): khai đúng Required Reason API theo hành vi thật.

## 3. BẢNG BÀN GIAO — cần MÔI TRƯỜNG/QUYỀN ngoài tầm (chủ dự án)
| # | Hạng mục | Cần gì | Trạng thái |
|--:|---|---|---|
| 1 | Biên dịch nhánh OpenCV thật của `CvBridge.mm` | macOS + Xcode + `opencv2.xcframework` (dựng bằng `scripts/build-opencv-xcframework.sh`) | **BUILD?** — chưa compile; chỉ reference-C được test |
| 2 | Build `.app` → `XtouchPR.tipa` (xcodegen, ký `ldid`) | macOS + Xcode + `ldid` | **BUILD?** — chờ lệnh **DUYỆT BUILD TIPA** |
| 3 | Biên dịch host `zip.*` thật (deflate) | macOS (minizip-ng trong repo) | **SOURCE IMPLEMENTED — NATIVE BUILD PENDING**: object-model + chống zip-slip/zip-bomb + extract đã viết & test (host STORE ref, ZIPAPI OK, ASan/UBSan sạch); chỉ nhánh ZIPFoundation chờ compile. `docs/ZIP-INTEGRATION.md` |
| 4 | Toàn bộ kiểm thử thiết bị (leak/RAM/perf Instruments) | **iPhone thật** | **device-tested = 0** cho MỌI hạng mục |
| 5 | `touch.*` / `key.*` (bơm HID) | entitlement `com.apple.private.hid.client.event-dispatch` + `...service-protected` | **W** — Apple cấp |
| 6 | `screen.image/snapshot/color` (chụp toàn màn hình) | entitlement chụp màn hình (tên chính thức **chưa xác minh**) | **W** — Apple cấp |
| 7 | `app.run/quit/kill/is_running`, `device.udid/serial/lock_screen` | FBS/SBS/MG* riêng tư | **PP** — Apple **chưa xác nhận**; ưu tiên `identifierForVendor` |
| 8 | `sys.task/nohup` (spawn process) | ngoài sandbox iOS | **PP** — sandbox chặn |
| 9 | Widget chia sẻ trạng thái | **App Group** (chủ dự án tạo ID + sửa Entitlements) | chờ chủ dự án — Claude KHÔNG sửa Entitlements.plist |
| 10 | `PrivacyInfo.xcprivacy` | — | **ĐÃ LÀM THẬT** (file `Resources/PrivacyInfo.xcprivacy` + widget): UserDefaults CA92.1+1C8F.1, FileTimestamp C617.1+DDA9.1, SystemBootTime 35F9.1 (mach_absolute_time ở HID.c), CollectedData rỗng, Tracking=false — khớp hành vi thật; chỉ cần đóng gói khi build |

## 4. Hồ sơ Apple (đã soạn, CHỜ chủ dự án nộp)
`docs/apple-submission/` 01→12 + `APPLE-FINAL-SUBMISSION(-VI)` + `APPLE-REQUEST-EN/VI`. Phân loại quyền: **công khai** (Photos/OCR Vision) vs **cần duyệt** (HID/chụp màn hình) vs **riêng tư không chắc Apple cấp** (FBS/SBS/MG*). **Không tự khai quyền chưa cấp; không khẳng định Apple sẽ cấp.**

## 5. Giới hạn trung thực (KHÔNG được báo nhầm là xong)
- ❌ KHÔNG nói "OpenCV PASS trên iOS" — nhánh native chưa compile, device = 0.
- ❌ KHÔNG coi `swiftparse` = compile/link thành công.
- ❌ KHÔNG coi reference-C trong hoststub = OpenCV native.
- ❌ KHÔNG có hạng mục nào "production-ready" khi device-tested = 0.
- Mẫu số API (ĐÃ KIỂM TOÁN LẠI — xem `docs/PARITY-AUDIT.md`): **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). "**269" là SAI** (không phải số API, cũng không phải số tệp — tệp `.lua` thật = **141**). Không bịa tên để phóng đại mẫu số. **Không tuyên bố 100%.**

## 6. Ràng buộc đã tuân thủ suốt
LOCAL-only (không push/PR/Actions/TIPA) · không sửa `Entitlements.plist` · không đổi License Server (`server.py`/`admin.html`/`MOC_ADMIN` giữ nguyên) · không bẻ license/Frida/đọc-ghi bộ nhớ app khác · không `http.lua`/`alien` · không copy khóa/chứng chỉ gốc · giữ định danh nội bộ cần migration (scheme `Moc`, queue `vn.moc.automation`, App Group).

## 7. Bước tiếp theo thuộc CHỦ DỰ ÁN
1. Trên macOS: `scripts/build-opencv-xcframework.sh` → dựng `opencv2.xcframework`; compile `CvBridge.mm` nhánh thật; xcodegen; build.
2. Cấp App Group + điền Entitlements widget (Claude không chạm).
3. Gửi hồ sơ Apple xin entitlement HID + chụp màn hình.
4. Khi muốn xuất gói: ra lệnh **DUYỆT BUILD TIPA**.
5. Device-test theo `docs/apple-submission/09-DEVICE-TEST-PLAN.md`.

## Checkpoint 2026-12-20 (Đợt 17 — API công khai iOS)
- **HEAD TEST(local)**: `b3ba861` (branch build/moc-tipa). MAIN & GitHub origin: KHÔNG đổi (ràng buộc: local-only, no push/UPDATE MAIN).
- **Commit đợt này**: `3796fce` (code host features) → `1e31342` (docs Apple) → `b3ba861` (docs parity).
- **Hoàn thành**: 21/21 API SCOPE + 5 API APPLE-public (contacts/camera/photos). Coverage khớp-tên 78→**104/176**.
- **Test**: regression **ALL AUTOMATION TESTS PASSED** (23 PASS/0 FAIL); strict engine compile `-Werror` PASS. Codex review timeout (self-review thay thế, 0 finding tĩnh).
- **Blocker còn lại (trung thực)**: (1) device-tested **0/24** — không macOS/Xcode/iPhone → Swift host CHƯA build/chạy; (2) 18 API APPLE còn lại = HID/IME/screen-session private entitlement (chỉ sideload/TrollStore), ngoài tầm code; (3) 54 PLATFORM-LIMIT = giới hạn iOS, không app nào làm được.
- **Việc khả thi còn lại (gợi ý vòng sau)**: thêm test fuzz/thread cho scheduler; rà 54 PLATFORM-LIMIT từng API tìm biến thể in-app công khai (vd ReplayKit in-app cho screen capture nội bộ); chuẩn bị wiring Full OpenCV cho Actions (CV-stub vẫn mặc định). KHÔNG build TIPA (chờ "DUYỆT BUILD TIPA").
