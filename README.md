# Mộc 0.3

## Chạy nhanh trên Mac

Cần Xcode với iPhone Simulator iOS 16+, XcodeGen và Python 3.10+. Nếu có Homebrew, cài XcodeGen bằng `brew install xcodegen`. Từ thư mục chứa README, chạy `bash simulator.sh`. Script tạo project, build, mở Simulator, bật server và trang quản trị. Giữ Terminal mở. Mật khẩu admin mới được in mỗi lần chạy. Ctrl+C dừng server. Nếu dùng cách này thì không khởi động thêm server bên dưới.

1. Tạo mã trên web và nhập vào app. Mở thẻ **Lua và OCR**.
2. Nhập **Mộc 123**. Chọn mẫu lấy dãy số đầu tiên, chạy và kiểm tra kết quả **123**.
3. Bật tự chạy, chọn ảnh có số. Kiểm tra văn bản nhận dạng, sửa nếu cần rồi chạy lại. Có thể chia sẻ kết quả. Vision xử lý trên máy, độ chính xác tiếng Việt phụ thuộc hệ điều hành và ảnh.
4. Thu hồi mã trên web rồi trở lại trang giấy phép và kiểm tra lại. Thu hồi có hiệu lực ở lần xác minh tiếp theo.

## Lua

Mã nguồn Lua 5.4.7 đi kèm trong Lua/ (giấy phép MIT ở cuối Lua/lua.h). Biến text chứa đầu vào. Script phải trả về chuỗi UTF-8. Ví dụ `return (text:gsub('%s+', ' '))`. App lưu script gần nhất bằng AppStorage. Đầu vào tối đa 64 KiB, mã 32 KiB, kết quả 64 KiB. Có giới hạn bộ nhớ Lua 8 MiB và khoảng một triệu lệnh máy ảo. Giới hạn lệnh không bao gồm thời gian trong hàm C. Chỉ dùng script tự viết hoặc tin cậy. Không có API hệ thống, mạng hay tệp trong môi trường Lua.

Chạy `sh check.sh` trên Linux hoặc macOS có Python và trình biên dịch C để thử API HTTP cùng bộ chạy Lua.

## Chạy trên máy phát triển

Trong thư mục Moc, dùng Python 3.10 trở lên. Không cần cài thư viện Python ngoài.

```bash
python3 -m unittest
export MOC_ADMIN="$(python3 -c 'import secrets; print(secrets.token_hex(24))')"
printf '%s\n' "$MOC_ADMIN"
python3 server.py
```

Mở http://127.0.0.1:8080/ và đăng nhập bằng admin cùng mật khẩu vừa in. Lưu mật khẩu riêng. Tạo mã và sao chép ngay. Thời hạn tính từ lúc cấp. Gia hạn cộng vào thời hạn còn lại hoặc tính từ lúc gia hạn nếu đã hết hạn. Thu hồi vĩnh viễn. Dữ liệu ở moc.sqlite trong thư mục chạy, có thể đặt MOC_DB để đổi đường dẫn.

## iOS 16 trở lên

Trên Mac có Xcode và XcodeGen, chạy server trên cùng máy với Simulator. Trong thư mục Moc chạy các lệnh sau.

```bash
xcodegen generate
open Moc.xcodeproj
```

Chọn iPhone Simulator rồi Run. Nhập mã, kích hoạt, thu hồi trên web và nhấn Kiểm tra lại. App cũng kiểm tra khi trở lại foreground. Mỗi mã gắn với một UUID do app tạo và lưu trong Keychain. Đây không phải xác thực phần cứng. Nếu mất UUID cần thu hồi mã và cấp mã mới.

Để build cho iPhone thật, xem phần đóng gói bên dưới.

## Phạm vi

Đây là client quản lý trạng thái license độc lập. Tự động hóa giới hạn trong luồng ảnh → OCR → Lua trên nội dung được người dùng chọn. Không điều khiển ứng dụng khác. Server WSGI tích hợp chỉ để thử cục bộ. Khi triển khai cần máy chủ WSGI phù hợp gọi server.init() trước khi phục vụ server.app, HTTPS, giới hạn tần suất, giới hạn truy cập quản trị và sao lưu SQLite. Chỉ công khai POST /activate và /check. Cả hai nhận JSON gồm key và device, trả valid cùng expires dạng Unix giây nếu hợp lệ.

## Đối chiếu Payload mẫu

Chạy python3 import_sample.py trong thư mục Moc cạnh Payload gốc để tạo lại iOS/Sample.swift từ vi.lproj/XXTEBuiltInDefaults.plist. ZIP đã có sẵn kết quả. Script chỉ đọc cấu hình hiển thị của mẫu.

| Tài nguyên gốc dùng để đối chiếu | Mộc |
|---|---|
| XXTExplorerViewHomeCell, XXTExplorerViewCell, XXTExplorerItemNameCell | Tệp trong Documents, tìm kiếm, sắp xếp, tạo thư mục, nhập và lưu .lua |
| XXTEEditorTabWidthCell, XXTEEditorThemeCell | Cỡ chữ, thụt lề và giao diện sáng/tối |
| XXTImagePickerController | Chọn ảnh và OCR bằng Vision |
| XXTELogCell | Trạng thái tác vụ và 100 sự kiện gần nhất |
| XXTEMoreLicenseCell, XXTEMoreSwitchCell | Kích hoạt qua server Mộc và cài đặt |

Nhấn + trong Tệp để tạo thư mục, tạo script hoặc nhập .lua UTF-8 tối đa 32 KiB. Nhấn giữ một mục để đổi tên, chia sẻ tệp hoặc xóa. Bấm Lưu thay đổi trước khi thoát trình sửa tệp. Thẻ Lua và OCR có bản nháp riêng tự lưu. Tác vụ chạy lần lượt, khi bận ứng dụng từ chối chạy thêm. Bố cục các thẻ do Mộc thiết kế theo nhóm chức năng của mẫu.

## 0.4 — Điều khiển và Tự động hóa (mới, chưa kiểm thử thiết bị)

Bổ sung hai thẻ:

- **Điều khiển**: kết nối tới engine XXTouch Classic đang chạy trên thiết bị của chính người dùng qua HTTP API `/api/*` (cổng mặc định 46952) — xem trạng thái máy, liệt kê/chọn/chạy/dừng/tạm dừng script. Moc là client; không tích hợp license của bản gốc. Định danh thiết bị chỉ hiển thị tại chỗ, không lưu, không gửi đi.
- **Tự động hóa**: Native Automation Engine riêng (`iOS/AutoBridge.c`, tách khỏi sandbox văn bản `moc_run`). Script Lua gọi `touch.*`, `key.*`, `screen.*` (size/snapshot/color/find_color/is_colors/find_image/ocr/wait_color/tap_color), `sys.*` (msleep/log/toast/tick). Không giới hạn tổng số lệnh; có nút Dừng và trần RAM.

Bơm chạm/phím thật dùng IOKit HID (`iOS/HID.c`) và chụp toàn màn hình cần **quyền hệ thống** — xem `docs/PERMISSIONS.md`, `docs/apple-dossier.md`. Phần logic đã kiểm thử trên Linux (`bash tests/run-automation.sh`); **chưa có chức năng nào được kiểm thử trên iPhone thật** (chờ build `.tipa`).

Đối chiếu đầy đủ với bản gốc: `docs/FEATURE-PARITY-AUDIT.md`, `docs/MISSING-FEATURES.md`, `docs/API-COMPATIBILITY-MATRIX.md`, lộ trình `docs/IMPLEMENTATION-ROADMAP.md`. Quy trình review: `AGENTS.md`, `REVIEW_WORKFLOW.md`.

## Đóng gói iPhone

Trên Mac có Xcode, XcodeGen và hồ sơ ký đã cài cho thiết bị, thay ba giá trị bên dưới rồi chạy trong thư mục Moc.

```bash
TEAM_ID=YOURTEAMID BUNDLE_ID=com.xtouchpr.XXTExplorer MOC_URL=https://xtouchpr.purysever.com/api/v1/license bash package.sh
```

Script tạo thư mục package.* mới chứa Payload/XtouchPR.app và XtouchPR.ipa cho thiết bị được hồ sơ cấp phép. Địa chỉ HTTPS phải trỏ đến API XtouchPR thật. Bản này có mã định danh, chương trình và dịch vụ riêng. Không ghép các tệp nhị phân của XXTouch vào bản build. Script chỉ chạy trên macOS và chưa được kiểm thử với Xcode.
