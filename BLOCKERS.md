# BLOCKERS — XtouchPR

> Ghi nhận cản trở; mỗi mục: nguyên nhân, ảnh hưởng, ai xử lý. Theo quy định: gặp BLOCKER thì ghi nhận và **làm tiếp** phần khác, không dừng cả dự án.

## B-ENV-1 · Không có macOS/Xcode (môi trường Linux)  — [chủ dự án]
- **Nguyên nhân**: build iOS cần macOS + Xcode + xcodegen + ldid; môi trường hiện tại là Linux.
- **Ảnh hưởng**: không build được Mach-O / `.tipa`; không chạy mô phỏng/thiết bị; mọi hạng mục ở `DEVICE-TEST-MATRIX.md` = CHƯA test.
- **Giảm thiểu**: xác minh engine bằng C-REG (`-Werror`, chạy thật); Swift bằng `swiftc -parse`. Mọi tuyên bố giới hạn ở mức source.
- **Xử lý**: chủ dự án build trên Mac khi ra lệnh DUYỆT BUILD TIPA.

## B-ENT-1 · Entitlement HID riêng tư (touch/key)  — [chủ dự án + Apple]
- **Nguyên nhân**: bơm sự kiện HID cần `com.apple.private.hid.client.*` — entitlement RIÊNG TƯ của Apple.
- **Ảnh hưởng**: touch/key chỉ chạy trên bản TrollStore/ký đặc biệt; bản App Store strip HID → degrade.
- **Giảm thiểu**: host hook + xử lý thiếu quyền an toàn (không crash, báo rõ). Đã kê `APPLE-ENTITLEMENTS-REQUIRED.md` mục 1.
- **Xử lý**: chủ dự án quyết định kênh phân phối + ký.

## B-ENT-2 · Chụp toàn màn hình ngoài app  — [Apple / giới hạn iOS]
- **Nguyên nhân**: iOS không cho app đọc frame buffer toàn hệ thống bằng API công khai.
- **Ảnh hưởng**: `screen.image` toàn màn hình không khả thi với API công khai.
- **Giảm thiểu**: giữ interface + degrade; đọc màu/pixel trong phạm vi app khi có nguồn hợp lệ.
- **Xử lý**: chủ dự án cân nhắc quyền đặc biệt; nếu không, ghi UNSUPPORTED.

## B-TLS-1 · Chưa có trình tạo chứng chỉ tự ký cho HTTPS Web Control  — [nhóm B/Codex, đã chốt phương án]
- **Nguyên nhân**: tạo X.509 tự ký thuần Security.framework trên iOS rất phức tạp, dễ sai.
- **Quyết định**: KHÔNG ship bộ tạo cert lỗi. HTTPS nạp `Documents/webcontrol.p12` do **chủ dự án cấp** (fail-closed nếu thiếu).
- **Ảnh hưởng**: muốn bật HTTPS phải có file `.p12` + mật khẩu; không có cert → vẫn dùng HTTP trong LAN.
- **Trạng thái**: HTTPS source-complete; CHƯA thử handshake thật (xem `DEVICE-TEST-MATRIX.md`).

## B-API-1 · Nhóm API phụ thuộc giá trị thiết bị (I&U)  — [chờ thiết bị]
- **Nguyên nhân**: device/app/screen/http trả giá trị thật chỉ có trên iOS; Linux dùng host giả.
- **Ảnh hưởng**: marshaling đã test (C-REG) nhưng hành vi/giá trị thật CHƯA xác minh.
- **Giảm thiểu**: đánh dấu I&U (Implemented & Untested) trong `docs/API-PARITY-MATRIX.md`.
- **Xử lý**: xác minh khi có thiết bị.

## B-EVID-1 · Nhóm M còn lại thiếu bằng chứng tên/chữ ký hàm gốc  — [chờ bằng chứng]
- **Nguyên nhân**: mẫu số parity là SÀN ≥269; nhiều hàm gốc (một phần `sys`, `screen`, `image.cv`, `thread`, picker `dialog` native) chưa có bằng chứng liệt kê TỪNG hàm + chữ ký trong `docs/MISSING-FEATURES.md`/`1ferver/`.
- **Ảnh hưởng**: KHÔNG thể tự đặt chữ ký rồi tuyên bố tương thích (vi phạm CLAUDE.md). Vì vậy số M còn lại (~77) phần lớn là ƯỚC LƯỢNG, không phải hàng đợi khả thi đã-biết chưa làm.
- **Trạng thái**: MỌI hàm có bằng chứng tên + khả thi KHÔNG cần quyền ĐÃ triển khai (file/sys/json/image/color/plist/dialog-helper/clipboard/device-info/app-info…). Phần chờ: HID (B-ENT-1), chụp màn hình (B-ENT-2), private/other-app (mục dưới), và các hàm cần bằng chứng bổ sung.
- **Xử lý**: khi chủ dự án cấp danh sách hàm gốc chi tiết hơn → bổ sung tiếp theo đúng chữ ký.

## B-CV-1 · Namespace `cv` (OpenCV) — phụ thuộc framework lớn  — [chủ dự án quyết định phạm vi]
- **Nguyên nhân**: `cv.*` bản gốc là binding OpenCV đầy đủ (match_template/canny/morphology_ex/threshold/cvt_color/bitwise…). Cần nhúng framework OpenCV (hàng chục MB) hoặc tự viết CV từ đầu.
- **Ảnh hưởng**: `image.cv`/`cv.*` chưa có đối ứng; các script dùng nhận dạng ảnh nâng cao (ngoài find_color/find_image đã có) sẽ không chạy.
- **Giảm thiểu**: đã có `screen.find_color/find_image/is_colors` (thuật toán C thuần) cho nhu cầu cơ bản; `image.*` pixel ops.
- **Xử lý**: chủ dự án quyết định có nhúng OpenCV hay không. Nếu có, mở vòng triển khai cv.* riêng.

## Không phải blocker (đã chốt KHÔNG làm — lý do bảo mật)
- `http.lua` (chạy mã tải về từ xa) — rủi ro thực thi mã từ xa.
- `mem_read/write/find/base_address` tiến trình khác — vượt cơ chế bảo mật iOS.
- Bẻ license / Frida / dịch ngược binary bên thứ ba.
