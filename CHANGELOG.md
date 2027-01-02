# CHANGELOG

Dự án Moc. Định dạng theo nhóm chức năng. Ngày theo lịch địa phương.

## 0.57 (build 61) — 2027-01-02

### Sửa lỗi
- `touch.on(x, y):press()` ở tốc độ mặc định nhanh trở lại như bản gốc (bản 0.56 mất gần nửa giây).

## 0.56 (build 60) — 2027-01-02

### Sửa lỗi
- Vuốt trên trang của `webview.show` cuộn đủ quãng và trôi theo đà như trong Safari.
- Nhịp của `touch.on():press()` và vuốt từng bước theo đúng cách của bản gốc, kể cả khi màn hình đang vẽ.
- App không bao giờ hỏi quyền thông báo; `app.pop_banner` chạy ngay trên máy mới cài.
- `image:to_matrix` nhận ảnh có cạnh trên 512 điểm.

## 0.55 (build 59) — 2027-01-02

### Tối ưu
- Vuốt từng bước bằng `touch.on(x, y):move()` nhanh hơn, theo nhịp trung bình của bản gốc.
- Xử lý ảnh nhanh hơn: xoay, đổi cỡ, đen trắng, đọc mã QR, chữ theo từ điển điểm (`dm_ocr`, `dm_find_str`) và các lệnh `image.cv` hay dùng.
- Kết nối HTTPS mới tốn ít tính toán hơn; `file.sha512` và `string.to_hex` với dữ liệu lớn nhanh hơn.

## 0.54 (build 58) — 2027-01-02

### Tối ưu
- HTTPS (`ssl.https`, `ssl`, `wss`, TLS của JavaScript) bắt tay nhanh hơn: các mẩu của một lượt gửi đi cùng lúc thay vì chờ máy chủ xác nhận từng mẩu.
- `screen.image()` chụp cả màn hình dùng lại bộ nhớ của ảnh vừa hủy thay vì xin mới mỗi lần.

## 0.53 (build 57) — 2027-01-02

### Sửa lỗi
- `sys.toast` không còn lọt vào ảnh chụp màn hình, như bản gốc. Trước đây OCR, tìm màu và tìm ảnh có thể đọc nhầm chữ của toast rồi trả về sai tọa độ.

## 0.52 (build 56) — 2026-12-29

### Sửa lỗi
- Thư mục gốc: mở một tệp không còn thỉnh thoảng làm ứng dụng thoát.
- `objc.try`, `objc.trycatch` trả đúng ngoại lệ Objective-C thay vì báo lỗi.
- `x509_verify` kiểm chuỗi chứng chỉ thật; trước đây luôn trả `true`.
- Vuốt bằng `touch` nhanh và đều như bản gốc.
- `sys.lchmod_r`, `sys.chmod` với quyền là chuỗi rỗng giữ nguyên quyền của tệp.
- `sys.setuid`, `sys.setgid` và các lệnh cùng nhóm trả 0 khi số không đổi.
- Mô-đun `dm` nhận từ điển và ma trận rỗng, báo lỗi đúng câu của bản gốc.
- JavaScript: `screen.is_color`, `screen.find_color`, `app.isRunning`, `app.dataPath`, kiểu nội dung của `Request`, `Response` và `fetch` trả như bản gốc; `device` có `ecid`, `chipid`, `imei`, `bluetooth_mac`.
- `ui_element.click` trả thêm `action`, `matchedText`, `targetVerified`.
- `dm.LoadDict` báo lỗi khi từ điển quá lớn.

### Bảo mật
- Giấy phép chỉ mở khi máy chủ xác nhận bằng chữ ký. Dùng không cần mạng tối đa 7 ngày từ lần xác nhận gần nhất, kể cả mã vĩnh viễn. Trang giấy phép hiện ngày này.
- Giấy phép tự gia hạn cả khi đóng ứng dụng. Hết thời gian thì script dừng, dữ liệu và script giữ nguyên.
- Lần mở đầu tiên sau khi cập nhật cần mạng một lần.
- Không còn gửi địa chỉ MAC, ECID và mã chip lên máy chủ.
- Web Control từ chối yêu cầu do trang web khác gửi tới. Công cụ và phần mềm kết nối chạy như cũ.
- ZIP, `.xpa` và FTP: tệp hỏng không còn làm script thoát hoặc đầy bộ nhớ máy.
- Cập nhật Brotli, libyaml và các bản sửa bảo mật đã công bố của OpenSSL, libffi, ncnn, quirc.
- OCR báo lỗi khi tệp ngôn ngữ Tesseract hỏng.

## 0.51 (build 55) — 2026-12-29

### Sửa lỗi
- Logo lúc mở ứng dụng luôn đúng cỡ, không còn bị phóng to và méo ở một số máy.
- `jscore`: `createECDH().setPrivateKey`, khoá EC dạng `sec1`, mã hoá `aes-wrap` và AES-KW chạy được trên iPhone.
- `objc.try`, `objc.trycatch` trả kết quả của hàm và nhận một đối số, như bản gốc.
- `objc_setAssociatedObject` báo lỗi khi thiếu đối số thứ ba, như bản gốc.
- Bàn phím số có nút Xong ở ô quyền tệp, ô cổng và biểu mẫu XUI. Nhãn “Cổng” không còn bị ép mất.
- Mở tệp dài ở toàn màn hình không còn nhảy xuống cuối tệp.
- Thư mục gốc: đổi tên luôn điền sẵn tên cũ, màn xem tệp có nút Đóng.
- Ô tìm trong Tuỳ chọn và danh sách ứng dụng nhận chữ không dấu.

## 0.50 (build 54) — 2026-12-29

### Sửa lỗi
- `ssl`: `conn:sethost` từ chối máy chủ có chứng chỉ sai tên. Trước đây hàm nhận tên nhưng không kiểm, script tưởng đã an toàn.
- `ssl`: `sethostflags`, `checkhost` làm đúng mọi cờ và kiểu dấu `*` như bản gốc; lý do của `getpeerverification` trùng bản gốc.
- `dpopen`, `io.popen`: máy đầy bộ nhớ thì báo lỗi; trước đây trả kết quả bị cắt.
- Số quá lớn trong `ui_element`, hộp thoại không còn làm dừng engine.
- Chạm và phím khi thiếu quyền báo không làm được, không còn báo thành công giả.
- `image.cv`: `dilate` không còn xoay ngược nhân; `lanczos4`, `resize` kiểu `area`, `find_transform_ecc`, Farneback, `find_homography` tính đúng như OpenCV 3.4.20.
- Mã QR: góc đầu tiên là góc trên bên trái của mã. `yolo_*`, `paddleocr_*`: chuẩn bị ảnh, tuỳ chọn và thứ tự dòng chữ như bản gốc.
- `jscore`, `ncnn`, Paddle nhận đường dẫn kiểu bản gốc.
- Web Control: nút Chạy chỉ chạy đúng script đang hiện; mỗi lô tải lên có nút Thử lại riêng; thư mục hàng nghìn tệp mở nhanh.
- `app.install` không còn báo lỗi với gói IPA hợp lệ. LuaPanda dừng được ở điểm dừng trong coroutine. `ftpPut` nhận cả địa chỉ trước, tệp sau.
- `image.cv`: `phase_correlate`, `fit_ellipse`, `clahe`, nền MOG2 tính đúng như bản gốc; `hough_circles` có thêm `[1]`, `[2]`, `[3]`.
- `pipe:read(n)` đọc đúng n byte; `setnonblock` trả trạng thái trước đó.
- App: nút RunCommand của giao diện XUI chạy được; lỗi nhật ký và dịch vụ nền được hiện ra.

### Thêm
- `image.cv`: `rho`, nhân có chỗ trống, hit-miss, viền `transparent`; đọc và ghi WebP, HDR, Sun raster.
- Đối tượng của `ev`, `image`, `onnx`, `ncnn`, `coreml`, `jscore` có thêm các hàm của bản gốc mới nhất.
- `profile.list` trả bảng đầy đủ của từng hồ sơ.
- Thanh tìm trong trình soạn toàn màn hình.

### Đổi hành vi, script cũ cần xem lại
- `sz.http.get`, `sz.http.post` chỉ trả nội dung, và chỉ khi mã là 200; `sz.i82.http` trả mã, tiêu đề, nội dung. Hai nhóm này không kiểm chứng chỉ `https`, như bản gốc.
- `sz.ftp.upload(tệp, địa chỉ thư mục)` giữ tên tệp và trả số byte. `sz.ftp.download` trả `true`, hoặc `nil` và lý do.
- `sys.task0(chương trình, …)`: mọi đối số sau là của chương trình, không còn tên riêng. `sys.task` tính đường dẫn tương đối từ thư mục của script.
- `yolo_profile_runtime.attach_segmentation_masks` trả mặt nạ cỡ đầu vào của mạng. `yolo_backend_common.resolve_label_path` trả `nil` với tên không có sẵn.
- `hid_event_register_callback` và `cpdistributed_messaging_center_register_callback` trả về một đối tượng; phải giữ nó trong biến, nếu không hàm sẽ thôi được gọi. Bản gốc cũng vậy.
- `path.scripts`, `path.images`, `path.logs` là `lua/scripts`, `res`, `log`; thư mục cũ đã có thì vẫn dùng.
- `dilate` với nhân không đối xứng cho kết quả khác bản 0.49.
- `screen.surfbytes()` trả một chuỗi điểm ảnh; bản 0.49 trả thêm rộng, cao và cỡ hàng. Cỡ hàng tính bằng `#s // cao`.
- `objc`: lớp không có tên trả `(null)` thay vì `nil`; `objc.tolua` của giá trị đúng trả 1. Cú pháp `s.length()` của bản gốc chạy được, `obj:ten_ham()` vẫn dùng như cũ.
- `objc_retain`, `objc_autorelease` không trả gì, như bản gốc.
- `profile.list()` trả danh sách bảng thay vì danh sách mã hồ sơ; lấy mã bằng `.PayloadIdentifier`.
- JavaScript (`jscore`): với ứng dụng không có, các hàm đọc của `app.*` trả `null` thay vì `[null, lời báo]` (mảng này luôn được tính là đúng). `device.is_vpn_on`, `vpn_status` trả `{ connected, status }`. `sys.ctlbyname` ném lỗi khi tên không có. `dofile` không trả gì; tệp để lại kết quả trong biến toàn cục. `crypto.hkdfSync` trả `Buffer`. Tiêu đề trong `Headers` giữ thứ tự đã thêm. Tất cả như bản gốc.

## 0.49 (build 53) — 2026-12-28

### Thêm
- `require('paddleocr_ncnn_dict')`: danh sách chữ của PP-OCRv5, trùng bản gốc từng mục.
- `lcurl`, `ssl`, `http.download` nối được máy chủ chỉ có TLS 1.0 hoặc 1.1. Kết nối tới máy chủ mới không đổi.

### Đổi giao diện theo bản gốc
- `dialog()`: kéo thanh tiêu đề xuống thì thẻ đi theo ngón tay, quá nửa thì đóng như bấm X.
- `sys.input_box`: khi XtouchPR đang mở, kể cả chạy nền, là hộp thật của iOS và bàn phím mở sẵn. Hộp nằm cao hơn trước vì có bàn phím; script tự chạm nút theo toạ độ cần xem lại.

### Sửa lỗi
- `file.zip` khi máy đầy bộ nhớ báo lỗi và giữ tệp zip cũ; trước đây báo thành công và làm hỏng tệp cũ.
- Tệp tạm của lần ghi bị ngắt được dọn sau một ngày.
- Máy Plus và mini: chấm chạm và hộp thoại dùng cùng kích thước màn hình với `screen.size`.
- `file.set_line`, `file.insert_line`: câu lỗi có đường dẫn như bản gốc.

### Nhanh hơn
- Web Control: ảnh nhỏ cạnh danh sách script tốn ít CPU điện thoại hơn khi màn hình đứng yên.

## 0.48 (build 51) — 2026-12-27

### Sửa lỗi
- Web Control: trang Màn hình hiện trọn khung máy; đổi trang không tải lại toàn bộ; ảnh nhỏ không tải liên tục khi màn hình đứng yên; trang Cập nhật hết lẫn tiếng.
- `ui_elerthelper` chỉ bấm mỗi hộp cảnh báo một lần; trước đây có thể bấm hai lần.
- `jscore`: `os.constants` có đủ mã lỗi và tín hiệu của iOS. Thêm `net.BlockList` `toJSON`/`fromJSON`, `net.SocketAddress.parse`, `crypto.ECDH.convertKey`, `ecdh.setPublicKey`, `AssertionError.toJSON`, `StringDecoder.lastTotal`, `CompressionStream` và `DecompressionStream` trong `stream/web`. `BlockList.rules` theo đúng thứ tự thêm vào.

## 0.47 (build 49) — 2026-12-27

### Đổi giao diện theo bản gốc
- `dialog()`: thẻ trượt lên với tiêu đề lớn, nút X ở góc phải, nút gửi ở hàng cuối. `add_radio` và `add_checkbox` là nút xếp lưới theo `num_per_line`. Danh sách chọn và ô nhiều dòng mở trang riêng. Ngày giờ là hai ô nhỏ, chạm vào thì hiện bánh xe.
- `dialog():timeout(s)`: số giây còn lại hiện ở cuối màn hình. Chạm vào hộp thoại thì ngừng đếm, hộp thoại chờ tới khi bấm X hoặc nút gửi.

- `sys.alert`, `sys.input_box`: nút đầu tiên (mặc định) nằm bên phải khi có hai nút, dưới cùng khi có ba nút, như hộp thoại của iOS mà bản gốc dùng. Số thứ tự trả về không đổi. Script tự chạm vào nút theo toạ độ cần xem lại.

### Sửa lỗi
- `ocrText`, `localOcrText` đọc ảnh xám như bản gốc, chữ ra giống bản gốc hơn hẳn khi đọc cả màn hình.
- `jscore`: lệnh con kết thúc với mã khác 0 thì câu lỗi là `Command failed: <mã>`; `exec`, `execFile` có thêm `stdout`, `stderr` trong lỗi.

## 0.46 (build 48) — 2026-12-27

### Đổi cách chạy theo bản gốc, script cũ của XtouchPR có thể phải sửa
- `image:qr_scan` trả danh sách `{ result =, type = }`, trước đây là danh sách chữ. `image:qr_decode` chỉ đọc mã QR, mã vạch dùng `qr_scan`.
- `ocrText`, `localOcrText` và `ocr_text{ engine = 'text' }` đọc bằng Tesseract. Muốn đọc bằng Apple thì dùng `apple_ocr` hoặc `ocr_text()` không đối số.
- `image.new_text_image` có bảng tuỳ chọn mà không nêu màu: chữ đen, nền trong suốt.
- `jscore`: `ocr_text()` của canvas đọc bằng Paddle, `apple_ocr()` đọc bằng Apple.

### Nhanh hơn
- `image:resize`, `cv_detect_templates` (ORB), `cv_find_image`, `find_image` với ảnh có phần trong suốt, xoay ảnh; đọc phần tử ở màn hình chính.

### Thêm
- `lcurl`: SCP, SFTP, SMB, NTLM. `openssl` 0.11.1.
- `jscore`: gọi hàm C (`require('ffi')`), canvas PDF, `captureCanvas` theo vùng, `dns` hỏi máy chủ tự chọn.
- `dialog()`: ô nhiều dòng, ô mật khẩu, giới hạn độ dài, kiểm bằng biểu thức, chân nhóm, giới hạn giờ và số mục chọn.
- `ui_element`: `hit_test = true` dò thêm theo lưới.
- Web Control: con lăn chuột chỉnh được thời lượng vuốt và quãng kéo ngược trước khi nhả.

### Sửa lỗi
- `socket.http` mở được địa chỉ có `?` ngay sau tên máy chủ.
- `dmOcrText`, `dmFindText`, `tsOcrText`, `tsFindText` trả thêm danh sách vị trí; danh sách rỗng của `plist.load`, `app.all_procs` thành `[]` khi `json.encode`.
- `screen.is_colors` với độ giống âm, `string.compare_version` với số có dấu, nhiều câu báo lỗi giống bản gốc.
- Tệp tạm do ghi dở để lại quá một ngày được dọn khi mở ứng dụng.

## 0.45 (build 47) — 2026-12-27

### Đổi cách chạy theo bản gốc, script cũ của XtouchPR có thể phải sửa
- `utils.add_contacts` chỉ nhận bảng; `webview.show` cần đủ đối số; `thread.timer_start` không nhận số giây dạng chữ. Gọi sai thì báo lỗi như bản gốc, không làm bừa.
- `yolo_coreml.new` cần `compiled_model_path`; `compile_model_cached` nhận đường dẫn dạng chữ.
- `image:cv_detect_templates`: `confidence` tính như bản gốc nên thấp hơn trước nhiều. Mức mặc định 90 thường không ra kết quả, thử `score_thresh` khoảng 50. `detector = 2` nay là SURF như bản gốc.
- `image:resize` dùng bộ lọc Lanczos như bản gốc; `is_colors` không có mức giống thì là 90; `find_image` chỉ nhận ảnh nằm trọn trong vùng tìm.

### Sửa lỗi
- `http` gửi tệp kiểu multipart: bảng `{ path =, data =, filename =, type = }` nay gửi đúng nội dung tệp, trước đây gửi chữ `table: 0x…`.
- Script sau không còn dùng lại tên và mật khẩu mà script trước ghi trong địa chỉ web.
- `wss://` nối được với máy chủ cần tên máy chủ (SNI), kể cả qua `copas`.
- `ui_element`: đọc đủ ô chứa và thanh trạng thái như bản gốc; `hitVerified` đúng khi script chạy nền; `springboard_state` biết có cảnh báo hệ thống đang hiện hay không.
- Chạm và phím tự xin lại quyền gửi khi iOS từ chối một lần.
- Hộp thoại nhập chữ hiện trên ứng dụng khác: chữ luôn tới script, trước đây có lúc kẹt tới khi mở XtouchPR.
- Danh sách kết quả của `ocr_text` và `apple_ocr`: `json.encode` cho ra mảng như bản gốc.

### Thêm
- `image.cv`: `cv.xfeatures2d.surf`. `yolo_profile_runtime`: đủ 30 hàm.
- `jscore`: `child_process` có luồng vào ra trong lúc chạy, Brotli, Diffie-Hellman, `X509Certificate`, `fs.watch`, `require.register`.
- `jscore`: `require('canvas')` (vẽ hình, chữ, ảnh, `toBuffer`). Ảnh trong JavaScript là context canvas như bản gốc, nên `copy`, `crop`, `resize`, `find_color` của nó trả về Promise.
- Web Control: bàn phím máy tính gõ như bàn phím thật, luồng hình liên tục, chỉnh con lăn chuột, lấy màu từ màn hình máy khác, lật ảnh khi tạo font, chép danh sách UDID và số sê-ri.

## 0.44 (build 45) — 2026-12-26

### Sửa lỗi
- `sys.input_text` không còn rớt chữ: bản trước bấm Cmd+V quá sớm sau khi đặt bộ nhớ tạm, có lúc ứng dụng phía trước dán ra rỗng. Nay chờ như bản gốc (một lần gọi khoảng 0,65 giây, có Enter khoảng 1,1 giây).
- Web Control, “Bàn phím máy tính”: gõ liên tục không còn mất chữ, Enter và các phím khác tới sau chữ đã gõ trước nó.

### Nhận dạng ảnh (theo bản gốc 1.3.8-20261225)
- `yolo_ncnn`: mô hình điểm khớp (`task = "pose"`) và mặt nạ (`task = "seg"`) cho kết quả đúng, có `keypoints` và `mask`. Trước đây các số này bị đọc nhầm thành lớp.
- `yolo_ncnn`: cỡ ảnh vào mặc định 1024 cho `obb`, 224 cho `classify`. Trước là 640 cho mọi loại nên khung lệch.
- `yolo_onnx`, `yolo_ncnn`: nhận `profile`, có `pose()` và `segment()`.
- `paddleocr_ncnn` có sẵn từ điển PP-OCRv5 khi không đưa `dict_path`, nhận thêm `rec_bin_path`, `det_bin_path`.

### Đổi theo bản gốc (JavaScript trong `jscore`, hỏi trên 1.3.8-20261225)
- `WebSocket`: tin dạng chữ tới dưới dạng chuỗi (trước là Buffer). `onmessage` nhận thẳng chuỗi hoặc Buffer, `onclose` nhận thẳng mã số và lý do. Script viết kiểu trình duyệt (`ev.data`, `ev.code`) vẫn chạy trong lúc hàm nhận đang chạy.
- `dns.lookup('localhost')` trả 127.0.0.1 trước ::1.
- Luồng `zlib` (`createGzip`, `createInflate`…) trả từng đoạn khi ghi và khi `flush()`; `params()` đổi mức nén giữa chừng.

## 0.43 (build 44) — 2026-12-26

### Thêm (image.cv, theo bản gốc 1.3.8-20261225)
- **Tìm và so điểm đặc trưng:** `features2d.orb`, `brisk`, `sift`, `akaze`, `flann_matcher`.
- **Nhận dạng:** `objdetect.cascade_classifier` (tệp XML kiểu mới và kiểu cũ), `objdetect.hog_descriptor` (dò người), `aruco.detect_markers`, `imgproc.line_segment_detector`, `imgproc.grab_cut`.
- **Chuyển động và video:** nhóm `video` (`calc_optical_flow_pyr_lk`, `calc_optical_flow_farneback`, `find_transform_ecc`, hai `background_subtractor`) và `videoio` (đọc, ghi AVI MJPG và H.264).
- `cv._VERSION` là `1.5.0`. Còn thiếu so với bản gốc: `xfeatures2d.surf` (bằng sáng chế).

### Thêm (chạy mô hình)
- `ncnn` chạy mô hình thật (`net`, `run`, `extractor`), `yolo_ncnn`, `paddleocr_ncnn`; một phần `yolo_coreml` và `yolo_profile_runtime` (phần chưa có báo lỗi rõ ràng).

### Thêm (JavaScript trong `jscore`)
- Môi trường kiểu Node: `require`, `fs`, `path`, `events`, `buffer`, `util`, `stream`, `timers`, `os`, `process`, `url`…
- Mạng: `net`, `dns`, `dgram`, `tls`, `http`, `https`, `fetch`, `WebSocket`, `WebSocketServer`, `XMLHttpRequest`.
- `crypto` (cả `crypto.subtle`), `zlib`, `child_process`, `form-data`, và các module `xxt:*` (`image`, `screen`, `touch`, `key`, `app`, `device`, `sys`, `plist`, `pasteboard`).
- Chưa có: `canvas`, Brotli, `X509Certificate`, Diffie-Hellman kiểu cũ, `child_process.fork`.

### Thêm (hệ thống)
- `ui_element.observe` theo dõi thật thay đổi trên màn hình; đối tượng dispatch source đủ 7 phương thức; `require('CPDMsgCenter')`; đường ghi của `wificonf/ethconf.set_config`.

### Thêm (Web Control)
- Trang web có đủ 11 ngôn ngữ như ứng dụng, tự chọn theo trình duyệt, đổi được ở menu.
- Trang Màn hình: xoay hình 90° (chạm và kéo vẫn đúng chỗ) và “Chuột cứng” (con trỏ thật trên máy).
- Trang Thiết bị: nhập mã giấy phép từ trình duyệt để đổi hoặc gia hạn; nhập sai thì giấy phép đang dùng được giữ nguyên.

### Sửa
- **Máy cài cả XXTouch: XXTouch sập rồi không mở lại được web của nó.** Dịch vụ tìm thiết bị của XtouchPR chiếm cổng UDP 46953 ngay khi cổng trống. Nay máy có cài XXTouch thì để nguyên cổng đó cho nó.
- **Web Control, trang Màn hình: thỉnh thoảng chạm mà máy không nhận.** Chạm đúng lúc trang đang đổi sang hình mới thì cú chạm bị bỏ; nay luôn được gửi.
- **`app.pop_banner` sau khi cài mới** không còn hộp hỏi quyền và không chờ 60 giây; ứng dụng tự cho phép thông báo của mình cả khi vừa cài sạch.
- **Sau khi chạy lâu, `device.front_orien`, `device.is_orien_locked`, khoá xoay, `sys.dismiss_alerts` và việc giữ màn hình sáng có thể ngừng hoạt động** cho tới khi khởi động lại dịch vụ. Nay tự hồi phục sau 5 giây.
- `dispatch_source_register_callback` đúng thứ tự tham số của bản gốc (tên loại, handle, mask, hàm); `set_config` khi từ chối trả `false` kèm câu lỗi.
- Nhiều tuỳ chọn, giá trị mặc định và câu lỗi của `image.cv` và `jscore` sửa theo câu trả lời của bản gốc trên máy; khung của `cascade_classifier` là số thực.
- **Đổi hành vi trong JavaScript:** `msleep` và `mSleep` trả về một promise và không dừng script, như bản gốc. Muốn chờ thì viết `await msleep(…)` hoặc dùng `mSleepSync`. `url`, `querystring`, `Buffer`, `assert` cũng trả lời như bản gốc (kể cả chỗ khác Node).
- **Đổi hành vi của `yolo_ncnn`:** `input_size` và `imgsz` không có tác dụng, như bản gốc (luôn 640); mô hình cỡ khác thì đặt `input_width` và `input_height`.
- JavaScript: mảng byte có vị trí đầu khác 0 không còn bị đọc và ghi sai chỗ.

## 0.42 (build 41) — 2026-12-26

### Thêm
- **Quyền giả lập vị trí:** `Entitlements.plist` khai báo `com.apple.locationd.simulation`; `require('simulated_location')` (`set`, `append`, `reset`) trả `true` trên máy thử như bản gốc mới nhất thay vì câu báo thiếu quyền.

## 0.41 (build 40) — 2026-12-25

### Thêm (Web Control, so với bản gốc 1.3.8-20261225)
- **Trang Màn hình:** gõ bằng bàn phím máy tính (công tắc “Bàn phím máy tính”, Esc để tắt); con lăn chuột trên hình cuộn màn hình máy (chọn cuộn / cuộn ngược / tắt); thẻ “Bộ nhớ tạm” đưa chữ vào bộ nhớ tạm của máy và lấy chữ về.
- **Danh sách script:** thả cả thư mục vào trang để tải lên, giữ nguyên cây thư mục.
- Lần đầu mở Web Control, ngôn ngữ theo trình duyệt (trình duyệt không phải tiếng Việt thì hiện tiếng Anh); vẫn đổi được ở menu.
- `/encript.html` (địa chỉ của bản gốc) nay là trang nói rõ XtouchPR không tạo được tệp `.xxt`, thay cho lỗi 404.
- Bảng so từng trang với bản gốc và phần còn thiếu: docs/ORIGINAL-20261225.md, mục “Web control”.

### Sửa
- **Tác vụ “Hằng ngày” không còn chạy hai lần sát nhau sau một ngày bị lỡ.** Lần chạy bù diễn ra trong vòng 1 giờ trước giờ hẹn thì tính luôn cho giờ hẹn đó; chạy bù sớm hơn thì giờ hẹn hôm nay vẫn chạy như cũ.
- Tác vụ “Mỗi N phút/giây” giữ đúng mốc đã định (không còn trôi 0,1–1 giây mỗi chu kỳ). Lần chạy trễ từ nửa chu kỳ trở lên (engine bận, app đóng) thì tính lại từ lúc chạy như trước.
- Tác vụ hẹn giờ tới hạn lúc đang ghi thao tác thì chờ ghi xong mới chạy, như khi có script đang chạy.
- Script khởi động gặp “Engine đang bận” (một tác vụ lịch chạy bù trước, một script được chạy tiếp) không còn bị bỏ: thử lại sau 1, 2, 4, 8, 15 giây rồi mỗi 30 giây, tối đa 10 phút; nhật ký có dòng báo đang chờ. Tắt mục này hoặc chọn script khác trong lúc chờ thì lần chờ bị huỷ.
- Script khởi động chạy đúng một lần cho mỗi lần bật nguồn máy và mỗi bản cài, kể cả khi không có gì giữ tiến trình nền (trước đây mỗi lần mở app là chạy lại). Sau khi cập nhật lên bản này, script chạy thêm một lần.
- Tắt/bật “phím âm lượng” từ trang web có hiệu lực ngay trong app đang mở, không cần mở lại.
- `mv` của shell có sẵn, khi chuyển giữa hai ổ: không còn xoá thư mục đích đang có tệp; báo `inter-device move failed … unable to remove target: Directory not empty` như coreutils. Thư mục đích rỗng và tệp đích vẫn được thay như trước.
- **Mô-đun Lua mã nguồn mở của bản gốc nay nằm sẵn trong app** (trước đây chỉ nạp được trên máy còn tệp của bản gốc): `serpent` 0.303, `inspect`, `mbox`, `slaxml`/`slaxdom` 0.8, `path.*` 0.3.1, `mqtt.*` 3.4.3, `mobdebug` 0.805, `LuaPanda` 3.3.1 ở mọi script, `lyaml.init`/`posix.init`/`spawn.init`; copas lên 4.12.0 (`copas.future`, `exit`, `waitforexit`, `cancelall`, `gettime`, `issleeping`, `semaphore:release_all`), bánh xe `timerwheel` có `clear`, `coxpcall` đặt `copcall`/`coxpcall`. Chi tiết: docs/ORIGINAL-20261225.md, mục “Mô-đun mã nguồn mở đi kèm”.
- **`require('no_os_execute').cp_r` có thể làm mất dữ liệu (lỗi của 0.40).** Chép một tệp vào chính thư mục đang chứa nó (`cp_r(dir .. '/a.txt', dir)`), hoặc chép một thư mục vào thư mục cha của nó, làm các tệp đó thành rỗng; nay trả `<from> == <to>` và giữ nguyên, như bản gốc. Khi nguồn có một liên kết trùng tên với một thư mục ở đích thì thư mục đó bị xoá; nay giữ nguyên và báo `cannot overwrite directory … with file …`, như bản gốc.
- `cp_r` còn khớp bản gốc ở: liên kết đưa vào làm nguồn thì nằm ở đích dưới tên của thứ nó trỏ tới; tên đích mới mà thư mục chứa nó không có thì báo `cannot create directory "<to>": No such file or directory`; lời báo khi không ghi được tệp là `<đường dẫn>: <lý do> "<đường dẫn>"`; lỗi đọc giữa chừng và lỗi lúc đóng tệp được báo thay vì bỏ qua. Tệp ống/thiết bị không bị đọc (trước đây treo). Một tệp có hai tên (hard link) chép đè lên tên kia thì giữ nguyên (bản gốc làm rỗng tệp). Đã so từng dòng với bản gốc trên máy: docs/COMPAT-STD.md.
- Menu nhấn-giữ của dòng: nhận ô danh sách theo kiểu của nó thay vì theo tên lớp (iOS 16 trở lên).
- **“Thư mục gốc” (trình duyệt toàn máy), ba chỗ có thể mất dữ liệu:** “Chép vào Script của tôi” ghi đè lên script trùng tên mà không hỏi, nay bản chép nhận tên trống kế tiếp (`a 2.lua`); chép một thư mục vào chính nó (ví dụ thư mục `lua` vào “Script của tôi”) chạy mãi tới khi đầy máy, nay bị từ chối ngay (`Invalid argument`), kể cả khi script gọi tới; đổi tên trong thư mục chỉ root đọc được có thể đè mất tệp đã có tên đó, nay báo `File exists`. Ngoài ra chỉ còn chép được tệp thường và thư mục (chép `/dev/zero` không có điểm dừng).
- Đổi tên hoặc xoá trong “Thư mục gốc” một mục nằm trong thư mục nhà: script đang chọn, script khởi động, tác vụ hẹn giờ và bản nháp đi theo, như khi làm ở danh sách chính.
- Chép trong danh sách tệp: nếu tên đích vừa bị bên khác tạo ra đúng lúc đó thì không còn xoá nhầm mục của bên đó khi dọn.
- **Tiến trình nền:**
  - Cài bản mới bằng TrollStore lúc ứng dụng đang đóng không còn làm tiến trình nền tắt hẳn: nó chờ tệp chương trình mới nằm yên (tới 40 giây) rồi tự chuyển sang bản mới.
  - Máy không dựng được tiến trình nền (hoặc nó hỏng quá 4 lần): lịch hẹn giờ nay chạy ngay trong ứng dụng, trước đây phải ra nền rồi vào lại mới chạy.
  - Bấm Dừng đúng lúc script đang `os.restart` (bật `script_on_daemon`): lần tiến trình nền dựng lại kế tiếp không còn tự chạy lại script đã dừng.
  - Tiến trình nền bị tắt giữa lúc chạy script: khi dựng lại, nhật ký có dòng “Tiến trình nền dừng đột ngột khi đang chạy …”, trước đây không để lại gì.
  - Ứng dụng nối lại với tiến trình nền thì đọc lại lịch trước, tránh ghi đè giờ “đã chạy” mà tiến trình nền vừa lưu (tác vụ chạy hai lần).
  - Hai tình huống hiếm làm ứng dụng tự làm một mình cả phiên (mở ứng dụng đúng lúc tiến trình nền đang thoát; hai bên cùng chạm tệp khoá) nay tự thử lại.
- **Trình soạn script:**
  - Bấm “Lưu” khi tệp đã bị xoá hoặc đổi tên ở nơi khác (Web Control, WebDAV, script, “Thư mục gốc”) từng báo lỗi mãi và chỉ còn nút “Bỏ thay đổi”: nay nội dung được ghi lại dưới tên cũ; nếu tên đó giờ là thứ không đọc được như văn bản thì ghi ra bản “(xung đột)” bên cạnh.
  - Tệp có dấu BOM đầu tệp: thụt lề dòng đầu không còn đẩy BOM vào giữa dòng (script báo lỗi cú pháp ở một ký tự không nhìn thấy).
  - Tệp xuống dòng kiểu Windows (CRLF): phím Return chèn đúng CRLF, không còn trộn hai kiểu.
  - Tệp UTF-16: giới hạn 2 MiB tính theo số byte thật sẽ ghi, tránh lưu ra tệp không mở lại được.
- **Web Control / WebDAV:**
  - Máy khách chậm (Wi-Fi yếu) tải tệp lớn hoặc ảnh chụp màn hình bị cắt đuôi: máy chủ ngắt kết nối 2 giây sau khi giao hết dữ liệu cho hệ thống, dù dữ liệu còn đang đi. Nay chờ tới khi gửi hết (dừng nếu 10 giây không byte nào đi được).
  - `POST /api/pasteboard/write` với ảnh khổng lồ (tệp nhỏ nhưng khai kích thước rất lớn) có thể làm tiến trình bị iOS tắt vì hết bộ nhớ: nay từ chối 413 như chiều đọc.
  - WebDAV: `COPY`/`MOVE`/`DELETE` chạy lâu hơn 60 giây làm xong nhưng máy khách lại nhận ngắt kết nối; nay tính giờ từ lúc xong việc.
  - `/spawn` script không phải UTF-8 (GBK, có byte 0): thư mục tạm giữ tối đa 300 tệp, trước đây chỉ xoá theo tuổi 24 giờ nên có thể đầy máy.
  - Kết nối bị huỷ trước khi bắt đầu không còn có thể đọc trên một số mô tả tệp đã đóng.
- **Giấy phép (phía máy):**
  - Ứng dụng báo “Đã kích hoạt” nhưng bấm chạy lại nhận “Chưa xác minh giấy phép.”, lịch và Web Control vẫn tắt (gặp khi script đổi ngày giờ máy rồi đổi lại): tiến trình nền không đọc lại kết quả xác minh nếu ngày hết hạn không đổi. Nay ứng dụng báo cho nó sau mỗi lần xác minh.
  - Ứng dụng đang mở đúng lúc hết hạn mà mã đã được gia hạn trên máy chủ: lần hỏi lại máy chủ tự huỷ chính nó nên vẫn hiện bị khoá. Nay lần hỏi đó chạy trọn.
- **Lệnh tệp của script:**
  - `file.copy` / `file.move` với đường dẫn tương đối mà đích nằm trong nguồn (`file.copy('data', '<thư mục hiện tại>/data/sub')`) tự lồng thư mục vào chính nó hàng nghìn tầng (đo trên máy ở 0.40: 2.825 thư mục trong 30 giây). Nay bị từ chối `Invalid argument` như với đường dẫn đầy đủ.
  - Chế độ ghi đè (`'o'`): bấm Dừng giữa lúc chép làm đích biến mất (bản cũ nằm lại dưới tên `đích.moc-…`). Nay bản mới được dựng xong bên cạnh rồi mới đổi chỗ; dừng giữa chừng thì đích cũ còn nguyên.
  - Hỏi bản gốc rồi giữ nguyên (không phải lỗi): `file.unzip` gặp tệp chắn chỗ một thư mục vẫn trả `true`; `file.zip` của thư mục đang chứa chính tệp zip thì nén luôn tệp zip cũ; đối tượng `touch.on` bị nhả bằng `touch.off(số)` rồi dùng lại sẽ lấy đúng ngón đó.
- Tiến trình bị buộc thoát (script không dừng kịp, cài bản mới) nay nhả mọi ngón tay đang giữ trước khi thoát, kể cả ngón của điều khiển từ xa.
- `screen.capture3` / `screen.surfbytes`: khi không chụp được thì hướng màn hình của script được trả lại.

### Theo bản gốc mới nhất (1.3.8-20261225)
Từ bản này, chuẩn để so là bản gốc mới nhất; mọi dòng dưới đây đã hỏi trực tiếp bản gốc đó trên máy thật.
- Lệnh mới: `sys.assistive_touch()` / `sys.set_assistive_touch(bật)`, `sys.reduce_motion()` / `sys.set_reduce_motion(bật)`, `sys.reduce_motion_slide()` / `sys.set_reduce_motion_slide(bật)`, `sys.autolock_time()` / `sys.set_autolock_time(phút)` (số phút là số thực; không truyền gì hoặc số âm = không bao giờ khoá), `sys.runtime_ports()`, `sys.interface_language()`.
- Hằng mới: `XXT_LOGICAL_HOME_PATH`, `XXT_LOGICAL_CONF_FILE_NAME`, `XXT_DEVICE_SERIAL`, `XXT_RUNTIME_GENERATION`, `XXT_RUNTIME_PORTS`, `XXT_RUNTIME_PROFILE`, `XXT_PREFERENCES_PATH`, `XXT_USER_DEFAULTS_PATH` (hai hằng cuối trỏ tới tệp cài đặt của chính XtouchPR).
- `require('gamepad')`, `require('mouse')` trả về đúng bảng `gamepad`, `mouse`; `unix.raw_readlink`, `unix.raw_symlink`.
- `image.cv`: thêm nhóm `cv.core.*` (41 hàm) và `cv.imgproc.*` (66 hàm) — cùng kết quả với lệnh phẳng (`cv.core.add` = `cv.add`).
- `image.cv` sửa cho khớp: chia ma trận số thực cho 0 nay ra 0 (trước ra NaN, ảnh đổi ra toàn đen); `absdiff`, `add`, `subtract`, `multiply`, `divide`, `compare`, `add_weighted`, `magnitude`, `phase`, `cart_to_polar`, `polar_to_cart` với hai ma trận khác cỡ / khác số kênh / khác kiểu số nay báo đúng câu của bản gốc thay vì tính tiếp; tham số contour không phải bảng báo `table expected, got …`.
- Ngôn ngữ giao diện: thêm 繁體中文, 日本語, 한국어, Español, Português (Brasil), Русский, Français, Deutsch — đủ 11 ngôn ngữ như danh sách của bản gốc (ứng dụng, câu xin quyền của iOS, widget); `localization.set_configured_language` nhận cả 11. Trang Web Control vẫn Tiếng Việt/English.
- `ui_element` 0.6.6 đủ 25 tên (`hit_test`, `get_ui_snapshot_once`, `release`, `springboard_state`, `observe`…), `ui_elerthelper`, đối tượng `app(bundle_id | pid)`, thiết bị ảo bàn phím/chuột/tay cầm là userdata như bản gốc.
- `wificonf`, `ethconf`, `localization`, `app.local_network_permissions`, `sys.respring`, `simulated_location` (cần entitlement `com.apple.locationd.simulation`; chưa có thì trả lý do).
- `jscore`: đủ phương thức context/value, `eval` trả đối tượng giá trị, lỗi dạng JSON như bản gốc.
- `image.cv`: `cv.mat.zeros/ones/eye/from_table/from_bytes`, `bytes/reshape/roi`, `filter_2d`, `sep_filter_2d`, `hough_lines`, `calc_back_project`, `corner_sub_pix`, `watershed`, nhóm `imgcodecs`, `img_hash`, `calib3d`, `features2d.bf_matcher`, `simple_blob_detector`, `objdetect.qr_code_detector`.
- onnxruntime: `release/is_released/is_closed`; mô-đun `yolo_onnx`, `yolo_tracker`, `paddleocr_onnx`; `ncnn` (ma trận và hàm phụ), `paddleocr_ncnn`, `yolo_ncnn`, `ssl.clientparams`. Mô hình ncnn chưa chạy được (chưa nhúng thư viện), lệnh trả lý do.
- Mạng: `async_http_request_object`, `websocket.client_gcd` / `server_gcd`, giới hạn header của `socket.http`, LuaSec `checkhost/sethost`, `vpnconf` 0.9, `XXTEnv`.
- `sys.xtversion()` / `sys.zeversion()` trả chuỗi của bản gốc mới: `1.3.8-20261225111225`.
- Chưa có (nhật ký 41-33): cv `orb/brisk/akaze/sift/surf/flann/hog/cascade`, nhóm `video`, `videoio`, `aruco`, `line_segment_detector`, `grab_cut`; chạy mô hình ncnn; `yolo_coreml`, `yolo_profile_runtime`; `CPDMsgCenter`, `showUI`; runtime kiểu Node trong jscore; `ui_element.observe` nhận sự kiện thật; `wificonf/ethconf.set_config`.

### Công cụ đo
- Đo khung hình trễ ngay trên bản phát hành: có tệp `log/cb_frames_go` lúc mở ứng dụng thì mỗi lần ứng dụng rời màn hình, các khung trễ được ghi vào `log/cb_frames.txt`. Không có tệp đó thì không chạy gì. Tệp `log/cb_menu_shared` bật thử kiểu menu nhấn-giữ “một cái cho cả danh sách” để so với kiểu hiện tại.

## 0.40 (build 39) — 2026-12-25

### Sửa
- **Vuốt danh sách tệp không còn khựng.** Lần vuốt đầu tiên trong một thư mục trước đây rớt 6 khung hình liền (mỗi khung trễ khoảng 50 ms trên iPhone 6s): cứ mỗi dòng mới hiện ra, iOS dựng luôn cả menu nhấn-giữ của dòng đó, mất khoảng 30 ms một dòng. Nay menu chỉ được dựng khi nhấn giữ. Các mục trong menu giữ nguyên.

- **Lệnh đổi quyền và chủ sở hữu nhận tham số như bản gốc.** `sys.lchown_r(path, uid)`, `sys.lchown(path, uid)`, `sys.chown(path, uid)` (thiếu nhóm) trước đây báo lỗi làm dừng script; nay thiếu chủ hoặc nhóm thì phần đó giữ nguyên, như bản gốc. `sys.chmod`, `sys.lchmod`, `sys.lchmod_r`, `sys.lchownmod_r` thiếu quyền (hoặc `''`) thì đặt quyền 0 như bản gốc thay vì báo lỗi; chuỗi quyền 3 hoặc 4 chữ số bát phân hoặc 9 chữ kiểu `rwxr-xr-x`; lời báo lỗi khi sai tham số khớp bản gốc. Chi tiết: docs/COMPAT-STD.md.

### Thêm những gì bản gốc có mà XtouchPR còn thiếu
- `require('no_os_execute')` đủ 12 tên như bản gốc (trước chỉ có `rm_rf`): `mkdir_p`, `cp_r`, `rm_rf`, `clear_dirs`, `lchmod_r`, `lchown_r`, `lchownmod_r`, `killall`, `run_cmd`, `system`, `respring`, `_VERSION`. `rm_rf` nay trả danh sách lỗi như bản gốc (trước trả `true`/`false`). Chi tiết: docs/COMPAT-STD.md.
- `require('dm')._VERSION`.
- Đã đối chiếu toàn bộ 748 tên lệnh trong tài liệu công khai của bản gốc mới nhất (build 20261225) và 117 mô-đun có trong máy bản gốc: ngoài hai mục trên không còn tên nào thiếu.

## 0.39 (build 38) — 2026-12-25

### Thêm những gì bản gốc có mà XtouchPR còn thiếu
- **Ghi thao tác**: mọi lần chạm và phím bấm, ở ứng dụng nào cũng được, thành một script `rec_….lua` trong “Script của tôi”. Bắt đầu từ menu phím âm lượng, từ Khác → Ghi thao tác, hoặc từ trang Màn hình trên web; dừng bằng phím âm lượng. Trong script có `play_speed` (tốc độ) và `play_times` (số lần lặp).
- **Thư mục gốc**: Khác → Thư mục gốc duyệt mọi thư mục của máy; mở, chép về, đổi tên, xoá. Quyền và chủ sở hữu của tệp đổi được ở đây và trong “Chi tiết mục” của danh sách script.
- Chạm vào tệp `.ipa`, `.tipa`, `.mobileconfig`, `.deb` thì hiện thông tin gói và nút cài, hoặc mở bằng ứng dụng khác.
- **Kiểm tra cập nhật** trong Khác → Giới thiệu XtouchPR; có bản mới thì hiện ngay ở mục đó.
- “Giữ màn hình sáng” (`no_idle`) có tác dụng khi truy cập từ xa đang bật, không cần mở XtouchPR. `device.reset_idle()` cũng vậy.
- “Tự chạy lại script khi dịch vụ lỗi” (`script_on_daemon`): tiến trình nền hỏng thì script đang chạy được chạy lại; hỏng năm lần liền thì thôi.
- `sys.task`: thêm `getpid`, `set_args`, `set_exe_path`.
- `require 'unix'` nay là thư viện lunix thật, đủ 548 tên như bản gốc (trước thiếu 76 hàm và 220 hằng số). `require 'openssl'` là lua-openssl 0.11.0 trên OpenSSL 1.1.1w, đủ 191 hàm (trước thiếu 117).
- XtouchPR tự cho phép thông báo của chính nó, không còn hộp hỏi của iOS; `app.pop_banner` chạy được ngay trên máy mới cài, kể cả khi ứng dụng đang đóng (trước đây chờ 60 giây rồi báo lỗi).
- `device.forget_wifi` quên được mọi mạng đã lưu; `sys.user_tracking`, `sys.personalized_advertising` đọc và đổi được.
- `/set_record_volume_up_on` và các lệnh cùng nhóm nay có tác dụng.

### Sửa
- Đã thử trên iPhone không jailbreak (iOS 15.8.5, TrollStore): vuốt đóng ứng dụng thì web, script, khoá màn hình, tự dựng lại đều chạy như máy jailbreak.
- `device.mute_on` ở lần gọi đầu sau khi cài không còn báo “hệ thống không đổi trạng thái”.
- Script tự kết thúc bằng `sys.kill("<số của chính nó>", 9)` (số viết dạng chữ) hoặc `os.execute("kill -9 " .. sys.getpid())`: chỉ script dừng. Trước đây cách thứ nhất làm cả dịch vụ nền khởi động lại, cách thứ hai không dừng script.
- Rời XtouchPR sang ứng dụng khác và quay lại nhanh hơn nhiều: trước đây mỗi lần như vậy cả giao diện được dựng lại (0,64 giây và 0,73 giây CPU trên iPhone 6s, nay 0,24 và 0,25). Script gọi `app.run` khi XtouchPR đang mở: ứng dụng kia lên trước sau 0,3 giây thay vì 1,5 giây.
- Script gọi `hid_stop_record` không còn làm mất bản ghi thao tác đang chạy của ứng dụng; phím còn giữ lúc dừng ghi không bị “kẹt” khi phát lại.
- Đổi quyền trên một liên kết không còn đổi nhầm thư mục đích.
- Cửa sổ của script không còn bị chuyển sang cách cũ khi lúc đó có cửa sổ của ứng dụng khác phủ mờ màn hình.
- `app.pid_for_bid` với mã của chính XtouchPR trả số tiến trình của ứng dụng, không phải của tiến trình nền.

## 0.38 (build 37) — 2026-12-25

### Chạy nền thật như bản gốc
- Script, web điều khiển, lịch chạy, dịch vụ mạng và phím âm lượng chuyển sang một tiến trình nền riêng. Ứng dụng chỉ còn là màn hình của nó. Vuốt đóng XtouchPR không dừng gì cả: `http://IP:46980` vẫn trả lời, script đang chạy vẫn chạy, xem nhật ký, dừng, tạm dừng từ web vẫn được. Mở lại ứng dụng thì thấy ngay script đang chạy và nhật ký của nó.
- Tiến trình nền hỏng thì được dựng lại trong khoảng một giây; sau respring tự khởi động lại, không phải mở ứng dụng. Sau khi tắt nguồn thì mở XtouchPR một lần.
- Lịch luôn chạy đúng giờ khi có tác vụ bật, không còn mục “Cho phép chạy lịch khi app ở nền”.
- Phím âm lượng chạy, dừng hoặc mở menu của script đã chọn trong mọi ứng dụng, kể cả khi đã đóng XtouchPR. Menu lúc script đang chạy có thêm “Tạm dừng”. Tắt được ở “Phím tắt”.
- Thông báo (`sys.toast`) và điểm chạm hiện trên mọi ứng dụng.
- Script khởi động chạy một lần khi tiến trình nền khởi động, không còn chạy lại mỗi lần mở ứng dụng.
- `xui.show` và quét mã cần màn hình của ứng dụng: ứng dụng đang đóng thì tự được mở ra.
- Ô nhập chữ của `dialog()` và trang web của script nổi trên ứng dụng khác vẫn hỏi chữ được khi XtouchPR đã đóng.
- `app.front_bid()` và các lệnh dựa vào nó chạy đúng cả trong script nền (`launch_*`, `daemons`), trước đây luôn trả về màn hình chính.
- `device.set_volume`, `device.volume` dùng cách của hệ thống, không cần XtouchPR ở phía trước.
- Phần mềm trên máy tính gửi lệnh rồi chờ điện thoại đóng kết nối không còn mất 2 giây mỗi lệnh (nay 0,1 giây).
- Máy không cho dựng tiến trình nền thì ứng dụng tự làm mọi việc như các bản trước, và nhật ký nói rõ lý do.

## 0.37 (build 36) — 2026-12-25

### Web điều khiển: gọn và dễ dùng hơn
- Menu còn 11 mục thay vì 17. “Giấy phép”, “Giới thiệu” nằm trong “Thiết bị”; “Phím âm lượng”, “Script khởi động” nằm trong “Cài đặt”. Địa chỉ cũ của từng trang vẫn dùng được.
- Mọi trang cùng một khung: thanh trên có trạng thái, Chạy, Tạm dừng, Dừng. Trước đây “Từ điển chữ”, “Nhiều thiết bị”, “Cập nhật” dùng khung khác và không có các nút này. Màu nền và ngôn ngữ chuyển xuống cuối menu.
- Danh sách script: hàng thấp hơn, bấm tiêu đề cột để sắp theo tên, dung lượng, ngày; mặc định chỉ hiện script và thư mục, bấm “Mọi tệp” để xem hết. Có nút chạy và sửa ngay trên hàng, chép đường dẫn, phím “/” để tìm.
- “Soạn mã” khi chưa mở tệp là bản nháp: gõ rồi chạy luôn, không cần lưu (Ctrl+Enter); rời trang quay lại vẫn còn.
- “Màn hình” có ô gõ chữ, tải ảnh màn hình và nhật ký bên cạnh. “Nhật ký” có “Chỉ lỗi” và “Sao chép”.
- “Cài đặt”: chọn script khởi động bằng một ô chọn thay cho danh sách dài; các mục cần jailbreak đầy đủ được gập lại.
- “Ứng dụng” hiện cả ứng dụng cài bằng TrollStore, có nút mở ngay trên hàng.

### Sửa lỗi của web điều khiển
- Tạo tệp mới, “Lưu thành” hoặc tải lên trùng tên không còn ghi đè tệp cũ mà không hỏi.
- Lưu một tệp đã bị sửa ở nơi khác sau khi mở, hoặc một tệp không phải UTF-8, sẽ hỏi trước.
- “Sửa lần cuối” là lúc ghi tệp; trước đây là lúc đổi quyền nên mọi tệp cùng một giờ, và thứ tự sắp xếp cũng sai theo.
- Đang mở menu ⋯ của một hàng mà bấm ⋯ của hàng khác thì menu mới mở ngay; trước đây cả hai cùng đóng.
- Bấm vào tệp ảnh thì xem ảnh, tệp nhị phân thì mở menu; trước đây mở bằng trình soạn mã.
- “Gõ chữ” gửi được chữ kết thúc bằng dấu “]”.
- Mỗi trang không còn dư một đoạn cuộn trống ở cuối.

## 0.36 (build 35) — 2026-12-25

### Thêm
- Kích hoạt và kiểm tra giấy phép gửi kèm thông tin máy tới máy chủ giấy phép: tên máy, kiểu máy, số hiệu, số sê-ri, UDID, ECID, địa chỉ MAC, phiên bản iOS và ứng dụng. Máy đã kích hoạt từ trước tự gửi ở lần mở đầu tiên sau khi cập nhật, không phải kích hoạt lại.
- Trang “Giấy phép & thiết bị” hiện số sê-ri, địa chỉ MAC, UDID, ECID (giữ để sao chép) và nói rõ những gì được gửi đi.

## 0.35 (build 34) — 2026-12-25

### Sửa lỗi
- `ffi`: in một giá trị `enum` ra chữ (`tostring`) không còn làm văng ứng dụng.
- Biểu mẫu “Tác vụ mới” và “Script tự động”: bàn phím không còn che ô soạn mã; trang tự cuộn để thấy chữ đang gõ.
- “Script tự chạy”: tác vụ “mỗi 1 phút” chạy đúng 60 giây một lần; trước đây lịch chỉ được xem mỗi 15 giây nên thành 75 giây.
- Trang web của script vẫn nạp được jQuery và nói chuyện được với script khi ứng dụng khác (ví dụ Facebook có gắn tiện ích) chiếm cổng 46980 trong máy.
- Màu nhấn xanh ngọc dùng cho mọi nút, liên kết và dấu chọn; trước đây nhiều chỗ vẫn là xanh dương mặc định của iOS.
- Chọn giao diện “Tối” hoặc “Sáng” trong Tuỳ chọn: hộp chọn và hộp hỏi cũng theo màu đó, không còn nền trắng giữa trang tối.
- Nút “Chạy” trong “Tự động hóa” và “Điều khiển máy khác” hiện lại hình tam giác; nút tạm dừng không còn bị cắt chữ.
- “Quyền truy cập”: mục chụp màn hình báo đúng khả năng thật của máy; bỏ mục mô phỏng cảm biến vì iOS không cho ứng dụng nào làm việc này.

## 0.34 (build 33) — 2026-12-25

### Sửa lỗi
- Script mở và đóng trang web hoặc cửa sổ của nó rất nhiều lần: tiến trình vẽ cửa sổ có thể bị văng (thấy 1 lần trong 543 lần khi chạy liên tục 30 phút).

### Nhanh hơn
- `json2.decode` nhanh hơn khoảng 25%.

## 0.33 (build 32) — 2026-12-25

### Thêm
- Trang web của script (`webview.show{ html = … }`) luôn dùng được `/js/jquery.min.js`, `$.post('/proc_queue_push', …)` và các lệnh `/proc_*`, kể cả khi tắt “Truy cập từ xa” hoặc bật HTTPS. Dịch vụ nhỏ này chỉ nghe trong máy (127.0.0.1), chỉ trả lời trang của script và đóng khi script kết thúc.
- `key.send_text`, `key.press` khi hộp `sys.input_box` của script đang mở: chữ vào ô thứ nhất, sau RETURN thì vào ô thứ hai, như bản gốc. Trước đây chữ rơi vào ứng dụng phía sau.

## 0.32 (build 31) — 2026-12-25

### Sửa lỗi
- Script đặt biến toàn cục trùng tên như `type`, `app`, `next`, `json`, `file` (hoặc thay hàm của `string`, `table`, `os`…) không còn làm hỏng `require`, `http.get`, `sys.alert`, `thread.dispatch` và nhiều lệnh khác.
- Script chạm liên tục rồi dừng: tối đa 256 sự kiện còn chờ, không còn chạm tiếp nhiều giây sau khi bấm Dừng.
- `find_color`, `is_colors` với danh sách điểm tự chứa chính nó báo lỗi ngay thay vì treo.
- Lỗi của tác vụ nền hiện đúng nội dung trong nhật ký.

### Khớp bản gốc
- `sys.time()` chính xác tới phần triệu giây. `file.copy`, `file.move` với `"m"`: thư mục mới mang giờ hiện tại, tệp bên trong giữ ngày. `plist` ghi được chữ có byte 0.
- Câu báo lỗi của `cv_to_mat`, `tess_ocr`, `qr_scan`, `find_polygon`, `find_image`; thứ tự dòng của từ điển chữ khi sao chép.

### Nhanh hơn
- `sys.realpath`, `resolve_symlinks` khoảng 10 lần; `binaryzation`, `cv_binarize`, phóng to, thu nhỏ ảnh, `screen.keep`.

## 0.31 (build 30) — 2026-12-25

### Sửa sau khi chạy thử và đọc lại mã
- Vuốt dài bằng `touch.on():move()` mất thời gian gần như bản gốc; trước đây nhanh gấp 2 đến 3 lần nên danh sách có thể trôi quá đà.
- Script chạm nhanh rồi kết thúc ngay không để ngón tay còn dính trên màn hình.
- Nhật ký: xem, xoá không còn bị treo khi script ghi liên tục.
- Phím âm lượng luôn dừng được script đang chạy; hộp “Dừng script” tự đóng khi script kết thúc.
- `/write_file` với dữ liệu “====” không còn thay tệp bằng một byte rỗng. Script không phải UTF-8 gửi qua `/spawn` tự chạy lại được bằng `os.restart()`.
- `findMultiColorInRegionFuzzyExt`, `findImage…` với `setScreenScale`, `rotateScreen` với góc lẻ như bản gốc.

## 0.30 (build 29) — 2026-12-25

### Mạng (so từng byte gửi đi)
- `http`: script tự đặt header `Cookie` thì cookie đã lưu của địa chỉ đó bị quên đi như bản gốc; trước đây lần gọi sau vẫn gửi cookie cũ, dễ lẫn tài khoản. `http.*_stream` và `http.sse` không gửi, không lưu cookie.
- `http`: `headers` nhận cả chuỗi JSON; giá trị có dấu không còn bị cắt; `json =` gửi đúng từng byte như bản gốc; sai kiểu tham số thì báo lỗi rõ; nhận nội dung tới 200 MB (trước 64 MB). `progress` gọi đều theo thời gian, trả `true` là dừng.
- `httpGet`, `httpPost`, `ftp.*` đi như curl của bản gốc: không theo chuyển hướng, nhận chứng chỉ tự ký, giữ phần đã tải khi đứt mạng. Đường dẫn FTP tính từ thư mục đăng nhập (trước đây tính từ gốc nên nhiều máy chủ báo không có tệp), tự tạo thư mục khi tải lên.
- `json2.decode`, `http.sse`, form trả lời như bản gốc.

### Script và hộp thoại
- Tác vụ lỗi mà không có hàm xử lý thì cả script dừng với lỗi đó như bản gốc; trước đây lỗi rơi vào `pcall` bất kỳ và script chạy tiếp.
- `table.sort` như Lua 5.3.1, cả khi hàm so sánh dùng `<=` hoặc `>=` (trước đây báo “invalid order function”).
- `require` nhận đường dẫn đầy đủ không đuôi, tệp có BOM hoặc dòng `#!`; thứ tự thư mục như bản gốc.
- `sys.alert`, `sys.input_box`: phím RETURN, ESCAPE do tác vụ khác bấm trả lời hộp thoại; `sys.dismiss_alerts()` từ tác vụ khác đóng được hộp thoại (trước đây `input_box` chờ mãi).
- `webview`: trang dùng được `/js/jquery.min.js`; vị trí không xoay theo `screen.init`; `corner_radius` tính bằng point.

## 0.29 (build 28) — 2026-12-25

### Chạy và dừng script
- Dừng được script khi đang ở ứng dụng khác: lúc script chạy, phím âm lượng mở hộp “Dừng script” (hoặc dừng thẳng nếu đặt như vậy). `key.press("VOLUMEUP")` của script không còn bị hiểu là người dùng bấm.
- Dừng có tác dụng ngay cả khi script lặp quanh lệnh nặng, sắp xếp mảng lớn, đọc JSON lớn hoặc đang nhận chữ; trước có khi chờ hơn 25 giây.
- Bật “Cho phép chạy lịch khi app ở nền” thì lịch chạy tiếp sau khi một tác vụ mở ứng dụng khác.
- Bấm Dừng đúng lúc `os.restart` không còn để ứng dụng thức mãi ở nền. Tệp, ống, cổng mạng mở bằng `posix` được đóng khi script kết thúc.

### Màn hình, ảnh, màu
- Tìm nhiều điểm màu trả đúng chỗ khi điểm phụ nằm bên trái hoặc phía trên điểm đầu, ở cả bốn hướng màn hình.
- `screen.set_scale`, `screen.set_dev_size`: toạ độ tìm được, vùng tìm ảnh, vùng đọc chữ và điểm chạm khớp bản gốc, kể cả khi xoay ngang.
- `screen.compile` trả bộ so khớp dùng bằng `:match()`. `matrix_dict` giữ đúng dòng, thứ tự và vị trí. `cv_to_mat("gray")` và các kiểu màu khác có tác dụng.
- `image.cv`: vẽ chữ, tìm hình tròn, đổi màu Lab đúng từng điểm ảnh. Đen trắng, thu nhỏ, ảnh xám, thay màu nhanh hơn 2 đến 12 lần.
- `ocr_text`, `screen.ocr_text`, `apple_ocr`, `detect_rectangles` nhận `async = true`.
- Không còn nút Dừng màu đỏ đè lên trang web của script khi phím âm lượng dừng được script.

### Chạm và phím (so từng sự kiện)
- Đường kéo của `touch.on():move()` đi đúng từng điểm; điểm ngoài màn hình kéo về mép; nhiều ngón theo số ngón; lực và góc thay đổi nhẹ mỗi lần như bản gốc, `touch.set_mode(1)` giữ góc bằng 0.
- `touch.send_multi` nhận đúng dạng của bản gốc. `:sleep()` của ngón tính bằng giây.
- `setScreenScale` có tác dụng với mọi lệnh `touch.*` và `screen.*`, không đụng tới `pos`.
- `key.press('!')` tự giữ Shift, không giữ phím khi có thêm tham số; `sys.input_text` chờ ứng dụng nhận chữ xong mới trả về.
- `multiColTap` chờ màu xuất hiện, `snapshot`, `snapshotRegion`, `findImage…`, `rotateScreen` như bản gốc. `hid_start_record` không mất sự kiện khi script chạm nhanh.

### Mô hình
- CoreML chạy được khi XtouchPR ở nền: không dùng được GPU thì tự chuyển sang CPU. `new_vision_request` có đủ `input_…`, `output_…`; khung là số nguyên.
- `ddddocr`, `captcha_recognizer` chạy bằng tệp `.onnx` của người dùng. `sample_logits` với `seed` cho đúng dãy số của bản gốc. `utils.qr_encode` vẽ giống bản gốc.

### Tệp và hệ thống (so cả những gì còn lại trên đĩa)
- `file.copy` giữ ngày và quyền của thư mục. `file.list(thư_mục, true)` trả từ trong ra ngoài, có cả chính thư mục đó ở cuối. `file.find` thấy tệp ẩn, hiểu `[^…]`.
- `file.unzip`: gói zip làm trên Windows, DOS hoặc có tên GBK, Shift-JIS giải nén đủ tệp; trước đây những tệp đó bị bỏ qua mà không báo.
- `sys.chmod` đi qua liên kết, nhận `"rwsr-xr-x"`; `sys.lchmod_r` đổi chính các liên kết. `sys.rnd()` bỏ qua tham số. `sys.getpgid`, `os.setenv(tên, nil)`, `getProcess().path`, `bypass_jetsam(pid)` như bản gốc.
- Chỗ iOS báo “Read-only file system” cho ứng dụng nay hỏi tới tiến trình root. Lệnh `diff` của shell in như GNU diff.

### Điều khiển từ xa
- `/spawn`, `/check_syntax` nhận script dài hơn 256 KB, không phải UTF-8, chunk đã biên dịch. `/write_file` với dữ liệu mã hoá sai không còn ghi đè tệp cũ bằng tệp rỗng.
- `/applist` đúng danh sách của bản gốc; `/proc_*`, `/mkdir`, `/remove_file`, `/rmdir`, `/rename_file`, `/snapshot`, `/is_running`, `/api/file`, `/api/system/log` trả lời như bản gốc.
- 64 kết nối bỏ dở không còn khoá người khác ngoài cửa. Bốn trang còn thiếu có tiếng Anh; tên script dài không đẩy nút Dừng ra ngoài màn hình; trang Nhật ký không lặp dòng sau khi nối lại.

### Trình soạn thảo và nhật ký
- Mở được script tới 2 MiB, lưu đúng bảng mã GBK, UTF-16; “Kiểm tra cú pháp” không báo sai với tệp có BOM hoặc dòng đầu `#!`.
- Dòng nhật ký rất dài không làm đứng màn hình; ghi nhật ký dồn dập không làm đầy bộ nhớ. `lpeg.P` với số rất lớn báo lỗi thay vì hỏng bộ nhớ.

## 0.28 (build 27) — 2026-12-24

### Khớp bản gốc
- Tìm màu trên màn hình sau `screen.init(1)`, `(2)`, `(3)` (máy nằm ngang hoặc lộn ngược): khi có nhiều điểm cùng khớp, điểm trả về là điểm đầu tiên theo chiều đứng của máy, như bản gốc. Trước đây là điểm đầu tiên theo chiều đã xoay. Áp dụng cho mọi dạng của `screen.find_color`, `find_all` và nhóm `findMultiColor…`.
- `getVPNStatus().status` là chuỗi rỗng khi VPN tắt. `findMultiColorInRegionFuzzyByTable` nhận một màu.

## 0.27 (build 26) — 2026-12-24

### Khớp bản gốc (ghi lại từng sự kiện chạm trên iPhone với cả hai bản)
- `touchMove` nhảy thẳng tới điểm mới. Trước đây ngón tay bị kéo từng điểm một: 634 sự kiện, hơn 300 ms cho một lần đi xa.
- `touchDown`, `touchMove`, `touchUp` dùng đúng số ngón script đưa (0 đến 29).
- `moveTo`: bước mặc định 1, không chờ giữa các bước, các tham số sau `step` được bỏ qua. `moveTowards`: góc tính bằng radian, bước mặc định 5. `moveZoomIn`, `moveZoomOut` theo đúng đường đi của bản gốc.
- `tap` giữ 15 ms như `touch.tap` (trước đây 50); `randomTap` cũng vậy; `pos:click` 30 ms, `pos:dbclick([ms[, nghỉ]])`; `pos:touch_move_to(đích[, bước[, nghỉ cuối[, nghỉ mỗi bước]]])` có đoạn nhích vào đích.
- `touch.on(…):step_len(2.5)` giữ phần lẻ của bước.
- `find_color({ màu, độ_lệch }[, trái, trên, phải, dưới])` cho `screen` và ảnh: trước đây báo lỗi.
- `screen.capture3()` trả dữ liệu PNG. `screen.ocr_text` chỉ nhận bốn số như bản gốc; trước đây dạng bảng chạy nhưng bỏ qua tuỳ chọn.
- Câu báo lỗi của `screen.find_color`, `screen.is_colors` nêu tên tham số như bản gốc.
- `sys.available_memory()` tính bộ nhớ đang trống; trước đây cộng cả phần chưa dùng gần đây nên lớn gấp nhiều lần.

### Cải thiện
- Đọc chữ bằng Paddle nhanh hơn trên ảnh lớn; kết quả giữ nguyên từng số.
- Nếu ứng dụng vẫn chạy bản cũ sau khi cài bản mới, nó báo và cho đóng để mở lại.

## 0.26 (build 25) — 2026-12-24

### Thêm
- Nhận chữ bằng Paddle như bản gốc: `ocr_text{ engine = "paddle" }`, `img:paddle_ocr()`, `image.cv.new_paddle_ocr`, `paddle_ocr_init`, và nhận vật `new_paddle_yolov3`. Trước đây Apple Vision đọc thay mà không báo. Bộ mô hình `ppocr_ch` có sẵn trong ứng dụng; đặt bộ khác vào `1ferver/models/<tên>` rồi ghi `lang = "<tên>"`. Tài liệu: `docs/PADDLE-OCR.md`.

## 0.25 (build 24) — 2026-12-24

### Khớp bản gốc
- `onnxruntime` và `coreml`, đo trên iPhone với bản gốc: `tensor_from_quad`/`tensor_from_quads` nhận `interpolation = "linear"`, `cubic`, `area`, số của OpenCV và mọi kiểu viền; tứ giác được nắn về kích thước thật, xoay nếu dọc, rồi mới thu phóng. Trước đây `paddleocr_onnx` dừng ở lệnh này.
- `mask_iou` với `compare_size` cắt hai mặt nạ theo khung rồi so hình dạng (dùng để chọn khe captcha); `proto_masks` lấy ngưỡng 0; `decode_dense_detection` giữ phần ngoài ảnh khi `clip_boxes = false`; cắt giữa ảnh lệch một điểm; `add_batch = false` bỏ chiều batch.
- `ort.session`: mô tả đầu vào/ra, metadata, vùng nhớ, `run_options`, `sequence`, `map`, `optional`, tensor chuỗi và câu báo lỗi theo bản gốc.
- Chạy một mô hình nhỏ không còn chờ theo nhịp 4 ms.

### Sửa lỗi
- `image.cv`: `bitwise_and`, `bitwise_or`, `bitwise_xor`, `bitwise_not` và `norm` dùng lại mặt nạ truyền vào (0.23 và 0.24 bỏ qua nó, bộ lọc màu của `ddddocr` vì vậy sai). `reduce(…, "avg")` trả cùng kiểu với ảnh đưa vào.

## 0.24 (build 23) — 2026-12-24

### Thêm
- ONNX Runtime 1.24.4 nằm trong ứng dụng (đúng phiên bản của bản gốc, nặng thêm khoảng 9 MB khi tải): `require('onnxruntime').session(…)` mở và chạy mô hình `.onnx`, cả qua CoreML. Trước đây trả `nil`.

### Khớp bản gốc
- Hàng đợi `proc_queue_*`: thêm chuỗi rỗng trả số phần tử đang có (trước đây trả 0); giới hạn không phải số nguyên dương được bỏ qua, trước đây là lỗi hoặc làm mất phần tử đầu. Tên rỗng, tên dài hơn 256 byte và tên có byte 0 dùng được.
- `table.deep_copy` chép cả metatable (kể cả `__gc`, `__mode`) và dùng `__pairs`.
- `clear.keychain(tên)` trả `"ok"`. Câu báo lỗi của `proc_dict_run` và `clear.app_data` đúng chữ của bản gốc.

## 0.23 (build 22) — 2026-12-24

### Khớp bản gốc
- Luồng: `thread.wait` chờ được hẹn giờ, `thread.kill` dừng được hẹn giờ, hàm báo lỗi của `thread.dispatch` chạy trước khi `thread.wait` trả về; `thread.dispatch` sau `thread.disable()` là lỗi thay vì treo.
- Hộp thoại: ô có `get`, `set`, `remove_from_dialog`; giá trị mặc định và kiểm tham số của các hàm `add_*`. `sys.alert(text, "x")` và `dialog(text, {})` là lỗi tham số, không còn treo.
- `xui.set` và `xui.write` nhận byte không phải UTF-8, bảng trộn và danh sách. `table.load_string("return ...")` bị từ chối. `sys.remove_all_xattrs` trả `false` kèm lý do.
- `image.cv`: các hàm nhận bảng tuỳ chọn ở cuối (`return_image`, `inplace`, `return_threshold`, `return_hierarchy`…); `set_to`, `line`, `rectangle`, `circle`, `put_text`, `flood_fill` trả bản sao thay vì sửa ảnh đưa vào; tên và số của các kiểu chuyển màu, thứ tự tham số, làm tròn, câu báo lỗi theo bản gốc. Màu HSV không còn lệch một mức trên ảnh rộng.
- `image.oper_merge`, `detect_templates`, `load_pixels_data`: kết quả và lỗi như bản gốc. `getmetatable` của ma trận và từ điển là bảng, script thêm được hàm.
- Cách gọi chỉ có ở XtouchPR nay báo lỗi như bản gốc: `thread.dispatch(f, tham_số)`, `sys.alert(text, tiêu_đề)`, `dialog(text, {timeout=…})`, `thread.unregister_event(tên)` thiếu số. `thread.run(f, …)` vẫn nhận tham số.

### Nhanh hơn
- `plist` đọc và ghi bằng C: 5.000 mục nhanh gấp 15–25 lần (đo trên máy tính).
- `file.reads`, `file.size`, các hàm theo dòng, `file.exists`, `sys.mkdir_p`, `device.is_*_on`, `device.is_bluetooth_on` (trước đây chờ 0,6 giây mỗi lần gọi), độ sáng, ngày giờ, mã QR.

## 0.22 (build 21) — 2026-12-24

- Số giá trị trả về đúng bản gốc ở các lệnh còn lại: `webview.show/hide/destroy`, `save_to_png_file`, `save_to_jpeg_file`, `sys.killall` không trả gì; `sys.kill/chmod/lchmod/chown/lchown` trả 0 hoặc -1; `sys.dlopen` trả 0 khi không mở được; `plist.write` trả một giá trị; `os.execute()` không tham số là lỗi.
- Trình quản lý file: nén và giải nén bằng tay không còn giới hạn 256 MB mỗi file, không đọc cả file vào RAM, giữ giờ sửa của file.
- Shell: câu chữ của `cp`, `mv`, `cmp`, `stat`, `paste` theo đúng bản trên máy jailbreak.

## 0.21 (build 20) — 2026-12-24

- Shell: `tar` viết lại đầy đủ (symlink, tên dài, quyền, chủ sở hữu, gzip/xz, gói lớn không tốn RAM); trước đây thư mục có symlink không nén được.
- Shell: `find`, `date`, `sort`, `head`, `tail`, `od`, `hexdump`, `gzip`, `gunzip`, `diff -r`, `fold`, `rev`, `mktemp` có đủ tuỳ chọn thường dùng. Đã so 430 lệnh với chương trình thật.
- Bỏ các giới hạn tự đặt mà bản gốc không có: script được dùng bộ nhớ theo máy (trước đây tối đa 256 MB), `file.reads` đọc được file trên 128 MB, `proc_put` nhận giá trị trên 1 MB, ảnh giữ cùng lúc nhiều hơn.
- `sys.clear_dir` trả `false, {}` và `sys.rm_rf` với mục không có trả `false` kèm lý do, như bản gốc.

## 0.20 (build 19) — 2026-12-24

### Sửa lỗi nghiêm trọng
- `file.unzip` và `file.zip` không còn giới hạn dung lượng: trước đây một file trên 64 MB, hoặc tổng trên 256 MB, làm lệnh dừng giữa chừng và trả `false`. Giờ đọc và ghi từng đoạn nên không tốn RAM; gói 300 MB chạy như bản gốc.
- Lệnh shell (`os.execute`, `io.popen`) hiểu đường dẫn `/rootfs/...` như shell của máy jailbreak RootHide. Trước đây `rm -rf '/rootfs/...'`, `mkdir`, `unzip` kiểu này lỗi mà script không biết. Chạy được cả trên máy không jailbreak.

### Khớp bản gốc
- `file.unzip`: giữ giờ sửa của từng file, tạo đúng symlink, bỏ `__MACOSX`, hiểu tên kiểu Windows (`a\b`), bỏ qua mục trùng tên với thư mục, giữ file đã ra khi zip hỏng; quyền 755 và chủ `mobile` cho cả thư mục đích.
- `file.zip`: ghi quyền và giờ của file vào gói; mật khẩu dùng kiểu mã hoá thường (ZipCrypto) để bản gốc và mọi chương trình zip mở được.
- Shell: `unzip`, `zip`, `ls`, `mkdir`, `rmdir`, `rm`, `cp`, `mv`, `ln`, `touch`, `chmod`, `chown` viết lại theo chương trình thật (đã so 280 lệnh). `ls -1` trước đây bị hiểu sai.
- Các lệnh đặt giá trị (`device.set_*`, bật/tắt, `key.send_text`, `sys.input_text`, `thread.unregister_event`...) không trả gì; `touch.tap` trả `nil`; `touch.show_pose` trả trạng thái trước đó; `deviceIsLock()` trả 1 khi máy mở, 0 khi khoá; `device.unlock_screen()` trả trạng thái trước khi gọi.
- `notification_center_post`, `notification_center_register_callback`, `post_distributed_notification`: đúng cách gọi và cách nhận của bản gốc.
- `dispatch_*`, `objc_try_catch`, `cpdistributed_messaging_center_*`: đúng kiểu tham số; `dispatch_queue_create` với số lạ không còn làm script sập.
- `accelerometer.*` và `app.set_badge`: nhận lệnh và im lặng như bản gốc. iOS 15 không cho chương trình khác đổi cảm biến hay huy hiệu, bản gốc cũng không có tác dụng.
- `app.data_path` của ứng dụng không có: một `nil`.

## 0.19 (build 18) — 2026-12-24

- `touch.on(…):move(…)` với quãng ngắn không quá một bước đi thẳng tới đích, không chờ thêm một nhịp (đếm từng nhịp trên bản gốc ở 21 quãng × 5 cỡ bước). Script vẽ đường cong bằng nhiều lệnh `:move` liên tiếp nay nhanh như bản gốc.

## 0.18 (build 17) — 2026-12-24

- **`lcurl`, `cURL` là libcurl thật như bản gốc** (Lua-cURLv3 0.3.13, libcurl 8.24.0): `ssl_verifypeer = false`, chuyển hướng chỉ khi script yêu cầu, `mime`, proxy, tệp cookie, `multi` song song, đủ `getinfo`; header gửi đi giống từng byte; HTTPS không đặt chứng chỉ dùng kho tin cậy của iOS; bấm Dừng kết thúc trong khoảng 0,1 giây. Chưa có SFTP/SCP, SMB, NTLM (`docs/EXTLIBS.md`).
- Câu báo thiếu tham số của `screen.*`, `image.new` ghi đúng `got no value`; `http.download` báo tiến độ mỗi lần đủ số byte script đặt.

## 0.17 (build 16) — 2026-12-24

- **Nhận chữ bằng Tesseract 3.02 thật như bản gốc**: `ocr_text("eng")`, `{}`, `engine = "tesseract"` và `tess_ocr` cho đúng từng chữ, từng khung, từng độ tin cậy (171/171 kết quả ghi trên máy trùng khớp); dùng được tệp tự huấn luyện trong `1ferver/tessdata`, `white_list`, `black_list`, `data_path`; có sẵn tiếng Anh, không cần cài bản gốc; bấm Dừng thì ngắt ngay; tệp ngôn ngữ hỏng chỉ báo lỗi. Tiếng Việt và `engine = "apple"` vẫn dùng Vision.
- **`http.download` tải như bản gốc** (kết nối riêng, `iOS/HttpFile.c`): nhận mọi chứng chỉ (máy chủ dùng địa chỉ IP hay chứng chỉ tự ký), tệp nén giữ nguyên, chỉ giới hạn thời gian kết nối nên tệp lớn không bị cắt giữa chừng, đứt mạng giữ phần đã tải để `resume` tải tiếp; địa chỉ `ftp://`, `file://` và địa chỉ thiếu `http://`; câu báo lỗi như bản gốc.
- `ssl.https` đi theo chuyển hướng tới đường dẫn tương đối; `getsockname` trả cổng là số; websocket `connect` thành công chỉ trả `true`, khung rỗng (ping) không còn làm lệch dữ liệu; câu báo lỗi TLS như bản gốc.
- **Các module chưa từng so với bản gốc nay chạy đúng như bản gốc** (`argchecker`, `functor`, `minirsa`, `dpopen`, `sys.task`, `file(đường dẫn)`, `print`/`make_print`, tuỳ chọn của `thread`, giới hạn thời gian của `os.run`; module `secureview` mới, phần gắn vào cửa sổ thật chưa so được): sửa `sys.lchmod(p, "0644")` đặt sai quyền, `print(bảng)` in cả nội dung, `sys.task():stdout():read()` biết chờ dữ liệu; câu báo sai đối số gọi tên hàm như dòng script gọi; `is_running` trả lỗi của script vừa chạy; thêm 1399 câu trả lời của bản gốc làm bài kiểm.

- **Lệnh điều khiển qua mạng nội bộ như bản gốc**: nhận mọi phương thức (`http://máy:46980/is_running` mở thẳng bằng GET), câu trả lời tiếng Anh như bản gốc cho phần mềm điều khiển (trình duyệt tiếng Việt vẫn thấy tiếng Việt), `/download_file` trả 404/415, `/snapshot` thiếu cạnh thì lấy cả màn hình, có địa chỉ `.local`. Trang web lạ không điều khiển được máy qua đường dẫn ảnh.
- **`sys.msleep` đúng giờ**: iOS cho phép hẹn giờ của ứng dụng trễ tới 20% (16 ms thành 19 ms), làm mọi nhịp chờ và cú vuốt dài hơn bản gốc; nay lệch dưới 0,3 ms.
- `md5`, `sha1`, `sha256`, `crc32`, `base64_encode` nhanh hơn 2–10 lần (dùng lệnh của bộ xử lý như bản gốc).

## 0.16 (build 15) — 2026-12-24

- `launch_submit`, `launch_start_lua_daemon` và script nền trong thư mục `daemons` khởi động được trên máy có RootHide: nơi giữ tệp của job được chọn bằng cách ghi thử (trước đây báo `Read-only file system`).

## 0.15 (build 14) — 2026-12-24

- **Gửi dữ liệu lớn qua HTTPS bằng `ssl.https`, `https`, websocket TLS chạy được**: từ khoảng 130 KB trở lên kết nối đứng tới hết thời gian chờ rồi báo `wantwrite` hoặc `closed` (tải ảnh lên máy chủ nhận chữ hỏng). Nay 2 MB đi trong 0,1 giây như bản gốc.
- `jpeg_data` với chất lượng âm là chất lượng tốt nhất, như bản gốc.
- **So nhóm lệnh sửa và xoá tệp với bản gốc** (24-12-2026; hơn 1.900 dòng kết quả, chỉ dùng tệp thử):
  - `file.zip` nhận `{ {thư_mục, "tên"} }`, `{ {tệp} }`, danh sách có ô trống, tên bắt đầu bằng `/` hoặc `../`; liên kết trong thư mục được nén theo nội dung (trước đây bị bỏ sót); tệp tạo ra có quyền 0755;
  - `file.unzip` báo lỗi khi tệp nén bị cắt cụt (**trước đây báo thành công dù thiếu tệp**); thiếu mật khẩu hay sai mật khẩu báo `File is password protected`, `Invalid password` và không để lại thư mục;
  - `file_manager_zip(tệp_nén, danh_sách[, mật_khẩu])` đúng thứ tự đối số; trước đây ngược;
  - `file.copy`, `file.move` có thêm chế độ `merge-overwrite`, thay tệp bằng thư mục và ngược lại khi có `overwrite`, gộp thư mục con vào thư mục cha; chế độ lạ là lỗi như bản gốc;
  - `file.insert_lines` với danh sách rỗng thêm một dòng trống; nội dung `nil`, `true` được ghi thành chữ; `io.open(…, "a+")` đọc từ cuối tệp; `file.touch(p, nil, giờ)`; `~` là `/var/root`;
  - câu báo lỗi của `file.copy/move/remove/mkdir_p/chdir`, `plist.write`, `os.setenv` theo bản gốc.
- `png_data`, `jpeg_data`, `binaryzation` và nhận chữ mức `fast` nhanh hơn: dùng bộ mã hoá hai luồng của UIKit như bản gốc, bỏ bước đoán ngôn ngữ từng dòng mà `ocr_text` không trả về.

- **Chạy được script đã biên dịch bằng Lua 5.3**: tệp của `luac` 5.3 (64-bit) và của `string.dump` trong bản gốc, cả loại đã bỏ thông tin gỡ lỗi, nạp được bằng `load`, `loadfile`, `dofile`, `require` hoặc chạy thẳng như script; tệp hỏng báo lỗi, không làm sập ứng dụng (trước đây báo `version mismatch`).

## 0.14 (build 13) — 2026-12-23

- **Ô nhập trong trang web của script đặt trên ứng dụng khác gõ được chữ**: chạm vào ô thì hộp nhập của iOS hiện lên với bàn phím thật, chữ gõ xong vào đúng ô. Trước đây hộp không bao giờ hiện vì hệ thống không vẽ hộp cho tiến trình riêng của cửa sổ; nay ứng dụng chính hỏi thay.
- **Trả bộ nhớ sau khi nhận chữ**: iOS giữ mô hình nhận chữ của từng ngôn ngữ, 50–110 MB mỗi cái, tới khi ứng dụng đóng. Nay ứng dụng trả lại 20 giây sau khi script kết thúc hoặc khi máy báo thiếu bộ nhớ (đo trên máy: 196 MB còn 41 MB; lần nhận chữ kế tiếp chậm hơn 0,2 giây).
- Cú chạm đầu tiên trên trang web của script không còn bị kẹt ngón (trang bận lúc mở nên hệ thống bỏ mất sự kiện nhấc tay).

## 0.13 (build 12) — 2026-12-23

- **Soát lại 0.12 trên máy thật**: hơn 100 script so sánh chạy lại, từng dòng còn khác được đọc và phân loại; khoảng 500 chỗ khác thật đã sửa:
  - `app.bundles` liệt kê đúng như bản gốc (ở 0.12 vẫn còn dịch vụ ẩn), có cả TrollStore, Filza, Sileo; `app.install` không ghi đè bản mới hơn khi thiếu `force`;
  - `if x==1then`, `return 5or 6` (script viết sát nhau) nạp được;
  - `file.find { '/etc', { '^host' } }`, đọc và viết ngày tháng, câu báo lỗi đối số, `openssl` thêm DES, 3DES, SM4, RC4, ChaCha20, MD4, RIPEMD-160, SM3, SHA-3;
  - `image.cv` khớp OpenCV thật ở 209 trường hợp; `min_area_rect`, `min_enclosing_circle`, `find_shapes`, `find_polygon`, `compare_image`, `detect_rectangles`, `dm_ocr(từ_điển, {sim=80})`; bộ giải mã, mặt nạ, bộ tách từ của `coreml` và `onnxruntime`; in mảng `coreml` (sai ở 0.12).
- `ps` có đủ cột và tuỳ chọn như bản gốc (`aux`, `-ef`, `-p`, `-o`, `-u`…), kèm thời gian CPU và bộ nhớ của mọi tiến trình; `uptime`, `sysctl` (cả `-a`), `uname -a` in như bản gốc.
- **Ngôn ngữ của trình thông dịch lệnh viết lại hoàn toàn**: bộ tách từ, bộ phân tích và bộ chạy riêng theo đúng `dash` (thứ tự khai triển, lời báo lỗi, số dòng, mã thoát); `bash -c` và script `#!/bin/bash` có mảng, `[[ ]]`, `(( ))`, `{a,b}`, `<<<`, `<( )`, `${x/a/b}`, `$'…'`.
- `sed` và `grep` viết lại theo GNU; biểu thức chính quy có bộ máy riêng (`std_regex.c`), chạy như nhau trên mọi hệ và luôn tuyến tính khi không có tham chiếu ngược.
- `which`, `command -v`, `type` trả đường dẫn dùng được (`/usr/bin/sed`); `/bin/sh`, `/usr/bin/sed`… chạy được và `[ -x … ]` đúng cả khi máy không có tệp đó.

## 0.12 (build 11) — 2026-12-23

- **So tiếp từng lệnh với bản gốc**: khoảng 10.000 kết quả của 80 script chạy ở cả hai bản trên cùng một máy. Bản gốc dùng Lua 5.3.1, các điểm sau nay giống nó:
  - tên biến, trường, hàm có dấu tiếng Việt hoặc tiếng Trung (`biến = 1`, `变量 = 1`) không còn là lỗi cú pháp;
  - `gmatch`, `gsub` với mẫu khớp rỗng, `#t` của bảng có ô trống, thứ tự `pairs` của khoá số, `math.random` cùng seed cho cùng dãy số, số nguyên quá lớn quay vòng, `string.format("%05s")`, `error(404)`, `pairs(nil)`, nhãn `goto` lồng nhau, `__ipairs`;
  - `string.dump` lưu ra tệp và nạp lại được; mã biên dịch từ nơi khác vẫn bị từ chối;
  - script chạy trong một coroutine như bản gốc; `sys.msleep` trong coroutine riêng của script trả quyền về nơi gọi.
- `thread.timer_start(giây, hàm, hàm_lỗi)` tính bằng giây và chạy một lần (trước đây hiểu là mili giây, lặp lại); `thread.kill()`, `thread.exit()`, `thread.wait` của chính nó như bản gốc.
- `app.localized_name` trả tên gốc tiếng Anh ("Calculator"), `app.bundles` bỏ khoảng 90 dịch vụ ẩn, `app.png_data_for_bid` có cả biểu tượng ứng dụng hệ thống.
- Lỗi mạng, lỗi tệp bằng tiếng Anh như bản gốc; `http.download` tải tiếp một tệp đã đủ là thành công, hàm theo dõi dừng tải thì trả `false`; `sys.alert(chữ, "5")` tự đóng đúng giờ; `clear.keychain()` thiếu tên là lỗi tham số.
- **`screen.ocr_text` cho đúng chữ, khung và độ tin cậy của bản gốc** (bản gốc tắt sửa chữ tự động của Vision); thêm `level = "fast"`, `correction = true`.
- **`find_image` tính điểm giống bản gốc**: ngưỡng trong script cũ có cùng ý nghĩa, ảnh một màu và ảnh có mặt nạ cũng vậy. Ảnh mẫu tìm thấy thường mất 20–45 ms (đo trên PC).
- `image.cv`: từng giá trị khớp OpenCV thật (191 trường hợp), thứ tự màu xanh dương – xanh lá – đỏ, kết quả dạng bảng, gọi được như phương thức của ma trận. `matrix_dict`: chữ là điểm trắng, thêm `add_with_dict`, `add_with_file`, `copy`, `dump`, `remove`, `size`.
- `string.base64(s, true)`, khoá AES 24 và 32 byte, ngày và dữ liệu nhị phân trong plist, `table.load_string`, `deep_dump`, `utils.date_to_format`, bộ đếm HOTP, `lcurl.multi` như bản gốc.
- **Lệnh shell**: thêm khoảng 90 chương trình (`sw_vers`, `umask`, `openssl dgst/enc/base64/rand`, `sha512sum`, `base32`, `shuf`, `dd`, `zcat`, `zgrep`, `xz`, `xattr`, `chflags`, `getopt`, `numfmt`, `pr`, `diff3`…), so với chương trình GNU thật trên PC: 22.000 dòng lệnh không khác dòng nào. Danh sách và phần còn thiếu: `docs/ORIGINAL-COMPARISON.md`.
- **Truy cập từ xa lên lại ngay khi mở lại ứng dụng**: đo trên máy, cổng của ứng dụng vừa đóng bị iOS giữ thêm 30 giây nếu lúc đó còn một trình duyệt đang nối, vì bộ mạng `Network.framework` chạy TCP riêng ngoài nhân. HTTP thường (web, WebDAV, cổng nhật ký, TouchElf) nay dùng socket của nhân (`iOS/TcpLink.swift`); HTTPS giữ như cũ.
- Lệnh shell: here-document kết thúc ngay ở ký tự cuối của lệnh không còn làm lỗi script.

## 0.11 (build 10) — 2026-12-23

So từng lệnh giữa bản gốc và bản này trên cùng một máy, cùng một script (khoảng 600 phép so), rồi sửa mọi chỗ khác nhau có ảnh hưởng tới script:

- **Lệnh shell như trên máy có jailbreak** (`dash` và bộ lệnh GNU): hàm, `case`, here-document, `read`, `awk`, `sed`, `tr`, `cut`, `stat`, `find -exec`, `tar`… khoảng tám mươi lệnh; ống dẫn chạy song song nên `yes | head` kết thúc; mọi lệnh nghe `timeout` và nút Dừng. 21 693 dòng lệnh cho kết quả trùng `dash` thật trên Linux.
- `screen.ocr_text`: các mảnh chữ nối bằng tab, độ tin cậy tính tới 100.
- `file.get_lines`, `line_count`, `set_line`, `insert_line`, `remove_line`: dấu xuống dòng cuối tệp mở thêm một dòng rỗng, số âm quá xa là dòng đầu.
- `file.zip` nhận đường dẫn một tệp hoặc danh sách đường dẫn; nén thư mục thì giữ tên thư mục. `table.deep_dump`, `deep_print`, `sys.log(bảng)`, `table.load_string` như bản gốc.
- `sys.alert()`, `sys.toast()`, `sys.input_text()` không có chữ thì báo lỗi thay vì chờ. Số hiệu `thread` bắt đầu từ 1. `sys.getuid()` là 0 khi có quyền root. `sys.xtversion()` trả phiên bản của bản gốc mà các lệnh theo; phiên bản của XtouchPR ở `XTOUCHPR_VERSION`.
- **VPN của máy như trong Cài đặt**: `device.is_vpn_on` trả `false, ""` khi VPN tắt (trước đây luôn báo `true` vì iOS có sẵn giao diện `utun`); `device.turn_on_vpn`, `turn_off_vpn` và cả `vpnconf` làm việc với mọi cấu hình (Shadowrocket, OpenVPN…), không chỉ VPN do ứng dụng tạo.
  `vpnconf.create` nhận thêm L2TP. Đọc danh sách và trạng thái đã thử trên máy bằng lời gọi tương tự từ Lua; nối, ngắt, chọn, tạo, xoá chưa thử trên máy.

## 0.10 (build 9) — 2026-12-23

- **Lệnh shell trong script**: thêm `timeout` (cắt thật cả vòng lặp, `sleep`, chương trình ngoài; mã thoát 124), `xargs`, `nohup`, `nice`, `sudo`, `time`, `env TÊN=giá_trị lệnh`. `thư_mục/*/` giữ dấu `/` ở cuối và chỉ khớp thư mục; `break` cho mã thoát 0; `printf` hiểu `\0`, `\x`. Script tìm thư mục dữ liệu của Facebook rồi ghi tệp vào đó trước đây báo "khong ghi duoc file".
- Trình soạn trên web không còn gạch đỏ kiểm chính tả. Nhật ký (web và ứng dụng) hiện `\n` trong JSON thành xuống dòng thật; tệp nhật ký giữ nguyên.
- `http.*` dùng chung phiên kết nối: hết tăng bộ nhớ theo từng lần gọi (trên máy đo được 10–15 KB mỗi lần ở 0.9). Chỉ GET và HEAD được tự gửi lại khi máy chủ đóng kết nối, POST không bao giờ bị gửi hai lần.
- `sys.input_text` gõ được vào ứng dụng khác: các phím của Cmd+V trước đây gửi quá sát nhau nên iOS bỏ qua (thấy trên máy ở bản 0.9).
- Cơ sở dữ liệu SQLite trong thư mục chỉ root vào được; daemon (`launch_submit`…) chạy được cả khi bản jailbreak che `/var/root`; `id`, `whoami` trong lệnh shell báo đúng root.
- Trang web tô sáng đúng script đang chọn. Tiến trình "Tự vào Home sau respring" của bản cũ được thay khi cập nhật, không còn dòng "Resource busy" trong nhật ký.
- **`require("openssl")` có `pkey`, `rsa`, `bn`, `x509`**: đọc, tạo, xuất khoá RSA và EC, mã hoá, giải mã, ký, kiểm chữ ký, số lớn, đọc và kiểm chứng chỉ (`docs/EXTLIBS.md` mục 3.4). Kiểm trên Linux với chương trình `openssl`, chưa thử trên máy.
- **Như Lua 5.3 của bản gốc**: `math.randomseed(sys.time())` không còn báo lỗi, `a <= b` dùng được khi chỉ có `__lt`, vòng `for` bước 0 không báo lỗi. Đệ quy vô hạn qua `gsub`, `sort`, `pcall` báo "C stack overflow", không làm tắt ứng dụng.
- `require("touch")`, `require("sys")`, `require("app")`… và `no_os_execute` dùng được như bản gốc. `device.set_brightness` tắt độ sáng tự động.
- **Mở lại ứng dụng ngay sau khi đóng thì truy cập từ xa lên lại nhanh**: máy chủ để máy khách đóng kết nối trước nên cổng không còn bị giữ khoảng nửa phút; nếu vẫn bị giữ thì hỏi lại mỗi 1,5 giây và chỉ hiện "Đang mở lại cổng…". Chưa thử trên máy.
- **Hình trực tiếp trên web nhẹ hơn**: thu nhỏ ngay trong vùng nhớ của hệ thống, không chép cả màn hình 4 MB; màn hình không đổi thì không nén lại, đứng yên lâu thì chụp thưa hơn; không ai xem thì trả lại bộ nhớ. Chưa đo trên máy.
- **Ít việc thừa khi không có gì xảy ra**: script đang `sys.msleep` hoặc chờ sự kiện chỉ thức 10 lần một giây (trước 50 đến 200); nút Dừng, Tạm dừng và giá trị mới trong hàng đợi vẫn có tác dụng ngay; ngủ dài đúng giờ hơn.
  Bộ nghe nút âm lượng tắt khi ứng dụng ở nền, bộ nghe của `catchTouchPoint` chỉ chạy lúc script chờ. Trước đây mỗi lần chạm ở bất kỳ ứng dụng nào cũng đánh thức XtouchPR.
- Hộp thoại đã trả lời không còn nằm trong bộ nhớ tới hết thời gian chờ. `tests/device/soak_check.lua` đo bộ nhớ trên máy.

## 0.9 (build 8) — 2026-12-23

- **Mọi lệnh chạm tới tệp, thư mục, tiến trình đều có toàn quyền root**, không có danh sách chặn: thử bằng quyền của ứng dụng trước, hệ thống từ chối thì tiến trình phụ chạy root làm thay (`docs/COMPAT-STD.md` có bảng từng lệnh). Lệnh shell và chương trình ngoài chạy bằng root. Chưa thử trên máy.
- **Rò bộ nhớ và việc thừa**: tải theo luồng (`http.*_stream`, sse) không còn giữ lại mọi byte (3,8 GB đi qua: +3840 MB → +0,5 MB); bộ tìm máy trong mạng không còn chiếm trọn một nhân sau khi ứng dụng bị treo nền; xem màn hình trực tiếp hàng nghìn ảnh không tăng bộ nhớ. Đo trên PC.
- **Mở ứng dụng nhanh hơn**: chỉ dựng danh sách script trước khung hình đầu, việc khác làm sau. Soạn thảo chỉ vẽ lại chữ đã đổi. Chưa đo trên máy.
- **Màn hình ứng dụng**: 38 lỗi đã sửa, trong đó nút âm lượng không còn chạy script khi chưa có giấy phép, có lại mục "Script khởi động", lịch và script khởi động đi theo khi đổi tên.
- Engine: `find_color` và ảnh không còn đọc vùng nhớ đã trả khi script có hàm dọn rác riêng; `get_color`, `is_colors` chỉ đọc dòng cần đọc; `sys.task` chạy đúng ví dụ tài liệu; tệp script trên 256 KB hoặc mã GBK chạy được.
- **Lệnh hệ thống chạy bằng quyền root** (`docs/ROOT-SYSTEM.md`, chưa thử trên máy): `launch_submit`, `launch_remove`, `launch_start_lua_daemon`, `launch_stop_lua_daemon`, `clear.all_keychain`, `clear.keychain(tên)`, `clear.idfav`,
  `device.change_resolution`, `device.reset_resolution`, `sys.reboot`, `app.install` và `app.uninstall` qua TrollStore, `clear.app_data` với tệp của root. `fork_dostring` chạy trong tiến trình có engine riêng. Thêm `launch_list`, `root_system`.
- Tuỳ chọn "Chạy script nền trong thư mục daemons": mỗi tệp chạy trong tiến trình riêng, không phụ thuộc ứng dụng.
- **Logo mới và một bộ màu chung**: chữ PR xanh ngọc cho biểu tượng, màn hình khởi động, trang web; màu của ứng dụng theo logo, có bản tối. Tệp gốc ở `docs/brand/`.
- **Trang web điều khiển vẽ lại**: bố cục gọn, sáng/tối/tự động chọn trong danh mục, màn hình máy luôn ở cạnh danh sách script.
- **Trình soạn trên web tô màu Lua**: từ khoá, chuỗi, số, ghi chú, tên thư viện, lời gọi hàm, tên hàm đang định nghĩa mỗi loại một màu; tệp dài vẫn gõ nhẹ. Enter tự thụt dòng, Tab/Shift+Tab cho nhiều dòng, Ctrl+/ bật tắt ghi chú, kiểm cú pháp nhảy tới dòng lỗi.
- **Trang Lấy màu, toạ độ (`/picker.html`) làm lại**: phóng to, kính lúp, danh sách điểm, hai vùng chọn, điểm nhớ 1–5, xoay ảnh, dán hoặc thả ảnh, bấm máy thật qua ảnh, tìm thử trên ảnh; bấm một mẫu là mã được chép ngay (tap, giữ, vuốt, is_colors, find_color, chờ rồi tap, ocr_text, find_image, load_data…); mẫu tự soạn với các biến `$pointInitList`, `$metaRect.left`…; chèn thẳng vào trình soạn đang mở ở tab khác.
- **Máy chủ web theo đúng tài liệu OpenAPI của bản gốc**: đủ lệnh, mã lỗi 2/3/4/6/8/11 và dạng dữ liệu; thêm khoá/mở khoá màn hình, âm lượng, tên máy, script khởi động, phím âm lượng; `/snapshot` cắt vùng, xoay,
  phóng to. Lệnh không làm được (mã hoá, ghi thao tác, nạp mã giấy phép qua web) báo rõ lý do. Chưa thử trên máy.
- Nút Dừng và Tạm dừng trên trang web sáng đúng khi script đang chạy. `/launch_script_file` chạy đúng tệp được nêu. Tải tệp lên tới 24 MB bằng `POST /write_file`, tải xuống tiếp được phần còn thiếu, xem `HEAD`.
- Đổi tên trên web: bản nháp, script đã chọn, script khởi động và lịch đi theo. Đóng trang khi đang kéo thì ngón tay được nhấc sau 30 giây. Đổi mật khẩu thì phiên cũ hết hiệu lực.
- Trang web hiểu đúng dạng trả lời của bản gốc (`/file_list` trả `{"list": […]}`).
- **Giấy phép chỉ hỏi máy chủ khi kích hoạt.** Kết quả được nhớ trong Keychain của máy: mở ứng dụng là dùng được ngay, kể cả khi không có mạng, tới ngày hết hạn. Mỗi ngày hỏi lại một lần trong nền, không khoá gì; chỉ khi máy chủ trả lời rõ là mã bị thu hồi, khoá, hết hạn hoặc gỡ khỏi máy thì mới đóng.
- Truy cập từ xa không bao giờ tự bỏ cuộc: mất cổng thì thử lại ngay, sau đó mỗi phút, và ngay khi ứng dụng ra trước.
- Sửa lỗi: tiến trình vẽ cửa sổ tắt giữa chừng khi trang web của script được cuộn (UIKit dừng vòng lặp chính lúc bắt đầu kéo). Trang biến mất và `webview.eval` trả `nil` kèm lý do. Lỗi thấy trên máy ở bản 0.8.
- Cửa sổ của script hiện nhanh hơn: script nhắc tới `webview`, `dialog`, `alert` hoặc `input_box` thì tiến trình vẽ được khởi động song song với script, và luôn có sẵn một trang trống cho lần `webview.show` tiếp theo. Chưa đo trên máy.
- Công tắc trong `dialog()` có giá trị mới ngay khi nhấc ngón tay, không đợi hết hoạt ảnh.
- `device.brightness`, `device.set_brightness`, `setBacklightLevel` và độ sáng trên bảng web có tác dụng cả khi ứng dụng khác ở trước. Chưa thử trên máy.

## 0.8 (build 6) — 2026-12-23

- Truy cập từ xa chạy tiếp khi XtouchPR ở nền và tự bật lại khi mở ứng dụng nếu lần trước đang bật; mất cổng thì tự mở lại, trình duyệt không phải đăng nhập lại.
- Chạm và phím gửi qua hàng đợi riêng: script không chờ hệ thống.
- **Cửa sổ của script do một tiến trình riêng vẽ** (`webview.*`, `dialog()`, `sys.alert`, `sys.input_box`, `async_alert`): hiện trên mọi ứng dụng, kể cả khi XtouchPR ở nền, không còn phải đưa XtouchPR lên trước. Tiến trình
  chỉ chạy khi script cần cửa sổ, tắt cùng ứng dụng hoặc sau hai phút không có cửa sổ. Không chạy được thì tự dùng cách cũ và ghi lý do kèm số bước vào nhật ký. Chưa thử trên máy. Xem `docs/SCRIPT-WINDOWS.md`.
- Trang web của script nằm đúng khung đã cho, không còn bị đẩy xuống dưới thanh trạng thái (40 pixel trên iPhone 6s).
- `require('ddddocr')`, `captcha_recognizer`, `yolo_backend_common` luôn là bản của XtouchPR, kể cả khi thư mục chính còn tệp cùng tên của bản gốc.
- `ui_element.*` và `ui_element_builtin.*` đọc được ứng dụng đang ở trước, màn hình chính và chính XtouchPR (quyền `com.apple.accessibility.api`): `iOS/CompatElements.c`; cửa sổ của chính XtouchPR đọc bằng UIKit (`OwnElements`). Thêm `fallback_children`, `hit_test`, `fallback_hit_test`, `hit_test_spacing`,
  `include_hit_state` hỏi thật xem điểm giữa có chạm tới được không. Công tắc trợ năng của hệ thống chỉ được bật khi đang tắt và luôn được trả lại, kể cả khi ứng dụng bị ngắt giữa chừng. Kiểm trên máy: `tests/device/ax_check.lua`.
- `app.idfv` trả mã của mọi ứng dụng, `app.data_path` của ứng dụng hệ thống là `/var/mobile`, `cpdistributed_messaging_center_run_server` chạy trên iOS 15, `objc_choose` không còn trả thừa một phần tử.

## 0.7 (build 5) — 2026-12-23

### Mới
- **Bảng điều khiển web** theo đúng các địa chỉ của bản gốc (`script_choose.html`, `script_edit.html`, `screen.html`, `log.html`, `applist.html`, `xxtouch_service.html`, `xxtouch_auth.html`, `picker.html`,
  `action_conf.html`, `startup_conf.html`, `user_conf.html`, `about.html`): một bố cục, một menu, dùng được trên điện thoại. Bảng cũ ở `/panel.html`.
- **Không cần mật khẩu trong mạng nội bộ** (mặc định bật, tắt ở Khác → Mật khẩu và máy chủ). Máy ngoài mạng nội bộ, trang web khác và tên miền lạ vẫn bị hỏi mật khẩu.
- **Tự vào Home sau respring** (Tuỳ chọn, mặc định tắt): tiến trình phụ `iOS/RespringWatch.c` chờ SpringBoard khởi động lại rồi bật màn hình và bấm Home. Máy có mật mã chỉ được bật màn hình. Chưa thử trên máy.
- `sys.toast` khi ứng dụng khác ở trước: vẽ bằng lớp riêng (`iOS/Overlay.swift`). Chưa thử trên máy.

### Đổi hành vi theo kết quả đo ở bản gốc
- `http.download`: máy chủ trả mã lỗi (404, 500…) vẫn trả `true, thông tin` và lưu trang đó vào tệp đích, như bản gốc (trước đây trả `false`). Tải tiếp phần còn lại của tệp dở thì vẫn không ghép trang lỗi vào tệp.
- `http.*` lỗi kết nối trả `-1, "", lý do`.

### Nhanh hơn
- Mã Lua của engine chỉ biên dịch một lần cho mỗi lần mở ứng dụng và được làm sẵn lúc mở (`Lua/compat/chunk.c`): khởi động script 9,3 → 2,1 ms trên PC.
- Chụp màn hình đổi màu theo khối, kích thước màn hình đọc một lần, lệnh hệ thống không còn chờ cố định 10 ms, nhật ký vẽ tối đa 10 lần mỗi giây, danh sách script chỉ dựng lại dòng thay đổi. Chưa đo lại trên máy.

## [chưa phát hành] — 2026-12-22 (đợt FD)

### Thay đổi hành vi (script cũ có thể bị ảnh hưởng)
- API theo đúng handbook công khai của XXTouch: `json.*` như LuaCJSON (`null` → `json.null`, lỗi trả `nil, lý do`), `sys.alert` hết giờ trả `3`, dung lượng tính bằng MB, `string.*` nhận đủ đối số. Danh sách đầy đủ: `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md` mục 4.
- Script chỉ kết thúc khi mọi tác vụ, hẹn giờ một lần (`timer.after`) và sự kiện đã đăng ký kết thúc; lỗi trong tác vụ làm script lỗi.
- `http.download`: máy chủ trả mã lỗi (404, 500…) thì trả `false, lý do`, không ghi trang lỗi vào tệp. `http.download`, `ftp.download` không bật tải tiếp chỉ thay tệp đích khi tải xong.
- Nhật ký `log/script.log` đổi thành `log/sys.log`, tối đa 4000 dòng.
- Hàm nghe sự kiện trả `true` thì ngừng nghe; `find_image` với vùng `0, 0, 0, 0` tìm cả ảnh; `replace_color(0x00000000, …)` trên ảnh có nền trong suốt chỉ đổi nền; `file.copy`/`file.move` chế độ `"mo"` ghi đè được tệp lên tệp. Tất cả theo handbook.
- `file.set_line`, `file.insert_line` với nội dung `nil` báo lỗi thay vì ghi chữ "nil". `thread.wait` gọi trong hàm gọi lại của `gsub`, `table.sort`… báo lỗi thay vì treo.
- **Thư mục chính là `/var/mobile/Media/1ferver`** như bản gốc khi hệ thống cho phép ghi ở đó; nếu không thì vẫn là Documents của ứng dụng. Dữ liệu cũ trong Documents không tự chuyển sang; ứng dụng báo một lần nơi đang để và cách đưa sang. Máy có cài bản gốc thì hai ứng dụng dùng chung thư mục này. Chi tiết: `docs/IOS-PATH-MATRIX.md` §2b1.
- `find_image`: độ tin cậy là tương quan chuẩn hoá (`TM_CCOEFF_NORMED`) nên con số khác trước, ngưỡng đặt sẵn trong script cần xem lại; `find_all` trả mỗi chỗ khớp một kết quả.
- `screen.size` trả kích thước vật lý, không đổi theo `screen.init`. `get_color` trên điểm bán trong suốt trả màu đã nhân alpha như tài liệu; `img:pixel` trả màu gốc.
- `lfs.rmdir` chỉ xoá thư mục rỗng, `lfs.mkdir` chỉ tạo một cấp, `lfs.dir` ném lỗi khi không đọc được thư mục, như LuaFileSystem. `json.decode(nil)` trả `nil, lý do` thay vì ném.
- `sys.reboot` trả `nil` và lý do iOS không cho.

### Mới
- **Giao diện theo bố cục bản gốc**: mở ứng dụng vào thẳng "Script của tôi" (`lua/scripts`); iPhone còn 2 tab (Script của tôi, Khác); thanh 4 nút quét/tạo/sắp xếp/dán; chạm để chọn script, vuốt hoặc nút ⓘ để Chạy, Sửa,
  Chi tiết, Xoá; tab Khác đủ các nhóm của bản gốc. Màu mới, có chế độ tối, chữ trắng trên nền màu đạt độ tương phản 4,5:1. Biểu tượng tệp tự vẽ.
- **Danh sách ứng dụng, khởi động lại SpringBoard, khởi động lại thiết bị, phím âm lượng** (`iOS/SystemControl.c`, `iOS/HID.c`): cần cài giữ đủ quyền (TrollStore). Phím âm lượng chỉ có tác dụng khi ứng dụng đang mở. Chưa thử trên máy.
- Sao chép, cắt ở thư mục này rồi dán ở thư mục khác.
- Màn Giấy phép & thiết bị; mã gõ chữ thường, có dấu cách hoặc sai kiểu gạch ngang được tự sửa.
- **CoreML**: `coreml.*` đủ các hàm của tài liệu — mô hình, tensor, tiền xử lý ảnh, YOLO/DB/CTC, tách từ WordPiece/BPE/SentencePiece (`docs/COREML.md`).
- **ONNX Runtime** (tuỳ chọn, `project.onnx.yml`): `onnxruntime.session` và IOBinding (`docs/ONNXRUNTIME.md`).
- **`cv.*` chạy ở mọi bản dựng**: 13 hàm trước đây cần OpenCV nay có bản C thuần cho cùng kết quả; `image:cv_detect_templates` tìm được mẫu bị xoay, co giãn, nghiêng.
- **Thư viện đi kèm**: `sqlite3`, `iconv`, `socket`/`mime`/`ltn12`, `openssl`, `lcurl`, `unix`, `cjson` (`docs/EXTLIBS.md`). LuaSocket cần bật trong Cài đặt → Tự động hóa.
- **Thiết bị**: vào/gỡ Wi-Fi, thông tin Wi-Fi, VPN IKEv2/IPSec, âm lượng, sự kiện cuộc gọi, danh bạ nhiều mục.
- `app.front_bid`, `front_pid`, `is_running`, `pid_for_bid`, `png_data_for_bid` trả lời được cho chính XtouchPR; `device.is_screen_locked` (máy có mật mã); `device.turn_on_vpn`, `turn_off_vpn` với VPN do XtouchPR tạo.
- **Bản nháp** của tệp đang sửa sống qua lần ứng dụng bị tắt; tệp nhận từ ứng dụng khác chép ở nền, có tiến độ.
- **Nút Dừng nổi** khi webview của script che màn hình.
- Script ghi cứng đường dẫn `/var/mobile/Media/1ferver/…` (kể cả `/private/var/…`, `/var/jb/var/…`) chạy được không phải sửa, dù thư mục chính nằm ở đâu.
- `image.vision_supported_recognition_languages`.
- iPhone có tab **Khác** gom Nhật ký và các mục còn lại, thay cho danh sách "More" của hệ thống. Nút Hủy cho việc chép, nén, tải trong trình quản lý tệp.
- Màn khởi động; widget có ba ngôn ngữ.

### Sửa lỗi
- Web Control: các đường dẫn cũ (`/read_file`, `/rename_file`, `/api/file`…) không còn liệt kê, đọc hay đổi tên được `webcontrol.p12` (tệp chứa khoá riêng).
- Dựng bằng SDK của Apple: `lchmod` bị header Darwin ẩn trong ba tệp C. `tests/darwin-headers.sh` kiểm mọi tệp C với header Darwin thật.
- Đĩa đầy hoặc hết bộ mô tả tệp lúc mở ứng dụng không còn làm thư mục chính đổi sang nơi khác.
- Mở thư mục, tài liệu, ảnh, JSON lớn, nén, kiểm giấy phép, khoá mật khẩu, phát âm thanh, nạp script: không còn chặn giao diện.
- Dừng bấm trong lúc đang nạp script nay huỷ đúng lần chạy đó.
- Mã giấy phép mới bị từ chối không còn làm mất giấy phép đang dùng.
- Kết nối TouchElf không được trả lại: sau 48 lần nối mọi dịch vụ mạng đều từ chối.
- Gõ tiếp trong lúc đang lưu rồi ứng dụng bị tắt: phần gõ sau không còn mất.
- Trình quản lý tệp: tệp hoặc thư mục đã bị thay bằng thứ khác trong lúc hộp hỏi đang mở thì không bị xoá, đổi tên, di chuyển nhầm; cài `.xpa` hỏi về mọi gói sẽ bị thay; thư mục tên `.xpa` mở được.
- Lịch: sửa giờ chạy hoặc bật lại tác vụ không còn làm nó chạy ngay; vặn lùi đồng hồ máy không còn làm tác vụ đứng chờ.
- Hộp thoại có hạn giờ: bấm Huỷ sát giờ không còn bị tính là xác nhận.
- Nhật ký có trần dung lượng: script ghi hàng nghìn dòng rất dài không còn làm hết bộ nhớ.
- Trang Web Control: hết phiên giữa lúc đang sửa script thì nội dung được giữ và mở lại sau khi đăng nhập; rời trang khi chưa lưu có cảnh báo. Trang cập nhật báo khi gói cần iOS mới hơn máy.
- `image:cv_find_image` với mẫu một màu trả đúng vị trí; `image:cv_compare_image` thấy cả khác biệt một điểm.
- `sqlite3`: `db:rows(sql, {bảng})` gán đủ tham số; `db:exec` nhiều câu lệnh trả đúng tên cột. `lcurl`: bỏ tuỳ chọn phương thức có tác dụng, đọc đúng kích thước đã khai.
- Web Control nhận thân `Transfer-Encoding: chunked` (trước đây `PUT /api/file` kiểu này làm tệp thành 0 byte); tệp và từ điển lớn hơn 256 KiB lưu được; tải tệp chậm quá 30 giây không còn bị cắt. WebDAV tôn trọng `If-Match`, `If-None-Match` lúc ghi, xoá, chép, chuyển.
- Ảnh bán trong suốt: PNG, JPEG, album và bộ nhớ tạm ra đúng màu; mọi hàm đọc, ghi, so màu và `cv.*` dùng cùng một màu với `get_color`, dù ảnh nạp từ tệp hay tạo mới.
- `zip`: tên dài hơn 1024 byte đọc được; Dừng có tác dụng giữa lúc giải nén.
- `file.remove("liên_kết/.")` không còn xoá nội dung thư mục mà liên kết trỏ tới; đường dẫn kết thúc bằng `.` hoặc `..` bị từ chối.
- Trình soạn thảo: xoá dấu đóng ngoặc cuối tệp không còn nguy cơ sập; vệt vàng của cặp ngoặc không sót lại; thụt treo có tác dụng ngay khi mở tệp; dòng dài hàng trăm KB không còn khựng khi gõ dấu đóng.
- Đổi kiểu xuống dòng không còn làm hỏng chuỗi JSON có U+2028; số dòng ở danh sách hàm khớp với trình soạn thảo.
- Trình xem plist/JSON và SQLite giữ chữ tìm và vị trí cuộn khi quay lại; số thực của SQLite hiện `19.99` thay vì `19.989999999999998`; trình xem HTML có `alert`, `confirm`, `prompt` và mở được liên kết `target="_blank"`.
- Giao diện XUI: đủ mọi khoá màu của tài liệu (mũi tên, màu nhấn, màu chọn, núm công tắc và thanh trượt, con trỏ, chữ gợi ý, màu lỗi/cảnh báo/hợp lệ); trang con theo màu của ô; nền trang và thanh điều hướng đổi màu được cả trên iOS 15.
- Giao diện XUI: chữ có ký tự điều khiển (mã vạch GS1) lưu được; lựa chọn có giá trị là bảng; `max = math.huge`; tệp `.strings` có `//`, UTF-16; ô không lưu được giữ lại nội dung vừa gõ.
- `table.deep_copy(_ENV)` ở đầu module giữ `print`, `dialog`, `key`, `coreml` gọi được; `require` trả lại mọi hàm của bảy module như tài liệu cam kết.
- `sys.lchmod_r(thư_mục, "0644")` tới được các tệp bên trong. `http.table_to_form_urlencoded` không bỏ sót trường của mảng có chỗ trống. `ocr_text` tôn trọng `white_list`. `__gc` cuối script chạy hết cả khi bấm Dừng (tối đa 3 giây).
- Dừng, Tạm dừng và hạn giờ có tác dụng cả khi script đang so mẫu rất lâu (`string.find`, `string.gsub`, LPeg).
- Web Control: ứng dụng vào nền thì ngừng, quay lại thì tự chạy tiếp với cùng cổng và phiên đăng nhập; trung tâm điều khiển hay cuộc gọi đến không còn làm nó ngừng; màn hình được giữ sáng khi máy chủ đang chạy.
- `find_image` trên khung 1170×2532: từ 20 giây còn 0,9 giây (đo trên máy tính); `downscale` không còn bỏ sót vị trí.
- Ảnh: thu phóng và xoay không làm tối mép trong suốt; phép `cv.*` giữ độ trong suốt; số quá lớn hoặc NaN báo lỗi thay vì treo.
- Đổi tên tệp sang đuôi khác thì hỏi, không tự nối đuôi cũ. Lỗi của thao tác tệp ghim dưới thanh đường dẫn. Hủy giữa lúc chép dọn phần dở, giữ phần đã xong.
- Tác vụ hẹn giờ: lỗi cú pháp báo ngay lúc lưu; vuốt xuống không còn làm mất script đang soạn. Lua Studio tự lưu bản nháp.
- Bản chia sẻ của nhật ký có đủ các sự kiện của ứng dụng và che tên tệp.
- Dừng trong lúc iOS đang hỏi quyền: không còn xoá danh bạ hay ảnh sau khi người dùng cấp quyền. Dừng trước khi script kịp chạy thì script không chạy.
- Đèn pin, âm thanh, sự kiện cuộc gọi mà script bật luôn được tắt khi script xong, kể cả `device.flash(true)`.
- `plist.*`: tệp XML bị cắt cụt, đóng sai thẻ hoặc `<data>` hỏng trả `nil` thay vì dữ liệu thiếu; đọc được `&#65;`, CDATA, BOM; chuỗi không ghi được vào XML trả `nil`.
- Điều khiển tập trung: máy đích trả lời đăng nhập mà không có phiên không còn báo "Thành công"; hai lần gửi tệp cùng lúc không xoá bản tạm của nhau; mở Web Control của máy dùng HTTPS đúng địa chỉ.
- Widget không còn chuyển sang "Dữ liệu cũ" khi ứng dụng vẫn đang mở.
- Chọn ảnh lỗi hoặc không có chữ trong Lua Studio không còn xoá chữ đang có trong ô nhập.
- Tác vụ bị `thread.kill` giữa `touch.tap`/`touch.swipe` nay nhả ngón; tác vụ chết vì lỗi nay chạy `<close>` trước hàm xử lý lỗi.
- `cv.morphology_ex` với nhân lớn: ảnh 1920×1080, nhân 99 từ khoảng 60 giây còn dưới 1 giây (đo trên máy tính); bấm Dừng có tác dụng ngay.
- Trình soạn mã: mỗi phím 0,26 ms với tệp 2,3 triệu ký tự (trước đây tính lại cả tệp).

## [chưa phát hành] — 2026-12-22 (đợt FB)

### Thay đổi hành vi (script cũ có thể bị ảnh hưởng)
- `proc_queue_push` trả `0` thay vì ném lỗi khi không thêm được; `proc_queue_clear` trả bảng các phần tử đã xoá. Theo tài liệu công khai — `docs/PROC-API.md`.
- `proc_queue_push` với giá trị quá 1 MiB trả `0` thay vì ném lỗi. `/spawn` không chạy script nếu không đặt được `spawn_args`.
- `string.compare_version` so theo đoạn số như tài liệu (`1.10` > `1.2`; dừng ở ký tự lạ).
- Trình quản lý tệp hiện cả liên kết tượng trưng. Liên kết chỉ mở được khi đích nằm trong thư mục của ứng dụng.
- `clear.caches`/`clear.keychain`: khi ứng dụng được ký không có container, chỉ đụng thư mục con và nhóm keychain của chính ứng dụng; Documents cũng nằm trong thư mục con `XtouchPR`.

### Mới
- **Gói XPP và giao diện XUI**: `xpp.*` (3 hàm), `xui.*` (9 hàm), 22 loại ô, `.snippet`, cài `.xpa`, chạy gói qua Web Control. `docs/XPP-XUI-SPEC.md` liệt kê từng hàm và các điểm tài liệu không nói rõ (UNVERIFIED).
- **iPad**: danh sách bên trái, tệp mở bên phải; hỏi khi còn thay đổi chưa lưu.
- **Quản lý tệp**: tạo liên kết trong thư mục ứng dụng, kéo thả để chuyển, nhận tệp kéo từ ứng dụng khác.
- **Trình soạn mã** dựng trên UITextView: số dòng, tô màu, thụt lề, đóng ngoặc, thao tác dòng, hàng phím phụ, toàn màn hình, chèn từ snippet.
- **Dịch vụ mạng** (Cài đặt → Dịch vụ mạng): tìm thiết bị, WebDAV, cổng nhật ký, TouchElf.
- **Trang web**: `cc` (điều khiển nhiều máy), `update`, `upgrade` (gửi gói; iOS không cho tự cài); `matrix_dict` có menu chuột phải/chạm giữ và kéo sắp xếp dải màu; bốn trang dùng chung giao diện.
- **Web Control**: các route `/api/proc-value/*`, `/api/proc-queue/*`, `/api/proc-dict/run` như bản gốc (`docs/PROC-API.md`).
- **API**: `proc_take`, `proc_dict_run`, `proc_queue_*` còn thiếu, `bit32`, `os.restart(đường dẫn)`.
- **ZIP**: xem nội dung, giải nén từng mục hay tất cả, mọi loại tệp (trước chỉ PNG và văn bản, 256 mục), nén có mật khẩu AES-256, đọc được tên GBK/CP437.
- **Trình xem**: plist/JSON dạng cây, nhật ký, trang HTML có JavaScript; "Luôn mở .xyz bằng…" nhớ trình theo đuôi.
- **Nhật ký ra tệp**: `log/script.log` và `log/error.log`, tự xoay vòng.
- **Trình soạn**: 9 bộ màu, dùng được tệp `.tmTheme` đặt trong `themes/`; nút chạy bằng engine ngay trong trình soạn; văn bản thường mở được tới 2 MiB.
- **Cài đặt**: chọn ngôn ngữ trong ứng dụng, tự chọn script vừa chạy, gợi ý tải liên kết trong bộ nhớ tạm, điền mã giấy phép bằng QR.
- **Bỏ gói ZIPFoundation**: bản build không còn tải gì qua mạng.
- **Ghi toàn màn hình qua ReplayKit** (tuỳ chọn, `project.broadcast.yml`, cần App Group): `screen.*` đọc được ứng dụng khác khi người dùng bấm ghi.
- **Kiểm kiểu toàn bộ mã Swift trên Linux** bằng SDK giả (`tests/typecheck/`). Đã bắt được các lỗi sẽ làm build Xcode hỏng: gọi thành phần main-actor từ luồng mạng (Web Control, dịch vụ mạng), `if` trong thanh công cụ trên iOS 15.

### Sửa lỗi có từ trước
- `string.rep`, `gsub`, `table.concat`… dọn rác trước khi báo hết bộ nhớ (`Lua/lauxlib.c`): script dùng được gần hết trần 256 MiB, trước đây có thể lỗi ở ~200 MiB.
- Bộ đệm base64/hex/URL/JSON không còn bị rò khi script chạm trần bộ nhớ.
- Ngân sách 64 MiB của kho `proc_*` tính gộp chuỗi và phần mảng nở ra; hàng đợi gần đầy vẫn thêm được khi có `max_size`.
- `proc_queue_clear` hết bộ nhớ giữa chừng thì trả lại nguyên hàng đợi.
- `POST /proc_put` lấy giá trị cũ và đặt giá trị mới trong một lần giữ khoá.

## [chưa phát hành] — 2026-12-21 (FINAL AUDIT, chưa commit)

### Engine (`iOS/AutoBridge.c`, `Lua/`)
- `io` chuẩn (bỏ `io.popen`), `debug` tối thiểu (traceback/getinfo), `os.remove/rename/getenv`; `os.exit` = kết thúc script (rc 0).
- `os.exit`/`os.restart`/Dừng không bị `pcall`/`xpcall`/coroutine/`__close`/task nuốt (cờ yêu cầu + `LUA_MASKCALL`; `Lua/lmochook.c`).
- stdin script = `/dev/null`; mọi chỗ mở tệp theo tên (`io.*`, `loadfile`/`dofile`/`require`, `file.*`, `zip`) qua fd + `fstat` (`Lua/lmochook.c`), từ chối FIFO/socket/thiết bị (trừ null/random/urandom); `setvbuf`/`seek` stdout/stderr bị từ chối.
- Finalizer `__gc` bằng Lua chạy có hook (`Lua/lgc.c`); `xpcall` không gọi handler khi đang hủy; `coroutine.resume`/`wrap` kiểm hủy khi trả về — kiểm nằm trong `Lua/lcorolib.c` nên vị trí lỗi/tên hàm giữ như Lua gốc.
- `dialog.prompt` giữ nhãn trên stack, từ chối NUL; `sys.alert` giữ vị trí nút gốc.

### Web Control / License / UI
- 13 route REST gốc + `/api/file/<algo>` + `/api/script/<p>`; I/O tệp trên hàng đợi riêng; băm theo khối không mmap; chỉ đọc tệp thường.
- License: dán mã; gỡ gắn giữ mã trong Keychain riêng (không ghi tệp); sao chép chỉ trên máy, hết hạn 2 phút.
- Hộp thoại: hạn tự đóng tới 86 400 s; hộp bị giải phóng → kết thúc. Công cụ ảnh: đa điểm + sinh mã Lua.
- Studio: chế độ Chỉ đọc; menu Chèn phím (`key.press`, 19 tên). File Manager: menu "Mở bằng…".
- Trang Web Control: phần Chọn script + Nhật ký engine **trực tiếp** (`GET /api/log/stream`, SSE, bắt buộc Bearer; tự lùi về hỏi lại 2 s); thoát ký tự HTML ở bảng trạng thái; thế hệ phiên kiểm ở mọi điểm ghi; đăng nhập không chồng.
- Công cụ ảnh: phóng/kéo khung (×1…×32), nút +/−, Khoá, Đặt lại (`iOS/CanvasZoom.swift`).
- Trình xem SQLite CHỈ ĐỌC (`iOS/SQLiteBrowse.c` + `SQLiteBrowser.swift` + `SQLiteViewer.swift`, libsqlite3 hệ thống — `project.yml` thêm `libsqlite3.tbd`): danh sách bảng + số dòng, lưới 100 dòng/trang, chế độ Cấu trúc, xem/sao chép ô; mặc định cho `db`/`sqlite`/`sqlite3` như "Database Viewer" của gốc.
- Trình xem SQLite (review R16): tên bảng hiện ngay, số dòng đếm sau và có chặn (≥ 100 000, chung ngân sách VM + hạn 4 s); dự phòng bất biến chỉ khi CANTOPEN/READONLY và được báo trên giao diện; cột sinh (`table_xinfo`, nhãn GENERATED); cắt UTF-8 đúng sát mép; trang vượt 8 MiB lùi về dòng trước; token huỷ `MocSqlCancel` gắn với Task SwiftUI.
- Trang Web Control: quản lý script như `script_choose`/`script_edit` gốc — mở/soạn/lưu, tạo, đổi tên, xoá, tải lên/kéo thả (không ghi đè ngầm, trần 256 KiB, kiểm tên); nút Chạy/Lưu mở lại khi đổi phiên; "Xoá nhật ký" bỏ ảnh chụp cũ.
- Trang Web Control: duyệt thư mục con của `lua/scripts` như `script_choose` gốc (Lên, Thư mục mới, xoá thư mục kèm nội dung, đổi tên thư mục, tạo/tải lên vào thư mục đang mở); soạn script: Kiểm cú pháp (`/check_syntax`), Chạy = lưu → kiểm → `/spawn` như `script_edit` gốc, Ctrl/Cmd-S.
- Review R17: `PUT /api/script/<p>` nhận `If-None-Match: *` (đã có → 412); trang không ghi đè ngầm khi tạo/tải lên, không cho hai thao tác ghi chồng trên cùng tệp, dừng chuỗi Chạy khi đổi khung soạn, nạp lại/đánh dấu khi tải lên đè tệp đang mở; SQLite kiểm tệp bằng `stat` (không mở fd riêng), kiểm huỷ/hạn giữa câu lệnh, giữ trang khi dòng sau lỗi, tách thông báo ngân sách/thời gian; Công cụ ảnh dùng `@GestureState` xoá mốc khi cử chỉ bị huỷ.
- Engine: hook Dừng ở `coroutine.resume/wrap` xoá stack trước khi ném lỗi (resume trả nhiều giá trị không còn tràn stack). Công cụ ảnh: `ZoomGestureTracker` (mốc cử chỉ không kẹt).
- `tests/release-validate.sh`: kiểu sản phẩm XtouchPRTests là `bundle.unit-test` (validator ghi nhầm `bundle.unit-testing`); nay chạy trong regression.
- Trang Web Control — khung soạn như `script_edit` gốc (CodeMirror, tự viết): tô màu Lua, số dòng, không ngắt dòng, khớp ngoặc, vạch dòng hiện tại, tô chỗ trùng từ, Tab/Shift-Tab, Enter thụt dòng, tự lùi end/else/until/}; hoàn tác của trình duyệt; đo căn lớp phủ trên WebKitGTK.
- Review R18/R19 (trang): đổi thư mục xoá ngay danh sách cũ; đổi tên giữ cả đích; khoá đường dẫn NFC; nhật ký thao tác ghi — khung soạn/lần mở còn chờ đối chiếu sau tải lên/xoá/đổi tên; xoá tệp đang sửa dở giữ nội dung; CRLF không bị coi là đã sửa; tên chặn U+0085/C1; bảng tra không kế thừa.
- Review R18/R19 (máy chủ): `WebApiCompat.path()` không cắt khoảng trắng khi chuỗi chưa cắt trỏ tới mục có thật/không phân giải được (thư mục `" "` từng làm DELETE nhắm cả `lua/scripts`); `GET /api/file?…&scripts` lọc trước trần 5000, tên sắp trước khi cắt.
- Trình xem SQLite (R18): trang dừng giữa chừng vì lỗi kèm `warning` (giao diện hiện "Trang chưa đầy đủ — …"); hook kiểm thử `moc_sqlite_test_on_progress` cho test huỷ giữa chừng tất định.
- Review R20 (khung soạn): vạch dòng theo bước dòng đo từ bố cục (trước lệch 0,2 px/dòng trên WebKit); cột số dòng ảo; sửa qua `execCommand` không áp hai lần, không chen tự lùi; tự lùi không đụng chuỗi/chú thích nhiều dòng, không khi soạn IME; `endpoint` không bị lùi; vạch theo vùng chọn ngược. Test Swift huỷ: quá hạn → FAIL + thoát.
- Review R21 (khung soạn): bản ghi trả thụt không áp sang tệp khác; tệp > 64 KiB tắt tự thụt/lùi khối (không sửa nhầm chuỗi, không tách token cả dòng dài); `then --[[` chưa đóng không thụt; đổi cỡ chữ/kéo giãn/xoay máy tự đo lại + vẽ lại.
- Review R22 (khung soạn): bản ghi trả thụt xoá khi đóng khung soạn, chỉ giữ cho tài liệu ≤ 64 KiB; đổi kích thước chỉ đo lại + đặt lại vị trí (không dựng lại tô màu).
- Trang Tuỳ chọn (= `user_conf` gốc): route `POST /get_user_conf`, `POST /set_user_conf`; 4/12 khoá làm được (`no_idle`, `script_end_hint`, `allow_cors`, `show_user_touch_pose`), 8 khoá cần jailbreak/dịch vụ nền bị mờ. Cài đặt app: công tắc "Hiện điểm chạm của script".
- Review R23 (mục Tuỳ chọn): không lưu trước khi đọc được cấu hình thật (đọc lỗi → nút "Tải lại tuỳ chọn"); một lần lưu tại một thời điểm, thay đổi dồn gửi bản mới nhất; giữ thông báo khoá bị từ chối khi đọc lại lỗi; phản hồi `/set_user_conf` giữ tiêu đề CORS theo lúc nhận yêu cầu. Bảng vai trò route tương thích chuyển sang `WebApiCompat` (có test).
- Trang Web Control: mục "Giới thiệu" (= trang `about` gốc) — phiên bản ứng dụng + thư viện mã nguồn mở kèm giấy phép. Kiểm tra mới `tests/credits_sync.py` giữ SBOM, màn "Giấy phép thư viện" và trang web khớp nhau.
- Từ điển chữ ma trận điểm (tương ứng `dm.lua` + native `matrix_dict` của bản gốc): `require("dm")` với `SetPath/SetDict/LoadDict/UseDict/FindStr/FindMatrix/Ocr`, `matrix_dict.*`, `img:dm_find_str`, `img:dm_ocr`. Lõi C mới `iOS/MatrixDict.c`. Tài liệu: `docs/MATRIX-DICT-DM.md`.
- Review R24: mục Tuỳ chọn chỉ bật lưu khi phản hồi cấu hình đầy đủ (đối tượng, đủ 12 khoá bool, `unsupported` là mảng khoá đã biết) — phản hồi thiếu/sai kiểu báo "Phản hồi tuỳ chọn không hợp lệ" + nút Tải lại. `tests/credits_sync.py` đọc danh sách bằng `html.parser`, mục không đọc được hoặc tên trùng là FAIL; thêm `tests/credits_neg.py` (16 fixture âm) vào regression.
- Trang Dựng từ điển chữ `/matrix_dict` (tương đương `matrix_dict.html` gốc): ảnh từ tệp/dán/URL, dải màu + lấy màu, kéo chọn vùng, cắt sát, tách ký tự, sửa điểm, danh sách lưu trong trình duyệt, nhập/xuất `.txt`, lưu vào máy qua `PUT /api/file`. Dòng sinh ra được đối chiếu chéo với lõi C (`tests/mdcross.c`).
- Review R25 (`dm`/`matrix_dict`): binding tìm chữ đọc hết tuỳ chọn/danh sách trước rồi mới dùng ảnh/từ điển (metamethod không còn giải phóng được từ điển đang dùng; metatable từ điển khoá); trần bộ nhớ điểm giải mã 64 MiB/từ điển, 256 MiB/tiến trình; ghép ký tự hẳn bên phải, có quay lui + ghi nhớ thất bại, trần 20 triệu phép thử (vượt → lỗi rõ); nút Dừng được kiểm ở mọi pha (ảnh tích phân, mẫu không vừa ảnh, gom dòng OCR); OCR an toàn đa luồng; trần dòng từ điển 64 KiB + 2048 (dòng chuẩn hoá lớn nhất nạp lại được, trang Dựng từ điển đồng bộ); chữ cần tìm phải là chuỗi (số/rỗng/> 1024 byte = lỗi); chuỗi màu `RRGGBB-LLLLLL` 1..6 chữ số hex mỗi thành phần, phần rỗng = lỗi. Kiểm ghi công đọc đúng `<li>` không đóng/lồng. Test mới `tests/mdwork.c` (đa luồng, ThreadSanitizer).
- Review R26 (trang `/matrix_dict` + binaryzation): Lưu vào máy dùng `PUT /api/file` + `If-None-Match: *` (mới: máy chủ chỉ tạo, 412 khi đích có → hỏi rồi mới ghi đè); nhập/khôi phục kiểm trần matrix_dict (65536 dòng, 64 Mi điểm, ≤ 64 MiB) trước khi giải mã, giữ mọi bản ghi khác nhau (cùng hình khác chữ = hai mục + cảnh báo), tra trùng bằng Map; không vẽ xem trước mẫu > 512; đuôi `@` đo theo byte; huỷ đọc tệp nhập cũ; cảnh báo khi không ghi được localStorage; `img:binaryzation` chuỗi chặt (từ chối phân cách thừa, NUL). FA9: thao tác tệp REST theo file descriptor (`iOS/AnchoredFS.swift`). Trang Web Control: đăng nhập treo mở lại sau 15 s.
- LPegLabel 1.6.1 (MIT — cùng phiên bản `lpeglabel.so` của bản gốc) + `relabel.lua` nhúng: `require('lpeglabel')`, `require('relabel')`; chạy chung với LPeg (ký hiệu C đổi tên `lpl_*`).
- Trang `/matrix_dict` (FA17c): mã mẫu 6 ô với biến như bản gốc (`$shiftRect.*`, `$metaRect.*`, `$colorRange`, `$matrixList`, `$matrix`, `$word` — thay một lượt), vùng tìm (vùng thứ hai), ảnh bit PNG (tải / lưu `res/<tên>.png`) + mẫu `$imgFileBaseName`, kính lúp.
- Review R27: chép/xoá thư mục qua REST báo lỗi khi đọc thư mục lỗi giữa chừng (trước: chép thiếu mà báo thành công); thư mục chép giữ quyền nguồn; trang Web Control chạy được khi trình duyệt chặn `sessionStorage`; trang `/matrix_dict`: trần văn bản dán tính theo byte UTF-8, Xoá khi danh sách rỗng huỷ đọc tệp; LPegLabel đổi tên hàm debug `print*`; kiểm ký hiệu `nm` chạy được trên macOS và không lọt PASS khi `nm` lỗi.
- Trang `/matrix_dict` (FA17d): phóng bằng bánh xe (×1,1/×0,9 quanh con trỏ, 0,1–20×) và véo hai ngón; nhập toạ độ vùng tìm bằng số; huỷ kéo trả vùng về như cũ.
- Review R28 (mã mẫu): biến mở rộng `$lua:word`, `$lua:matrix`, `$lua:colorRange`, `$lua:matrixList` sinh chuỗi Lua luôn đúng cú pháp (mẫu mặc định dùng các biến này); mã sinh ra tối đa 128 Mi ký tự (kiểm trước khi dựng); Sao chép luôn sinh lại mã; cảnh báo khi thiếu dải màu/chữ/dòng/danh sách; tên PNG không được chứa `"`; các lỗi nhỏ khác (nút lưu không kẹt, đổi ảnh giữa lúc kéo, thông báo khi đổi tên PNG lúc đang lưu, bản nháp mã quá dài không mất). Kiểm mới `tests/mdtpl.c`.
- Review R29 (trang `/matrix_dict`): kéo / véo có CHỦ — một con trỏ kéo, đúng hai ngón véo; ngón thứ ba và con trỏ khác loại bị bỏ qua; nhấc/huỷ nhận cả khi ngoài ảnh; thao tác treo được dọn khi chạm lại, khi cửa sổ mất tiêu điểm/ẩn, khi đổi ảnh. Thu nhỏ sát mép giữ đúng điểm dưới con trỏ; ảnh rất rộng thu nhỏ không to ra; nút −/+ thu phóng (bàn phím). Ô toạ độ trống → báo lỗi (không thành 0); phóng không ghi đè ô đang sửa; vùng rỗng → ô trống. Mẫu mã lưu THƯA (chỉ phần khác mặc định); mã mặc định bản cũ (`[==[…]==]`) tự đổi sang mặc định mới, giữ tên/mã tự sửa. Về mặc định mà không lưu được → báo lỗi.
- Review R30 (trang `/matrix_dict`): lần kéo chuột bị mất tín hiệu nhả không còn bị "thả" hộ khi bấm vào ô khác (rê không giữ nút → huỷ; bấm ở bất kỳ đâu → dọn trước); đổi dải màu trong lúc kéo rồi huỷ → lưới chữ khớp vùng chọn đã khôi phục; bấm nút/đổi mức/lăn chuột giữa lúc véo không bị lần di ngón sau hoàn tác.
- Review R31 (trang `/matrix_dict`): chỉ nút chính của chuột (nút trái) và đầu bút bắt đầu kéo chọn vùng / vùng tìm / lấy màu — nút phải, nút thân bút không còn chọn vùng hay thêm màu ngoài ý.
- Review R32: test trang `/matrix_dict` chặt hơn (xem trước trước khi nhả ở lần kéo bắt con trỏ; huỷ lấy màu kiểm ngay).
- Gỡ lỗi từ xa (FA25): `POST /api/script/<p>/debug` thay 501 — chạy script `.lua` dưới LuaPanda 3.3.1 (nhúng, `Lua/luapanda/`) kết nối về IP máy gọi, cổng `debug_port` (mặc định 8818) như gốc; LuaSocket 3.1.0 nhúng (`third_party/luasocket/`) chỉ nạp trong phiên gỡ lỗi; nút Dừng vẫn cắt được khi đang chờ socket. Tài liệu `docs/DEBUGGER.md`; SBOM + ghi công 3 nơi; `NSLocalNetworkUsageDescription` thêm lý do gỡ lỗi.
- Engine: `require('string')`, `require('table')`… trả thư viện chuẩn (trước: lỗi "module không có").
- FTP (FA29): máy chủ sập giữa lúc gửi không còn làm app chết vì SIGPIPE; `ftp.upload` trả lỗi.
- Gói `.tep/.tar` (FA31): `POST /api/script/<p>/run` và `/debug` giải nén gói như gốc (cạnh gói, xoá mục cũ cùng tên; `.tar` bị xoá sau đó), chạy `main.lua` với `package.path` thêm thư mục gói, hoặc định dạng cổ điển (chép đè vào thư mục chính, chạy `lua/scripts/main.lua`); gỡ lỗi đọc cổng `.vscode/launch.json`. Đọc tar tự viết, chặt (từ chối `..`, bỏ symlink/thiết bị), ghi theo fd. Gói XPP, `.xpp`, `.xxt` vẫn 400.
- `/api/script/debug` (script tên "debug") không còn bị hiểu là route gỡ lỗi.
- Review R33 (gỡ lỗi từ xa): hàm hook người dùng (`debug.sethook`) lặp vô hạn vẫn Dừng/Tạm dừng được; gọi `debug.sethook` liên tục không còn làm mất Dừng; `socket` hết hạn đúng thời hạn khối/tổng (trước: thời hạn khối > 0,1 s không bao giờ hết); luồng dữ liệu vào liên tục vẫn Dừng ngay; engine chỉ chạy một script tại một thời điểm (lần gọi chồng lấn bị từ chối rõ).
- Review R34 (gói `.tep/.tar`): gói không có tệp nào bị từ chối; tệp chạy đọc ngay lúc giải nén (không đọc lại theo đường dẫn); gói cổ điển có tệp nằm trong chính thư mục giải nén bị từ chối trước khi ghi/xoá; gói XPP và `.config` quá 1 MiB bị từ chối trước khi xoá thư mục cũ; header tar treo ở cuối gói = gói hỏng. `socket.settimeout(math.huge)`/hạn rất lớn vẫn Dừng được; hạn dưới 1 ms chờ đủ; cổng gỡ lỗi dạng hex thực dài đọc như `tonumber` của Lua.
- Review R35 (gói `.tep/.tar`): bố cục gói được kiểm TRƯỚC khi xoá bản cũ — tệp và thư mục cùng chỗ, gói cổ điển ghi đè chính gói, tên chỉ khác hoa/thường đều bị từ chối, bản cài cũ giữ nguyên; tệp chạy có mà không đọc được báo 400 (không phải 404).
- Review R36: so tên trong gói gộp hoa/thường kiểu case folding (σ/ς, ß/SS) và bắt cùng chữ khác dạng Unicode; kiểm bố cục gói dùng cây có trần 50 000 nút (gói phình trước đây có thể tốn hàng trăm MB khi kiểm).
- Review R37: so tên gộp đúng cả dạng Unicode có dấu đổi thứ tự; đọc gói không chép (gói 30 MiB: đỉnh bộ nhớ 107 MB → 48 MB).
- Review R38: so tên gộp cả ẞ (S sắc hoa) với ß/SS.
- Review R39 (bảo mật): mọi kiểm tra tên/đường dẫn tệp làm theo byte như hệ tệp (`iOS/PathBytes.swift`). Trước đây tên có "/" đứng cạnh dấu kết hợp (vd. `a/\u{301}b`) được coi là một tên, nên thao tác tệp có thể đi xuyên symlink ra ngoài Documents (gói `.tep` cổ điển, chép/chuyển qua Web API); tệp ẩn dạng `.\u{301}x` cũng không bị lọc.
- Review R40: nhận diện route `/api/script/…/run|debug`, `/api/file/<thuật toán>` theo byte; kiểm "thư mục nằm trong thư mục" tách theo byte nhưng coi tên NFC/NFD là một (như APFS).
- Review R41: đổi tên tệp trong trình duyệt tệp — đuôi tên gõ ở dạng Unicode khác (NFC/NFD) không còn bị nối thêm lần nữa.
- Chưa build Xcode, chưa test iPhone; Entitlements.plist không đổi.

## [chưa phát hành] — 2026-12-20

### Sửa build TIPA (GitHub Actions `build-tipa.yml`, Xcode 16.4 / Swift 6.1.2)
- `project.yml`: target `XtouchPRTests` dùng product type `bundle.unit-test` (XcodeGen không có `bundle.unit-testing` → "Parsing project spec failed", run 50638653964).
- `iOS/HostFeatures.swift`: `CNPhoneNumber(stringValue:)` (không có `init(string:)`).
- `iOS/DocumentView.swift`: `ToolbarContentBuilder` chỉ hỗ trợ `if` từ iOS 16 → chuyển điều kiện `dirty` vào trong `ToolbarItem`; hành vi giữ nguyên (nút "Quay lại" chỉ hiện khi có thay đổi chưa lưu).
- Widget `MocWidget`: `CFBundleShortVersionString = $(MARKETING_VERSION)` (0.3) thay vì mặc định 1.0 của XcodeGen — iOS yêu cầu extension trùng version app. Bước Package của workflow so sánh version từng `.appex` với app, lệch thì fail.
- Kết quả: run 50639983444 PASS; `XtouchPR.tipa` 1 462 130 byte, cấu trúc Payload/XtouchPR.app (Info.plist, binary arm64 nhúng đủ Entitlements.plist, PkgInfo, Assets.car, PlugIns/MocWidget.appex ký ad-hoc, vi/en/zh-Hans.lproj, PrivacyInfo). Chưa test trên iPhone thật. Không đổi Entitlements.plist, Bundle ID, tên app.

## [chưa phát hành] — 2026-12-19

### Đổi tên / phát hành
- **Danh tính app**: tên hiển thị **XtouchPR**, bundle **com.xtouchpr.XXTExplorer**, file phát hành **XtouchPR.tipa** (tên target Xcode nội bộ giữ `Moc`).
- **Chính sách phát hành**: KHÔNG tự động xuất TIPA khi push. `build-tipa.yml` chuyển sang chỉ `workflow_dispatch` (chờ ChatGPT áp — token workflow). `verify-moc.yml` vẫn chạy test theo push. Xem `docs/BUILD-RELEASE.md`.

### Sửa P0 (crash khi mở trên iPhone)
- Thu gọn `Entitlements.plist` còn 2 khoá HID; gỡ `platform-application`/`no-sandbox`/`QuartzCore.secure-mode` (nghi làm app GUI bị từ chối mở). Source capture giữ nguyên.
- `Explorer.home`: `[0]` → `.first ?? NSTemporaryDirectory()` (tránh trap index-out-of-range khi không có container). Xem `docs/CRASH-P0.md`.

### Thêm (thư viện chuẩn Lua — phân tích từng hàm, xem docs/LUA-STDLIB-ANALYSIS.md)
- **math** + **coroutine**: mở đầy đủ (thuần VM/libm, không syscall) — test đầy đủ Linux.
- **os**: mở `time/date/clock/difftime`; GỠ `execute/exit/remove/rename/tmpname/getenv/setlocale`
  (chạy shell / giết app host / ghi FS ngoài sandbox / rò môi trường). io/debug/package: tài liệu hoá lý do không mở.

### Thêm (screen — bổ sung, thuần C test được qua stub frame)
- **screen.get_color(x,y)** (0xRRGGBB, 0-based, ghép color.explode), **screen.width()/height()**.
  Engine **87 → 90 API**. Test trong auto.c (frame 8×6, pixel (3,2)=10,20,30).

### Thêm (color — ghép/tách/so màu, thuần C)
- **color.rgb(r,g,b)** (clamp 0..255 → 0xRRGGBB), **color.explode(c)** → r,g,b, **color.distance(c1,c2)** (chênh kênh lớn nhất), **color.similar(c1,c2[,tol])** → bool. Engine **83 → 87 API**. Test đầy đủ Linux (clamp biên, distance, similar). Không cần quyền.

### Thêm (http.download)
- **http.download(url, path [,headers] [,timeout])** — GET rồi ghi thân phản hồi ra tệp ATOMIC (temp + rename, quyền 0644); trả `true,status` hoặc `nil,err`; lỗi mạng → KHÔNG tạo tệp. Engine **82 → 83 API**. http_core thêm tham số save_path (dùng chung máy gửi request). Test ghi/đọc + atomic (không tạo tệp khi lỗi) trên Linux PASS.

### Thêm (sys — thông tin bộ nhớ)
- **sys.available_memory() / sys.total_memory()** (byte) — host hook `moc_host_meminfo` (iOS: os_proc_available_memory + ProcessInfo.physicalMemory). Engine **80 → 82 API**. Marshaling test Linux PASS; giá trị thật chờ thiết bị.

### Thêm (utils — ngẫu nhiên an toàn)
- **utils.gen_uuid()** (UUID v4 RFC 4122, 36 ký tự) + **utils.random_bytes(n)** (CSPRNG host: iOS arc4random_buf, khác /dev/urandom; trần 1 MiB). Engine **78 → 80 API**. Host hook `moc_host_random` trong `iOS/AppInfo.swift`. Test định dạng/biên trên Linux (stub xác định) PASS.

### Thêm (image — RGBA8888 trong bộ nhớ; decode tệp qua host hook)
- **image.new / load_file / compare + img:size/pixel/crop/compare** — ảnh là userdata (metatable `moc.image`, `__gc` tự free), toạ độ 1-based, trần 1 ảnh 64 MiB. Engine **73 → 78 API**. Logic C thuần (new/pixel/crop/compare) **test ĐẦY ĐỦ trên Linux** (không chờ thiết bị); `load_file` cần host decode (marshaling qua stub 2x2). Kiểm biên: ngoài biên→nil, sai độ dài/kích thước→nil,err, khác kích thước khi compare→nil,err, dung sai mỗi kênh.

### Thêm (app — host hook Bundle.main / UIApplication, API công khai, KHÔNG cần entitlement)
- **app.bundle_id / version / build / name / open_url / can_open** — `iOS/AppInfo.swift`. Engine **67 → 73 API**. `open_url` chờ completion (ngắt được, ≤10s). KHÔNG chạy/kill app khác (API riêng tư iOS — ghi "không hỗ trợ"). Test marshaling (stub) PASS. **Hành vi thiết bị CHƯA test**.

### Thêm (dialog — host hook UIAlertController, API công khai, KHÔNG cần entitlement, ĐỒNG BỘ)
- **dialog.alert / dialog.input / dialog.confirm** — `iOS/Dialog.swift` (hiện UIAlertController trên main, chặn engine off-main, chờ ngắt được bằng cờ dừng; không có view controller → trả nil/huỷ, không crash). Engine **64 → 67 API**. Hộp userdata `__gc` cho input tránh rò khi OOM. Test marshaling (stub) PASS. **UI thật CHƯA test** (chờ thiết bị).

### Thêm (http — host hook URLSession, API công khai, KHÔNG cần entitlement, ĐỒNG BỘ)
- **http.get / http.post / http.request** — `iOS/HttpHost.swift` (URLSession + semaphore, chạy trên queue nền `vn.moc.automation` nên không deadlock UI). Engine **61 → 64 API**. Headers nhận/trả bảng `{Key=Value}`; thân nhị phân an toàn; HTTP 4xx/5xx trả body+status (không coi là lỗi); timeout mặc định 30s. Hộp userdata `__gc` tránh rò con trỏ host khi OOM. Test marshaling C↔Lua (stub echo) PASS. **Mạng thật CHƯA test** (chờ thiết bị).

### Thêm (device — host hook UIDevice/UIScreen, API công khai, KHÔNG cần entitlement)
- **device.name / model / system_version / battery_state / idiom / battery_level / screen_scale / screen_size** — `iOS/Device.swift` (main thread). Engine **53 → 61 API**. KHÔNG expose UDID/serial (API riêng tư). Test marshaling C↔Lua trên Linux (stub giá trị) — PASS. **Hành vi thiết bị thật CHƯA test** (chờ iPhone).

### Thêm (clipboard — host hook UIPasteboard, KHÔNG cần entitlement)
- **clipboard.get / set / has_text / clear** — mã Swift thật (`iOS/Clipboard.swift`, UIPasteboard, truy cập main thread). Engine **49 → 53 API**. Test **marshaling C↔Lua** round-trip trên Linux bằng stub in-memory (`tests/hoststub.c`) — PASS. **Hành vi thực tế trên thiết bị CHƯA test** (chờ iPhone); iOS 14+ đọc pasteboard có thể hiện thông báo hệ thống.
- Hạ tầng test: `tests/hoststub.c` (stub host hook dùng chung) link vào mọi test; thêm hook mới chỉ sửa một nơi.

### Thêm (string — Lua thuần PRELUDE, test trên Linux, không cần quyền)
- **string.replace** (plain, mọi lần, không chồng lấn), **string.pad_left/pad_right** (đệm bề rộng), **string.lines** (tách dòng khớp file.read_lines). Tiện ích string 7 → 11.

### Thêm (file — C thuần POSIX, test trên Linux, không cần quyền)
- **file.copy(src,dst)** (sao chép byte, dọn dst khi lỗi), **file.move(src,dst)** (rename + fallback copy/remove nếu EXDEV), **file.read_lines(path)** (tách dòng, bỏ `\r` cuối). Engine **46 → 49 API** (file 9 → 12). Test copy/move/read_lines + ca lỗi nguồn thiếu.

### Thêm (hash/checksum — C thuần, test vector chuẩn trên Linux, không cần quyền)
- **utils.sha1** (RFC 3174 → hex 40), **utils.sha256** (FIPS 180-4 → hex 64), **utils.crc32** (IEEE/zlib → số nguyên). Test ca rỗng, "abc", 448-bit đa khối, "123456789"=0xCBF43926. Engine **43 → 46 API** (utils 7 → 10).

### Thêm
- **utils.md5** (RFC 1321, C thuần) — checksum hex 32 ký tự; test theo vector chuẩn. Engine → **43 API**.

### Thêm (nhóm file + string — test trên Linux, không cần quyền Apple)
- **file** (C thuần POSIX): `read`, `write`, `append`, `exists`, `is_dir`, `size`, `remove`, `mkdir` (đệ quy), `list`. Nhị phân OK; trả `nil,err` khi lỗi; giới hạn đọc 128 MiB. Trên iOS bị sandbox giới hạn trong container app (không vượt sandbox). Test `tests/fileapi.c`.
- **string** (mở rộng PRELUDE, giữ nguyên thư viện gốc): `trim/ltrim/rtrim`, `starts_with/ends_with/contains` (so chuỗi con, không regex), `split`. Engine: 33 → **42 API** + 7 tiện ích string.

### Thêm (nhóm dữ liệu — C thuần, test trên Linux, không cần quyền)
- **json**: `json.encode` / `json.decode` (bộ mã hoá/giải mã C thuần trong `AutoBridge.c`): mảng↔object theo khoá 1..n liên tục, escape chuỗi, `\uXXXX` + cặp surrogate → UTF-8, chặn lồng > 200 và NaN/Inf, trần kết quả 64 MiB; `decode` trả `nil,err` khi JSON sai (không ném).
- **utils**: `base64_encode/decode` (RFC 4648), `hex_encode/decode`, `url_encode/decode` (percent RFC 3986; decode cả `+`→space). Nhị phân OK.
- **sys** mở rộng: `sys.time` (giây Unix), `sys.clock` (giây đơn điệu), `sys.rnd` (RNG xorshift; 0/1/2 tham số).
- Test mới `tests/dataapi.c` + bước trong `tests/run-automation.sh`; self-test thiết bị `tests/device/selftest.lua` phủ các API trên. Engine: 22 → **33 API**.

### Thêm (quyền / build / review)
- **Info.plist**: `NSLocalNetworkUsageDescription` + ATS `NSAllowsLocalNetworking` (tab Điều khiển qua LAN), `NSPhotoLibraryUsageDescription` (đọc ảnh OCR/mẫu). Quyền công khai, không cần Apple duyệt.
- **Watcher Codex** `tools/codex-watch.sh`: phát hiện commit mới trên `build/moc-tipa` → chạy Codex review; dedup theo SHA, khoá chống chồng chéo, tối đa 3 vòng/SHA → BLOCKER, có start/stop/status/log. Không tự vá/commit/push/merge.

### Sửa / ghi nhận trung thực
- Phát hiện: workflow **trên origin thiếu bước `ldid`** → `.tipa` đã build (run 50437815910) **chưa nhúng entitlements**; HID/capture chưa thể hoạt động cho tới khi cập nhật workflow (cần token scope `workflow`). Xem `docs/PERMISSIONS.md` (BLOCKER).

### Thêm
- **Native Automation Engine** (`iOS/AutoBridge.c`, engine `moc_auto_run` riêng, không đụng sandbox văn bản `moc_run`):
  - touch: down, move, up, tap, swipe, drag
  - key: down, up, press (phím cứng: HOME/POWER/VOLUME…)
  - screen: size, snapshot, color, find_color, is_colors, find_image, ocr, wait_color, tap_color
  - sys: msleep, log, toast, tick
  - Trần RAM 256MB, nút Dừng (cắt vòng lặp vô hạn), xử lý lỗi qua pcall.
- **Backend HID** (`iOS/HID.c`): bơm chạm (digitizer) + phím (keyboard) qua IOKit, nạp hàm bằng `dlsym` (build không fail dù thiếu symbol). *Chưa test trên thiết bị thật.*
- **Host** (`iOS/Automation.swift`): chạy script nền, log, cờ Dừng; chụp cửa sổ app, OCR Vision, giải mã ảnh.
- **UI**: tab "Tự động hóa" (`iOS/AutomationPanel.swift`) — soạn/Chạy/Dừng, chạm nhanh, chụp/OCR, log + banner lỗi.
- **Điều khiển XXTouch từ xa** (`iOS/XXTouchClient.swift`, `iOS/RemoteControl.swift`): tab "Điều khiển" gọi HTTP API `/api/*` của XXTouch thật (trạng thái máy, chọn/chạy/dừng/tạm dừng script). Không tích hợp license.
- **Entitlements.plist** + nhúng `ldid` trong workflow build (cho TrollStore).
- **Tài liệu**: `docs/` (FEATURE-PARITY-AUDIT, MISSING-FEATURES, API-COMPATIBILITY-MATRIX, IMPLEMENTATION-ROADMAP, DEVICE-TEST-MATRIX, PERMISSIONS, apple-dossier, engine-review, automation-status).
- **Governance review**: AGENTS.md, CLAUDE.md, CODE_REVIEW.md, REVIEW_WORKFLOW.md, REVIEW_STATUS.md.
- **Test**: `tests/run-automation.sh` (+ `tests/auto.c`, `tests/luacheck.c`, `tests/device/*.lua`) — regression engine chạy trên Linux/macOS, không cần thiết bị.

### Trạng thái
- Đã test logic trên Ubuntu (engine, thuật toán ảnh, Dừng, trần RAM, strict compile, cú pháp script). Regression PASS.
- Chờ build iOS (macOS/Actions) và test iPhone thật (0 chức năng đã test thiết bị).
- Chức năng cần quyền Apple (HID, chụp toàn màn hình): source hoàn thiện, hồ sơ ở `docs/`.

### Sửa (sau Codex review commit d831f6f)
- P0: khai báo `moc_host_screen_size` trong `HID.c` (trước đây vỡ build iOS).
- P1: `screen.wait_color` chụp lại khung mỗi vòng (không timeout oan khi màu xuất hiện sau).
- P1: nhả chạm/phím còn giữ khi script dừng/lỗi (`release_inputs`).
- P1: bộ đệm log có trần + gộp flush (chống phình RAM khi log dồn dập).
- P2: đọc `UIScreen` trên main thread; chụp theo `nativeBounds` để khớp hệ toạ độ HID; `find_image` kiểm Dừng trong vòng so pixel.
- Chi tiết: `reviews/d831f6f.md`. Regression sau vá: PASS.

### Giữ nguyên
- Sandbox văn bản `moc_run`, Explorer, Studio, ImageLab, Journal, Settings, License server/client — không đổi.
