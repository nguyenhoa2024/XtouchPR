# Cửa sổ của script: tiến trình riêng

iOS không vẽ cửa sổ của ứng dụng đang ở nền. Vì vậy `webview.*`, `dialog()`, `sys.alert`, `sys.input_box` và `async_alert` được vẽ bởi một tiến trình thứ hai: chính tệp chạy của XtouchPR, khởi động với `--script-ui`
(bản gốc cũng có tiến trình như vậy, tên XXTUIService). `sys.toast` và điểm chạm vẫn vẽ bằng lớp riêng trong ứng dụng.

| Tệp | Việc |
|---|---|
| `iOS/ScriptUI.c/.h` | Đường nối (socketpair, khung 12 byte + JSON), khởi động, thu dọn, lý do kết thúc. Không dùng framework: kiểm bằng `tests/scriptui.c` |
| `iOS/ScriptUILink.swift` | Phía ứng dụng: hỏi/đáp, script nào sở hữu cửa sổ nào, khi nào dùng cách cũ. Kiểm bằng `tests/scriptui/main.swift` |
| `iOS/ScriptUIApp.c/.h` | UIKit không có ứng dụng (cách làm học từ TrollSpeed, MIT), đưa ngón tay vào UIKit (học từ KIF, Apache 2.0) |
| `iOS/ScriptUITouch.h` | Chọn một nguồn chạm: UIKit, sự kiện hệ thống gửi, hoặc bộ nghe chung. Kiểm bằng `tests/uitouch.c` |
| `iOS/ScriptUIHelper.swift`, `iOS/ScriptUIParts.swift`, `iOS/ScriptAlert.swift` | Tiến trình phụ: nhận lệnh, cửa sổ, chạm, bàn phím, WebKit, hộp thông báo |
| `iOS/ScriptWeb.swift`, `iOS/CompatInput.swift` (`ScriptForm`) | Trang web và biểu mẫu: dùng chung cho cả hai cách |
| `iOS/SheetPull.swift` | Kéo thanh trên hoặc chữ tiêu đề lớn của `dialog()` xuống: thẻ theo ngón tay; quá nửa chiều cao thẻ thì đóng như nút đóng, chưa quá thì bật về, nhanh chậm không khác (đo trên bản gốc 27/12/2026). Ngón tay trên trang không kéo thẻ. Kiểm bằng `tests/sheetpull` |

Hộp có ô nhập (`sys.input_box`, `dialog.prompt`, `async_alert` có `fields`) dùng hộp thật của iOS, nên bàn phím mở ngay (`SystemAlert.typing`, điều kiện ở `AlertWay.real`). iOS chỉ nhận hộp đó từ một ứng dụng đang mở (ở trước hoặc ở nền). Khi XtouchPR đang đóng, không trả lời trong 3 giây, máy đang khoá, hoặc hộp có hơn ba nút thì tiến trình phụ vẽ hộp như trước: chạm vào ô mới hỏi chữ.

## Vòng đời
- Khởi động song song với script khi mã của nó nhắc tới `webview`, `dialog`, `alert` hoặc `input_box` (`ScriptUI.expect`), chậm nhất là khi cần cửa sổ đầu tiên; một tiến trình cho mỗi lần mở ứng dụng.
- Giữ sẵn một trang trống đã có tiến trình WebKit (`ServiceWeb.warm`); bỏ khi hệ thống báo thiếu bộ nhớ.
- Vòng lặp chính là `iOS/ScriptUILoop.h`, không phải `CFRunLoopRun()`: UIKit dừng vòng lặp mỗi khi đổi chế độ (cuộn trang), bản 0.8 vì thế kết thúc với mã 3. Kiểm bằng `tests/uiloop.c`.
- Kết thúc khi: ứng dụng tắt hoặc chết (đường nối đóng, và theo dõi tiến trình cha), hai phút không có cửa sổ, hoặc không dọn cửa sổ trong 2 giây khi script kết thúc.
- Script kết thúc hoặc bấm Dừng: mọi cửa sổ của lần chạy đó biến mất.

## Đọc nhật ký
`⚠︎ Cửa sổ của script không vẽ được bằng tiến trình riêng, dùng cách cũ: <lý do>`. Lý do có số bước; tiến trình chết giữa chừng thì là `signal N, last step …`.

| Bước | Nghĩa |
|---|---|
| `posix_spawn: …` | Không khởi động được tiến trình |
| 1 | Thiếu hàm riêng của hệ thống |
| 2 … 10 | Dựng UIKit: Info.plist không scene, GSInitialize, BKSDisplayServicesStart, UIApplicationInitialize, bàn phím, UIApplicationInstantiateSingleton, delegate, sự kiện, `__completeAndRunAsPlugin` |
| 20 | UIKit xong, vòng lặp chạy |
| 21 | Cửa sổ không có context |
| 22 | Có context nhưng ảnh chụp màn hình không thấy cửa sổ (tự thử 4×4 điểm ở góc trái trên, cả hai cách đặt context) |
| 23 | WebKit không trả lời trong 8 giây; chỉ trang web dùng cách cũ |
| 24 | UIKit không nhận chạm: điều khiển trực tiếp nút, công tắc, thanh trượt, trang |
| 25 | Không có bàn phím trên ứng dụng khác: hỏi chữ bằng hộp thoại hệ thống |

`webview.service_state()` (không có ở bản gốc) trả `pid`, lý do lần kết thúc trước, và trong `helper`: nguồn chạm, số sự kiện, bàn phím, cách đặt context, trang trống có sẵn (`spare`), và `screenshot`: lần tự thử lúc khởi động (`seen` = ảnh chụp có cửa sổ, `not possible` = không chụp được nên chưa biết).
