# NHẬT KÝ SỬA LỖI — XtouchPR

Tệp này trả lời “làm tới đâu rồi”. Cập nhật mỗi lần sửa xong một việc.

- **Tra nhanh:** `python3 scripts/fixlog.py từ khoá` (không cần dấu), ví dụ `fixlog.py am luong`, `fixlog.py dofile`, `fixlog.py unzip`.
- Chi tiết từng bản: `CHANGELOG.md`. So với bản gốc: `docs/ORIGINAL-COMPARISON.md`. Còn thiếu gì: `docs/GAP-AUDIT.md`.
- Trạng thái: ✅ đã thử trên iPhone · 🟡 mới qua bài kiểm trên PC · 🔧 đang làm · ⏳ chờ chủ dự án · ⛔ không làm

## 1. Đang làm và còn lại

Cập nhật: 2026-12-26 20:03

| Mã | Việc | Bản | Trạng thái | Ghi chú |
|---|---|---|---|---|
| 39-03 | Mở `.ipa/.tipa/.deb/.mobileconfig` từ danh sách tệp | 0.39 | 🟡 | chưa bấm thử nút “Cài ứng dụng” trên máy |
| 39-19 | Máy đã cài bản trước ngày đổi logo vẫn hiện logo cũ trong 0,6 giây đầu khi mở ứng dụng | — | ⏳ | gói ứng dụng chỉ có logo mới; ảnh khởi động do tiến trình `splashboardd` của iOS vẽ, nó chạy từ lúc bật máy và giữ bộ ảnh cũ trong bộ nhớ (xoá ảnh đệm ở `Library/SplashBoard/Snapshots/<bundle id>` thì nó vẽ lại vẫn ra logo cũ). Đã thử đổi tên ảnh và màu của màn hình khởi động kèm tệp ảnh rời: vẫn ra logo cũ. Hết sau khi khởi động lại máy, respring, hoặc khởi động lại riêng tiến trình đó |
| 41-01 | `no_os_execute.cp_r` của 0.40 làm rỗng tệp khi chép vào chính thư mục chứa nó, và xoá thư mục ở đích khi nguồn có liên kết trùng tên | 0.41 | 🟡 | viết lại theo ~30 tình huống hỏi bản gốc trên máy (`tests/compat/observed_noexec.lua`); PC đạt; chờ build 0.41 để so từng dòng trên máy bằng `T/names/noexec8–10.lua` |
| 41-02 | “Thư mục gốc”: “Chép vào Script của tôi” đè script trùng tên; chép thư mục vào chính nó chạy mãi; đổi tên trong thư mục chỉ root đọc được đè tệp có sẵn; chép thiết bị (`/dev/zero`) không dừng | 0.41 | 🟡 | tìm bằng đọc code, chưa ai gặp; sửa ở `iOS/RootBrowser.swift` (`copyHome`, `moc_fs_kind`), `Lua/moctree.c` (`inside_itself`, `cp_enter`); PC: `tests/roothelper.c` thêm 3 kiểm; chờ bản build để bấm thử trên máy |
| 41-03 | Đổi tên/xoá trong “Thư mục gốc” không báo cho script đang chọn, script khởi động, lịch, bản nháp | 0.41 | 🟡 | gọi `WebControlServer.followSelection` khi mục nằm trong thư mục nhà; chờ thử trên máy |
| 41-04 | Tiến trình nền: cài bản mới lúc app đóng có thể làm keeper thoát hẳn (tệp chương trình vắng mặt chốc lát) | 0.41 | 🟡 | `iOS/Service.c` `settled()`: chờ tệp nằm yên tới 40 s rồi `execve`, thử lại; dịch vụ thấy tệp vắng thì thoát kiểu AGAIN thay vì DONE; PC: `tests/service.c` thêm ca “waits for a program that is being replaced”; chờ thử cài đè trên máy mà không mở app |
| 41-05 | Tiến trình nền: lịch không chạy khi rơi về chế độ một mình; Dừng lúc `os.restart` để lại dấu chạy lại; dịch vụ chết giữa script không để lại dòng nào; app nối lại không đọc lại lịch; hai cuộc đua lúc khởi động | 0.41 | 🟡 | `ServiceClient.settled` → `reconcileScheduler`; `cancelled()` gọi `note(nil)`; khoá `runningScript` + `tellInterrupted()`; `Scheduler.reload()` ở “state” đầu; keeper thử khoá 25 lần; vòng nối gọi lại `moc_service_start` |
| 41-07 | Trình soạn: Lưu khi tệp đã bị xoá/đổi tên nơi khác thì kẹt lỗi, chỉ còn “Bỏ thay đổi”; BOM bị đẩy vào giữa dòng khi thụt lề; Return ghi LF vào tệp CRLF; giới hạn cỡ tệp UTF-16 tính sai | 0.41 | 🟡 | `iOS/TextDocument.swift` `save`, `iOS/EditorCore.swift` `type`/`shift`, `iOS/DocumentTools.swift`; tìm bằng đọc code; chờ thử trên máy |
| 41-08 | Web Control: máy khách chậm bị cắt đuôi tệp tải (reset 2 s sau khi giao dữ liệu cho kernel) | 0.41 | 🟡 | `PlainLink.release` + `PosixSocket.unsent` (`iOS/TcpLink.swift`); PC: `tests/webserver/client.py` `test_slow_reader_gets_everything` — bản cũ nhận 4,8/6,3 MB rồi reset, bản sửa nhận đủ; chờ thử trên máy với `curl --limit-rate` |
| 41-09 | Web: ảnh khổng lồ ở `/api/pasteboard/write`; WebDAV ngắt sau thao tác >60 s; thư mục tạm của `/spawn` không giới hạn số tệp; huỷ kết nối trước khi `start` | 0.41 | 🟡 | sửa theo đọc code; các bài web server trên PC phải vẫn qua |
| 41-10 | Chưa sửa (ghi lại): đổi tên từ nơi khác không báo cho trình soạn đang mở (nay lưu lại dưới tên cũ, không mất chữ); iPad đổi đuôi tệp đang mở; tệp tạm `.moc-*.tmp` còn lại nếu tiến trình bị tắt giữa lúc ghi; khoá ghi không chung giữa app và tiến trình nền (khe rất hẹp) | — | ⏳ | mỗi cái cần thiết kế riêng hoặc máy iPad; không gây mất dữ liệu trong dùng thường |
| 41-11 | Giấy phép phía máy: tiến trình nền giữ “chưa xác nhận” sau khi app đã xác minh lại (ngày hết hạn không đổi nên không có tin nào gửi sang); lần hỏi lại lúc hết hạn tự huỷ vì `.task(id: expiry)` | 0.41 | 🟡 | app gửi `op: licence` sau mỗi lần xác minh, dịch vụ gọi `licence()`; `Task { await submit(false) }` ngoài tác vụ bị huỷ; chờ thử trên máy |
| 41-12 | Giấy phép, CHỜ CHỦ DỰ ÁN QUYẾT: (a) mã đã gia hạn trên máy chủ nhưng máy đóng app sẽ dừng ở ngày hết hạn CŨ, phải mở app từng máy (tiến trình nền không tự hỏi máy chủ); (b) bấm “Kiểm tra lại” lúc máy chủ trả lời lạ (429/403/HTML của mạng khách sạn) làm khoá giấy phép đang hợp lệ tới khi tắt mở lại app — bài `tests/licensepolicy` đang ghi đây là chủ ý; (c) chưa chắc: app bị đánh thức lúc máy khoá có mật mã không đọc được Keychain | — | ⏳ | thuộc chính sách giấy phép nên không tự đổi; đề xuất: (a) dịch vụ hỏi `/check` một lần trước khi dừng vì hết hạn, (b) giữ giấy phép khi câu trả lời không đọc được, như khi mất mạng |
| 41-13 | `file.copy/move` đường dẫn tương đối lồng vào chính nó (0.40 trên máy: 2.825 thư mục/30 s); Dừng giữa lúc ghi đè làm đích biến mất | 0.41 | 🟡 | `Lua/handbook/handbook.lua` `real()` + `fs.replace`; PC: `tests/handbook/regress62.lua`; chờ thử trên máy |
| 41-14 | Soát lại chính bản sửa 0.41 (agent độc lập): giới hạn 300 tệp `/spawn` có thể xoá tệp của script đang chạy → chỉ dọn khi một lượt chạy mới được nhận; kết nối đang gửi nốt không được đếm → tối đa 16; `FrameMeter.begin` chạm thư mục nhà trên luồng chính lúc mở app → chuyển ra nền; dòng “dừng đột ngột” báo sai khi dịch vụ chủ động thoát hoặc khoá bị đồng bộ ngược → `forgetRun()` + `skip` | 0.41 | 🟡 | không có lỗi biên dịch nào được tìm thấy |
| 41-15 | Buộc thoát để lại ngón tay trên màn hình; `screen.capture3` lỗi để lại hướng 0 | 0.41 | 🟡 | `moc_hid_release_touches()` trước `_exit` (`ServiceProcess.leave`, `EngineProcess.stop`), `upright_image` trong `Lua/compat/image.lua` |
| 41-16 | ĐÃ HỎI BẢN GỐC, GIỮ NGUYÊN: `file.unzip` gặp tệp chắn thư mục trả `true` (gốc cũng vậy); `file.zip('bk.zip','.')` nén cả zip cũ (gốc cũng vậy, kể cả đường dẫn đầy đủ — bản mình loại ra ở đường dẫn đầy đủ); đối tượng chạm sau `touch.off(1)` dùng lại ngón 1 (gốc cũng vậy) | — | ✅ | đo trên máy thử jailbreak, 25/12 |
| 41-17 | Lịch và script khởi động: “Hằng ngày” chạy bù rồi chạy lại ngay; “Mỗi N phút” trôi 0,1–1 s mỗi chu kỳ; tác vụ lịch chạy cả khi đang ghi thao tác; script khởi động bị “Engine đang bận” không thử lại; script khởi động chạy lại mỗi lần mở app khi không có gì giữ tiến trình nền; tắt phím âm lượng từ web chưa có hiệu lực ngay trong app; `mv` của shell khác ổ xoá thư mục đích | 0.41 | 🟡 | `iOS/ScheduledTask.swift` (`deadline`, `ran`, `due`), `iOS/Scheduler.swift`, `iOS/StartupPlan.swift` (mới), `iOS/Service.c` (`moc_service_era`), `iOS/ServiceProcess.swift`, `iOS/WebConsoleApi.swift`, `iOS/ServiceClient.swift`, `Lua/compat/std_more.lua`; kiểm PC: `tests/logbuffer`, `tests/service.c`, `tests/compat/shell_mv_volumes.lua`; chờ thử trên máy. Cửa sổ “chạy bù thay cho lần đúng giờ” là 1 giờ, script khởi động chờ engine tối đa 10 phút: hai con số do tôi chọn, chủ dự án có thể đổi |
| 41-17b | Ghi lại, CHƯA SỬA: `file.unzip` mục symlink trỏ ra ngoài; `file.write` không nguyên tử; kích thước màn hình máy Plus/Display Zoom; tệp tạm `.moc-*.tmp` | — | ⏳ | chưa có bằng chứng từ bản gốc (đêm 25→26/12 chưa hỏi được bản gốc về symlink trong zip); không đổi khi chưa biết bản gốc làm gì |
| 41-18 | CHUẨN ĐỂ SO từ 25/12 (lệnh chủ dự án): bản gốc MỚI NHẤT 1.3.8-20261225 trên máy thử không jailbreak; bản 20260402 chỉ để tham khảo. Đã dò 3.458 tên của nó trong bản mình: 3.070 có sẵn | — | ✅ | công cụ `orig2.sh` / `mine2.sh`, dữ liệu `names/o2/` (ngoài repo) |
| 41-19 | Thêm theo bản gốc mới: `sys.assistive_touch`/`set_assistive_touch`, `sys.reduce_motion(_slide)`/`set_…`, `sys.autolock_time`/`set_autolock_time`, `sys.runtime_ports`, `sys.interface_language`; hằng `XXT_LOGICAL_HOME_PATH`, `XXT_LOGICAL_CONF_FILE_NAME`, `XXT_DEVICE_SERIAL`, `XXT_RUNTIME_GENERATION`, `XXT_RUNTIME_PORTS`, `XXT_RUNTIME_PROFILE`, `XXT_PREFERENCES_PATH`, `XXT_USER_DEFAULTS_PATH`; `require('gamepad')`/`require('mouse')`; `unix.raw_readlink`/`raw_symlink`; nhóm `cv.core.*` (41 hàm) và `cv.imgproc.*` (66 hàm) | 0.41 | 🟡 | `Lua/compat/system.lua`, `image_cv.lua`, `input.lua`, `Lua/extlibs/unix.lua`, `iOS/SystemControl.c` (`moc_sys_autolock_now`), `iOS/AppInfo.swift`; bài kiểm `tests/compat/observed_new1225.lua` |
| 41-20 | image.cv lệch bản gốc (có từ trước): chia ma trận số thực cho 0 ra NaN (gốc: 0); hai ma trận khác cỡ / khác kênh / khác kiểu số được tính bừa hoặc báo lỗi kiểu khác (gốc: `src sizes must match`, `src channels must match`, `src types must match`, `(x)`, `(y)`, `(magnitude)`, `(angle)`); tham số contour không phải bảng (gốc mới: `table expected, got …`); `approx_poly_dp` kiểm tham số 2 trước tham số 1 | 0.41 | 🟡 | `Lua/compat/image_cv.c` (`k_arith`), `image_cv.lua` (`fits`, `pair`, `READ.c`) |
| 41-21 | Bản gốc mới có mà bản mình CHƯA có (đợt sau, không có tài liệu công khai, phải hỏi từng chữ ký): 43 hàm cv chỉ nằm trong nhóm (`features2d`, `objdetect`, `video`, `videoio`, `calib3d`, `aruco`, `img_hash`, `imgcodecs`, 8 hàm `imgproc`, `cv.mat.zeros/ones/eye/from_table/from_bytes`); `wificonf`, `ethconf`, `localization`, `app.local_network_permissions`, `sys.respring`; `simulated_location` (giả lập GPS: cần entitlement, chờ chủ dự án) | nhiều tệp, xem 41-23…41-32 | 🟡 | phần lớn đã làm trong 41-23…41-32; phần còn thiếu gom ở 41-33 |
| 41-22 | Ghi nhận về BẢN GỐC mới: script treo khi gọi `cv.bitwise_and/or/xor`, `cv.hconcat` với hai ma trận khác kiểu (phải bấm dừng). Bản mình báo lỗi rồi chạy tiếp: giữ nguyên | — | ✅ | công cụ thử đã chặn các lệnh này |
| 41-23 | `ui_element` thiếu 10 tên và lệch câu trả lời so với bản gốc mới (0.6.6); `set_value/scroll` với bộ chọn không khớp gì | `Lua/compat/input_elements.lua`, `iOS/CompatElements.c` | 🟡 | PC: `observed_uielem.lua`, ELEMENTS OK. Chưa có: `observe` nhận sự kiện thật, phần tử chứa trong snapshot |
| 41-24 | `ui_elerthelper` chưa có (15 tên); `alerthelper.plainPattern/equalPattern` nhận sai kiểu | `Lua/compat/input_elert.lua` | 🟡 | PC: `observed_elert.lua`. Dịch vụ nền tự bấm cảnh báo là thiết kế riêng, phải thử trên máy |
| 41-25 | Thiết bị ảo bàn phím/chuột/tay cầm là bảng (gốc: userdata), câu lỗi `key.input_text`, `pasteboard.write_items`, `app.localized_name()`, `thread.sleep('x')` lệch bản gốc | `Lua/compat/input_devices.lua`, `input.lua`, `std.lua`, `system.lua`, `handbook.lua` | 🟡 | PC: `observed_behav1225.lua` |
| 41-26 | `wificonf`, `ethconf`, `localization`, `app.local_network_permissions`, `sys.respring`, `simulated_location` chưa có | `Lua/compat/system_net.*`, `system_sim.c`, `iOS/NetConfig.c`, `iOS/LocationSim.c` | 🟡 | PC: `observed_sysmods.lua`. `simulated_location` cần entitlement `com.apple.locationd.simulation` (đã ghi hồ sơ Apple, chưa có thì trả lý do); `set_config` chưa làm |
| 41-27 | `jscore`: thiếu phương thức context/value, `eval` trả giá trị Lua (gốc: đối tượng giá trị, lỗi dạng JSON) | `Lua/compat/ffi_jscore.c` | 🟡 | PC: FFI OK với JavaScriptCore thật. Chưa có môi trường kiểu Node trong context |
| 41-28 | Mô-đun mã nguồn mở bản gốc kèm theo mà app chưa nhúng: serpent, inspect, mbox, slaxml, path.*, mqtt.*, mobdebug, LuaPanda qua require, copas 4.12.0 + copas.future, bí danh `.init` | `third_party/*`, `Lua/compat/oss_modules_embed.c`, `net.lua` | 🟡 | PC: `observed_oss.lua`, COMPAT-NET OK, CREDITS OK |
| 41-29 | `image.cv`: `cv.mat.zeros/ones/eye/from_table/from_bytes`, `bytes/reshape/roi`, 6 hàm imgproc, `imgcodecs`, `img_hash`; `calib3d`, `bf_matcher`, `simple_blob_detector`, `qr_code_detector` (quirc) chưa có; `m:get/set` lệch bản gốc | `Lua/compat/image_cv_more.*`, `image_cv_feat.*`, `third_party/quirc` | 🟡 | PC: `observed_cv_more.lua`, `observed_cv_feat.lua` so từng dòng với bản gốc |
| 41-30 | onnxruntime: `release/is_released/is_closed` của các đối tượng; `yolo_onnx`, `yolo_tracker`, `paddleocr_onnx`; `ncnn` (tên + ma trận), `paddleocr_ncnn`, `yolo_ncnn`, `ssl.clientparams` chưa có | `Lua/handbook/coreml.lua`, `Lua/compat/image_yolo.lua`, `image_ncnn.lua` | 🟡 | PC: ORT-REAL OK, `observed_ncnn.lua`. Mô hình ncnn chưa chạy được (chưa nhúng thư viện): trả lý do |
| 41-31 | Đối tượng `app(bid)`, `async_http_request_object`, `websocket.client_gcd/server_gcd`, giới hạn header `socket.http`, LuaSec `checkhost/sethost`, tiêu đề hộp thoại, `vpnconf` 0.9, `XXTEnv` chưa có | `Lua/compat/net_appobj.lua`, `net_asyncreq.lua`, `net_wsgcd.lua`, `net_sockext.lua`, `third_party/luasec/luasec_mbedtls.c` | 🟡 | PC: `observed_netobj.lua`, COMPAT-NET OK |
| 41-32 | Giao diện app chỉ có 3 ngôn ngữ (gốc: 11); trang màn hình của Web Control thiếu gõ bàn phím máy tính, cuộn chuột, clipboard, thả thư mục; `/encript.html` 404; `/is_running` thiếu `pid`, `/deviceinfo` thiếu khoá | `iOS/*.lproj`, `iOS/Localization.swift`, `iOS/WebConsolePage.swift`, `iOS/WebControl.swift` | 🟡 | PC: L10N CHECK OK 11 ngôn ngữ, WEBSERVER OK, CONSOLE OK. Web Control vẫn chỉ Việt/Anh |
| 41-33 | CHƯA LÀM so với bản gốc mới: `cv.xfeatures2d.surf` (bằng sáng chế, chờ chủ dự án), `showUI`, `canvas` trong jscore, phần còn lại của `yolo_coreml` và `yolo_profile_runtime` | — | ⏳ | phần lớn danh sách cũ đã làm ở 43-02…43-07; chi tiết trong `docs/ORIGINAL-20261225.md` |
| 41-34 | Sự cố đêm 25→26/12: PC khởi động lại, thư mục tạm bị xoá, mất phần chưa commit của các nhánh việc; làm lại từ bản ghi. Bộ kiểm sau khi gộp bắt được: `msgsnd` của luaposix đọc quá bộ đệm (ASan), hàm ngôn ngữ thiếu pool, 2 bài kiểm cũ ghi hành vi cũ | `third_party/luaposix/ext/posix/sys/msg.c`, `iOS/HostPool.h`, `tests/dataapi.c`, `tests/luadebug.c` | ✅ | nhánh việc nay nằm ở chỗ không bị xoá, commit 15 phút/lần |
| 41-35 | Thử 0.41 trên hai máy (build đầu) thấy 3 chỗ lệch bản gốc mới: `app('bid').__pid__meta` luôn 0 (gốc: pid lúc tạo); `app.local_network_permissions` trả bảng cho app chưa hỏi quyền (gốc: nil); `sys.xtversion()` còn chuỗi của bản gốc cũ | `Lua/compat/net_appobj.lua`, `system_net.lua`, `system.lua` | ✅ | so trực tiếp bằng `orig2.sh`/`mine2.sh`; build lại một lần |
| 41-36 | Bằng chứng thử máy 0.41: máy không jailbreak 11 nhóm 0 lỗi (445 PASS); máy jailbreak 2 lỗi cũ của bài thử trên RootHide (thư mục thử rỗng, có từ 0.39); soát tên: khớp 3310 / thiếu 147 / lệch 0 (0.40: 3070 / 387 / 0); tải chậm 3 145 728 byte đủ; `/is_running` pid = `unix.getpid()`; `ui_element.snapshot` 0,09 s | — | ✅ | CHƯA thử trên máy: lịch hẹn (41-17), script khởi động, phím âm lượng từ web, dịch vụ `ui_elerthelper` bấm cảnh báo thật, `sys.respring`, giao diện 8 ngôn ngữ mới, bàn phím/cuộn chuột trang màn hình |
| 41-37 | Phát hành 0.41 (build 40) sáng 26/12, dựng từ `95ce07d` (lần dựng thứ hai: lần đầu `3cc58cb` dùng để thử máy, tìm ra 41-35). PC: 86/86 + WEBKIT OK + CONSOLE OK trên `95ce07d`; hai máy: 11 nhóm, máy không jailbreak 0 lỗi; bản tải công khai trùng sha256 | — | ✅ | còn lệch bản gốc đã biết: câu lỗi của `yolo_*`/`paddleocr_*` không có tiền tố tệp; `simulated_location` chờ entitlement |
| 42-01 | Chủ dự án duyệt thêm quyền `com.apple.locationd.simulation` vào `Entitlements.plist` (26/12). Phát hành 0.42 (build 41) dựng từ `a2829b5`; gói có 385 quyền. Trên hai máy thử `simulated_location.set/append/reset` trả `true` như bản gốc mới nhất (0.41 trả `nil` + câu báo thiếu quyền); các câu trả lời khác của `v1.lua` không đổi so với 0.41 | `Entitlements.plist`, `docs/ENTITLEMENT-MATRIX.md`, `docs/apple-submission/` | ✅ | đã xác nhận vị trí máy đổi thật trên cả hai máy thử (bật tạm Dịch vụ định vị, đọc bằng `CLLocationManager`: trước `set` là vị trí thật, sau `set` đúng điểm giả 3/3 lần đọc, sau `reset` về vị trí thật 3/3; cách đọc được đối chứng bằng `set` của bản gốc; xong trả Dịch vụ định vị về tắt); chưa thử `new`/`append_route`/`playback` theo tuyến; chỉ đổi tệp quyền nên không chạy lại hồi quy đầy đủ (kiểm nhanh PC đạt) |
| 43-01 | Máy cài cả hai app: bản gốc sập lúc 08:19 ngày 26/12 thì không lên lại được, nhật ký của nó báo không mở được cổng UDP 46953 cho tới 11:24:10, đúng lúc XtouchPR bị gỡ. Nguyên nhân theo code: cổng tìm thiết bị của mình bận thì thử lại mãi, nên chiếm cổng ngay khi bản gốc khởi động lại. Nay máy có cài bản gốc thì không mở cổng này | `iOS/NetServices.swift`, `iOS/SystemControl.c` | ✅ | đã qua kiểm PC; chưa dựng, chưa thử trên máy. Khi cài cả hai app, tìm thiết bị trong mạng chỉ thấy bản gốc (cổng 46952), máy của mình phải thêm bằng tay; thử trên máy có cả hai app: bản gốc trả lời ở cổng này, kể cả khi app đã đóng |
| 43-02 | `image.cv` thêm orb, brisk, sift, akaze, flann, cascade, hog, aruco, LSD, grab_cut, nhóm `video` và `videoio` (MJPG, H.264); `cv._VERSION` 1.5.0 | `Lua/compat/image_cv_*`, `iOS/VideoHost.swift` | ✅ | PC: so với OpenCV 3.4.20 và với câu trả lời của bản gốc; H.264 chỉ thử được trên máy; chờ thử bản dựng; thử hai máy; brisk, sift, đoạn thẳng, mog2, knn trùng số với bản gốc trên cùng máy; ghi MJPG và H.264 đạt |
| 43-03 | ncnn chạy mô hình thật (ncnn 20260526 kèm trong repo, đích `MocNcnn`), `yolo_ncnn`, `paddleocr_ncnn`, một phần `yolo_coreml` và `yolo_profile_runtime` | `third_party/ncnn`, `Lua/compat/image_ncnn.*` | ✅ | chưa dựng bằng Xcode lần nào; đợt hỏi bản gốc về ncnn chưa xong; mô hình thử của tests/ncnn (net và yolo) đúng số trên máy không jailbreak |
| 43-04 | `jscore`: môi trường kiểu Node, mạng, crypto, zlib, child_process, module `xxt:*` | `Lua/compat/jsnode/*`, `Lua/compat/ffi_js*.c` | ✅ | PC: so với Node 20.18.1; phần mạng mới khớp tên với bản gốc, hành vi chưa so; chưa chạy trên máy; 11 bài js trên máy không jailbreak; mạng thật trên cả hai máy; phần còn lại chỉ khác mã lỗi của iOS |
| 43-05 | Sửa theo hơn 800 câu hỏi bản gốc ngày 26/12: tuỳ chọn và câu lỗi `image.cv`, dispatch source, `set_config`, `inspect`, Buffer, fs, events, path, assert, timer | `Lua/compat/image_cv_*`, `Lua/compat/jsnode/*`, `iOS` | ✅ | hơn 930 câu hỏi. Vòng đầu 734 câu so được trên PC, 531 giống hệt; 203 câu còn lại: 64 đã sửa, 56 cố ý giữ khác, 73 PC không thể hiện được, 10 còn mở (5 thiếu module, 1 cờ `__xxt_has_*`, 4 khung cuối của bộ trừ nền). Đổi hành vi: `msleep` của JavaScript trả promise; hồi quy PC và thử hai máy |
| 43-06 | Hệ thống: `ui_element.observe` thật, dispatch source 7 phương thức, `CPDMsgCenter`, đường ghi `set_config` | `Lua/compat/ffi_apple.c`, `iOS` | 🟡 | chỉ dựng cho iOS nên PC không chạy được phần gốc; chờ `tests/device/sysmisc_check.lua`. `set_config` ghi thật chưa chạy trên máy nào; observe, dispatch source, CPDMsgCenter đạt trên hai máy; chưa thử ghi set_config (đổi mạng của máy) |
| 43-07 | Web Control: 11 ngôn ngữ, chuột cứng, xoay 90°, kích hoạt từ trình duyệt | `iOS/WebLang.swift`, `WebMouse.swift`, `WebActivation.swift`, `WebConsolePage.swift` | 🟡 | PC: WEBSERVER, WEBKIT, CONSOLE, WEB L10N đạt; chờ thử trên máy (hướng chuột khi xoay, kích hoạt khi app đóng); trang, ngôn ngữ, chạm đạt trên hai máy; chưa thử trên máy: chuột cứng và kích hoạt từ trình duyệt |
| 43-08 | Bài thử web server hỏng 1/40 đến 9/150 lần khi máy tải nặng: hỏi cổng của trang script trước khi cổng cũ kịp đóng (lỗi bài thử) | `tests/webserver/main.swift` | ✅ | 150/150 dưới cùng mức tải |
| 43-09 | Web Control, trang Màn hình: chạm đúng lúc trang đang đổi sang hình mới thì cú chạm bị bỏ, không báo gì (trình duyệt trả cỡ hình bằng 0 trong khoảnh khắc đó). Nay dùng cỡ của hình vừa hiện | `iOS/WebConsolePage.swift` (`live`) | ✅ | PC: bài “a touch between two pictures” trang cũ hỏng 6/6 vòng, trang mới đạt 5/5; chờ thử trên máy; thử trên hai máy: 40 lần chạm liên tục lúc hình đang đổi, đủ 80/80 yêu cầu |
| 43-10 | Bài thử trang web thỉnh thoảng hỏng khi máy tải nặng: trình duyệt thử (WebKitGTK) tự sập, và có lần mở trang mất 6 giây trong khi bài chỉ chờ 6 giây (lỗi bài thử) | `tests/webpage/console.py` | ✅ | sập thì mở lại trang một lần, có đếm và in ra, quá 2 lần là hỏng; hai phần chạy song song; trang lấy màu chờ có ảnh, trang nhật ký phát từng luồng; 6/6 lượt đạt khi máy tải nặng |
| 43-11 | JavaScript: `https`, `fetch` tới địa chỉ https, `wss`, `tls` hỏng hoàn toàn trên iOS 15 (“invalid group specifier name”): một biểu thức chính quy dùng cú pháp chỉ có từ iOS 16.4, trình trên PC mới hơn nên không báo | `Lua/compat/jsnode/tls.js`, `tests/gen_js_embed.py` | ✅ | thử trên máy không jailbreak bằng bản vá nạp tạm: fetch, POST, https.get, wss, XHR đạt; chứng chỉ hết hạn, tự ký, gốc lạ bị từ chối; bước nhúng nay từ chối cú pháp đó; thử lại bằng bản phát hành trên cả hai máy |
| 43-12 | `app.pop_banner` sau khi cài sạch: iOS vẫn hỏi quyền và lệnh chờ 60 giây rồi báo lỗi; hộp hỏi còn che màn hình làm các lệnh khác hỏng theo. 39-15 chỉ xử lý được máy đã từng có mục thông báo của app | `iOS/CompatSystem.swift` (`allowOwnNotifications`), `iOS/Moc.swift` | 🟡 | thử trên máy bằng Lua: xin quyền dạng tạm 55 ms không hỏi, sau đó lệnh chạy 172 ms; lệnh đạt trên hai máy; chưa thử bản phát hành sau khi gỡ sạch rồi cài lại (mất dữ liệu app) |
| 43-13 | JavaScript `child_process` tìm shell của jailbreak như `os.execute`. Máy không có shell, hoặc jailbreak ẩn shell với ứng dụng: báo lỗi, bản gốc trên máy không jailbreak cũng vậy | `Lua/compat/std_proc.c`, `Lua/compat/ffi_jsmore.c` | 🟡 | cả hai máy thử đều không có shell mà ứng dụng thấy được, nên chưa thử được phần tìm thấy |
| 43-14 | Số của `brisk`, `sift`, đoạn thẳng, `mog2`, `knn` trên máy khác số trong bài thử PC: do thư viện toán của PC. Hỏi bản gốc trên cùng máy: trùng từng số | — | ✅ | không sửa code; đừng “sửa” theo số của PC |
| 43-15 | Bài thử trên máy sai mong đợi: chờ về màn hình chính quá ngắn, đòi `observe` báo khi có toast (bản gốc cũng không báo), ngưỡng vuốt khi máy bận, số mục menu web | `tests/device/*` | ✅ | — |
| 43-16 | `device.front_orien`, `is_orien_locked`, khoá xoay, `sys.dismiss_alerts` và việc giữ màn hình sáng bị từ chối mãi sau khi SpringBoard trả lời chậm quá 1 giây một lần. Dịch vụ nền sống nhiều ngày nên lỗi thành vĩnh viễn | `iOS/CompatSystem.c` (`ax_rest`) | 🟡 | máy jailbreak sau gần một giờ chạy script: gọi thẳng SpringBoard 0–6 ms, lệnh của ta vẫn từ chối; nay chỉ nghỉ 5 giây rồi hỏi lại; bốn lệnh đạt lại trên máy jailbreak với bản phát hành; chưa gặp lại lúc SpringBoard chậm để thấy nó tự hồi phục |
| 43-17 | Bài thử `root` trên máy jailbreak trượt “list it”, “works on” từ 0.41: jailbreak ẩn `/var/root` nên bài tự tạo một thư mục, còn rỗng, rồi đòi danh sách không rỗng (lỗi bài thử) | `tests/device/root_check.lua` | ✅ | thử lại trên máy |
| 43-18 | Bài thử `jsnet_net` “net connect refused” hỏng thỉnh thoảng: trên Linux socket còn nhận kết nối sau khi đóng vì luồng khác đang đợi nó. iPhone không bị: 6.437 lần trên hai máy không sai lần nào | `Lua/compat/ffi_jsnet.c` (chỉ dịch cho Linux) | ✅ | trước 7% lần hỏng, sau 1,36 triệu lần không hỏng |
| 41-06 | Respring khi script đang chạy mãi không dừng: dịch vụ không dựng lại kết nối (đọc code, chưa thử được vì không được respring máy thử) | — | ⏳ | chưa đổi: sửa mà không thử được trên máy thì dễ sai hơn; thuộc nhóm T-01 |
| 40-07 | `sys.input_text` rớt chữ: Cmd+V được bấm khoảng 15 ms sau khi đặt bộ nhớ tạm, ứng dụng phía trước chưa nhận được chữ mới nên dán ra rỗng (hộp thoại hệ thống: 13 trên 36 lần; ô tìm kiếm của Cài đặt: 3 trên 30; bản gốc 0 trên 30). Đây là nguyên nhân bài kiểm “ô nhập của trang web” trượt thỉnh thoảng | 0.44 | 🟡 | theo nhịp đo được của bản gốc: chờ 300 ms trước Cmd+V, 300 ms sau, thêm 400 ms trước Enter. Nhịp mới thử bằng lệnh rời trên hai iPhone: 0 trên 144 lần rớt; chờ bản 0.44 để thử chính lệnh |
| 44-01 | Web, “Bàn phím máy tính”: chữ gõ trong lúc máy còn đang nhập cụm trước bị từ chối (“đang chạy script”) và mất; Enter có thể tới trước chữ | 0.44 | 🟡 | `iOS/WebConsolePage.swift`: chờ cụm trước xong, gộp chữ gõ trong lúc chờ, giữ đúng thứ tự phím |
| 44-02 | `jscore` WebSocket: bản gốc đưa thẳng chuỗi/Buffer vào `onmessage`, thẳng mã số vào `onclose`; bản mình đưa đối tượng sự kiện, tin chữ là Buffer | 0.44 | 🟡 | `Lua/compat/jsnode/jsnet_ws.js`; `ev.data`, `ev.code` vẫn dùng được trong lúc hàm chạy |
| 44-03 | `jscore` `dns.lookup('localhost')` ra `::1`, bản gốc ra `127.0.0.1` | 0.44 | 🟡 | `Lua/compat/jsnode/dns.js` |
| 44-04 | `jscore` luồng `zlib` chỉ trả dữ liệu lúc kết thúc, `flush()` không ra gì | 0.44 | 🟡 | `ffi_jsmore.c` `z_new/z_step/z_params`, `zlib.js`; từng byte và từng đoạn giống bản gốc |
| 44-05 | `yolo_ncnn` với mô hình `pose`/`seg` đọc nhầm điểm khớp và hệ số mặt nạ thành lớp; cỡ ảnh mặc định của `obb`, `classify` sai nên khung lệch | 0.44 | 🟡 | `Lua/compat/image_yolo.lua`, `image_yolo_backends.lua`; số trong bài kiểm là câu trả lời của bản gốc |
| 44-06 | `paddleocr_ncnn.new` báo lỗi khi thiếu `dict_path` hoặc dùng `rec_bin_path` (bản gốc mở được) | 0.44 | 🟡 | từ điển PP-OCRv5 nhúng sẵn, `third_party/paddleocr` |
| 44-07 | Bài kiểm `jsnet_http` “http raw request texts” trượt khi máy bận: máy chủ giả trả lời trước khi nhận đủ yêu cầu | 0.44 | ✅ | chỉ sửa bài kiểm |
| 44-08 | Bài kiểm `jsmore_node` thỉnh thoảng trượt: khoá mới mỗi lượt, một mật khẩu sai có 1/256 khả năng qua được bước kiểm phần đệm | 0.44 | ✅ | chỉ sửa bài kiểm |
| 40-08 | Cuộn danh sách: còn 2–3 khung trễ ở lần vuốt đầu, mức sàn khi không có menu nào là 1–2 | — | 🟡 | bước tiếp có thể làm: một `UIContextMenuInteraction` chung cho cả danh sách thay vì mỗi dòng một cái; cần bản đo `T/probe` để chứng minh, chưa build |
| 40-10 | Tệp do script tạo: bản gốc ghi chủ là root (0/501), XtouchPR ghi mobile (501/501) | — | ⏳ | khác biệt có từ trước, chưa đổi; tệp của mobile dễ mở hơn |
| T-01 | Respring, tắt mở nguồn, iPad, chữ cỡ lớn, `device.turn_off_vpn`, `app.install` | — | ⏳ | chưa thử |
| X-01 | Mã hoá `.xxt`, `app.inject`, `app.mem_*`, `app.set_tcc`, `alerthelper`, chặn hộp thoại iOS 12 | — | ⛔ | lý do ở `docs/GAP-AUDIT.md` |

## 2. Đã xong gần đây

| Mã | Việc | Bản | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| 40-09 | Vuốt trái một dòng để hiện “Xóa” | 0.40 | ✅ | hiện đúng và giữ nguyên sau khi nhả tay (máy không jailbreak); lần trước không hiện là do cú vuốt của script quá ngắn |
| 40-11 | Các mục của menu nhấn-giữ mới: Chi tiết, Đổi tên, Chia sẻ, Xóa (có hỏi lại) | 0.40 | ✅ | bấm từng mục trên tệp thử ở máy không jailbreak; tệp bị xoá đúng, danh sách cập nhật |
| 40-12 | Trang “Quyền và chủ sở hữu”: nút “Áp dụng” | 0.40 | ✅ | bật hai quyền, bấm Áp dụng → `rwxrw-r--`, hiện “Đã đổi.” (trước đây chưa từng bấm) |
| 40-13 | CPU lúc rảnh và bộ nhớ của tiến trình nền so với bản gốc | 0.40 | ✅ | rảnh: 0,01–0,02 % CPU, <1 lần đánh thức/giây (gốc tương đương); đang chạy script ngủ: 1,1 % (gốc 3,6 %); bộ nhớ tổng ~147 MB (gốc ~136 MB) |
| 40-14 | Danh sách tệp không tự cập nhật khi script tạo/xoá tệp lúc đang mở | — | ✅ | bản gốc cũng vậy (8 giây không đổi ở cả hai); kéo xuống để làm mới |
| 40-01 | Vuốt danh sách tệp bị khựng | 0.40 | ✅ | nguyên nhân: SwiftUI dựng cả menu nhấn-giữ cho từng dòng mới hiện (~30 ms/dòng trên iPhone 6s). Menu nay dựng khi nhấn giữ (`iOS/LazyMenu.swift`). Đếm khung trễ lần vuốt đầu, máy jailbreak: trước 6 khung ~50 ms; sau 2–3 khung 36–48 ms (3 lượt); không có menu 1–2. Menu đủ mục trên cả hai máy; nhấn giữ rồi kéo cho kết quả như 0.39 |
| 40-02 | `require('no_os_execute')` đủ 12 tên như bản gốc 0.4.3 | 0.40 | ✅ | bốn bộ thử chạy ở cả hai engine trên máy jailbreak: khác nhau chỉ ở chủ tệp mới tạo (40-10) và chép thư mục vào chính nó (cố ý không lồng vô hạn) |
| 40-03 | `require('dm')._VERSION` | 0.40 | ✅ | `0.1.2` trên cả hai máy |
| 40-04 | `sys.chmod/lchmod/chown/lchown/lchmod_r/lchown_r/lchownmod_r` nhận tham số thiếu hoặc sai như bản gốc | 0.40 | ✅ | 54 dòng thử + 11 dòng bổ sung: trùng bản gốc từng dòng trên cả hai máy; `tests/compat/observed_rights.lua` |
| 40-05 | Soát tên lệnh so với bản gốc mới nhất (build 20261225) và 117 mô-đun trong máy bản gốc | 0.40 | ✅ | ngoài 40-02 và 40-03 không còn tên nào thiếu; máy thử đang chạy bản gốc 20260402 nên hành vi các lệnh mới hơn chưa so được |
| 40-06 | Bài kiểm `api` trên máy: in kết quả ra để đếm được; `app.close`, `app.quit` không trả gì (như bản gốc) | 0.40 | ✅ | 43/43 trên cả hai máy; trước đây bộ đếm luôn hiện 0 và 3 mục báo lỗi do kỳ vọng cũ |
| 39-01 | Ghi thao tác chạm thành script | 0.39 | ✅ | từ web và menu phím âm lượng, dừng bằng phím, lưu, phát lại |
| 39-02 | Thư mục gốc `/`, quyền và chủ sở hữu tệp | 0.39 | ✅ | liệt kê `/`, trang chi tiết và trang quyền hiện đúng; chưa bấm “Áp dụng” trên tệp hệ thống |
| 39-04 | Kiểm tra cập nhật | 0.39 | ✅ | báo đúng “đang dùng bản mới nhất” |
| 39-05 | Giữ màn hình sáng khi ứng dụng đóng | 0.39 | ✅ | tự khoá 30 giây, 70 giây không khoá |
| 39-06 | Tự chạy lại script khi dịch vụ hỏng | 0.39 | ✅ | tắt ngang, 7 giây sau script chạy lại |
| 39-07 | `sys.task`: `getpid`, `set_args`, `set_exe_path` | 0.39 | ✅ | đủ 35 phương thức như bản gốc |
| 39-09 | `unix` là lunix thật, 548 tên | 0.39 | ✅ | opendir, open/write/stat, regex, getaddrinfo, socketpair trên máy |
| 39-10 | `openssl` là lua-openssl 0.11.0 trên OpenSSL 1.1.1w, 191 hàm | 0.39 | ✅ | sha256, AES, RSA, EC, bio trên máy; bản dựng nặng thêm 1,1 MB |
| 39-12 | Soát lỗi mã 0.38 và 0.39: 7 lỗi | 0.39 | 🟡 | sửa theo đọc mã, có bài kiểm PC |
| 39-13 | Rà lệnh theo tài liệu gốc: `forget_wifi`, `user_tracking`, bảng phương thức `sys.task` | 0.39 | 🟡 | `:step_len()` thiếu tham số giữ là lỗi, đúng như bản gốc trả lời |
| 39-14 | `device.mute_on` hỏng ở lần gọi đầu sau khi cài | 0.39 | ✅ | bài `system` 57/57 trên cả hai máy |
| 39-15 | Tự cho phép thông báo, `app.pop_banner` không còn hộp hỏi | 0.39 | ✅ | máy không jailbreak: đặt quyền về “từ chối”, đóng ứng dụng, gọi lệnh → banner hiện, iOS không hỏi, quyền về “cho phép” |
| 39-17 | Rời XtouchPR và quay lại dựng lại cả giao diện: 0,64 giây CPU lúc rời, 0,73 giây lúc quay lại; ứng dụng do script mở lên trước chậm 1,5 giây | 0.39 | ✅ | iPhone 6s sau khi sửa: 0,24 và 0,25 giây; mở Cài đặt từ XtouchPR 0,28 giây (bản gốc 0,22) |
| 39-18 | Bài đo “máy chủ web nghỉ khi không ai hỏi” trượt 2/4 lần chạy đủ | 0.39 | ✅ | không phải lỗi ứng dụng: libdispatch bản Linux tự thức mỗi giây (`_dispatch_workq_monitor_pools`), iOS không có; bài đo nay trừ nhịp đó và đo 10 giây |
| 39-20 | `app.quit` với chính id của XtouchPR không đóng ứng dụng (bản gốc thì đóng) | — | ⛔ | chủ dự án quyết định 2026-12-25: giữ nguyên `app.quit`, đóng ứng dụng bằng `app.close` — lệnh này chạy giống bản gốc (so trên máy jailbreak) |
| 39-16 | Mục kiểm “a field of the page asks for text” trượt ở lần chạy đầu sau khi cài | 0.39 | ✅ | không phải lỗi lệnh: hộp nhập lần đầu sau khi cài hiện sau 1,4 giây (bình thường 0,7), bài kiểm gõ chữ quá sớm; nay chờ tới khi hộp hiện xong |
| 39-21 | `engine_check` trượt 3 mục trên cả hai máy | 0.39 | ✅ | engine đúng, bài kiểm giả định sai (bộ dọn rác theo thế hệ, `file.list(…, true)` trả cả thư mục như bản gốc, `set_brightness` không trả giá trị); máy không jailbreak 17/17 |
| 39-22 | Script tự kill: số tiến trình viết dạng chữ làm chết cả dịch vụ nền (tự hồi sau 2 giây); `kill -9 <số>` trong shell dựng sẵn không dừng script | 0.39 | ✅ | cả hai máy: script dừng, số tiến trình của dịch vụ giữ nguyên; `kill -9 $$` chỉ dừng shell |
| NJ-01 | Máy **không jailbreak** (iPhone 6s, iOS 15.8.5, TrollStore): chạy nền khi đóng ứng dụng | 0.39 | ✅ | web sống, script chạy quyền root, tắt ngang dựng lại 1,2 giây, khoá màn hình 2 phút 1.980 lần hỏi không mất; root 91/91 |
| 38-01 | Script, web, lịch, phím âm lượng chạy trong tiến trình nền; vuốt đóng ứng dụng không dừng gì | 0.38 | ✅ | 14 bài kiểm trên máy khi ứng dụng đóng; `docs/SERVICE.md` |
| 38-02 | Tiến trình nền hỏng thì tự dựng lại | 0.38 | ✅ | 1,5 giây sau khi bị tắt ngang |
| 38-03 | Lịch chạy đúng giờ khi ứng dụng đóng | 0.38 | ✅ | mỗi phút một lần, 3 lần liền |
| 38-04 | Web trả lời khi khoá màn hình | 0.38 | ✅ | 2.586 lần hỏi trong 150 giây, không mất lần nào |
| 38-05 | Cập nhật bản mới không cần mở ứng dụng | 0.38 | ✅ | web gián đoạn vài giây |
| 38-06 | `app.front_bid` sai trong script nền | 0.38 | ✅ | |
| 38-07 | `device.mute_on`, `device.set_volume`, `device.volume` ngoài ứng dụng | 0.38 | ✅ | |
| 38-08 | Ô nhập chữ của script khi ứng dụng đóng | 0.38 | ✅ | hộp hỏi hiện sau khoảng 1,3 giây |
| 38-09 | Máy khách chờ đóng kết nối mất 2 giây mỗi lệnh | 0.38 | ✅ | còn 0,1 giây |
| 37-01 | Web điều khiển gọn lại trong một khung, các lỗi ghi đè tệp | 0.37 | ✅ | 25 bước dùng thật trên máy |

## 3. Lịch sử theo bản

Phần này do `python3 scripts/fixlog.py` tạo từ `CHANGELOG.md`.

<!-- lich su: bat dau -->
| Bản | Ngày | Số mục | Nội dung chính | Commit |
|---|---|---:|---|---|
| 0.43 | 2026-12-26 | 22 | Thêm (image.cv, theo bản gốc 1.3.8-20261225); Thêm (chạy mô hình); Thêm (JavaScript trong `jscore`); Thêm (hệ thống); Thêm (Web Control); Sửa | 238305b |
| 0.42 | 2026-12-26 | 1 | Thêm | a2829b5 |
| 0.41 | 2026-12-25 | 41 | Thêm (Web Control, so với bản gốc 1.3.8-20261225); Sửa; Theo bản gốc mới nhất (1.3.8-20261225); Công cụ đo |  |
| 0.40 | 2026-12-25 | 5 | Sửa; Thêm những gì bản gốc có mà XtouchPR còn thiếu |  |
| 0.39 | 2026-12-25 | 19 | Thêm những gì bản gốc có mà XtouchPR còn thiếu; Sửa | f536d37 |
| 0.38 | 2026-12-25 | 12 | Chạy nền thật như bản gốc |  |
| 0.37 | 2026-12-25 | 14 | Web điều khiển: gọn và dễ dùng hơn; Sửa lỗi của web điều khiển | aa757d2 |
| 0.36 | 2026-12-25 | 2 | Thêm | 678d87a |
| 0.35 | 2026-12-25 | 8 | Sửa lỗi | d3af931 |
| 0.34 | 2026-12-25 | 2 | Sửa lỗi; Nhanh hơn | 7d04b11 |
| 0.33 | 2026-12-25 | 2 | Thêm | 05f64ea |
| 0.32 | 2026-12-25 | 7 | Sửa lỗi; Khớp bản gốc; Nhanh hơn | b28251a |
| 0.31 | 2026-12-25 | 6 | Sửa sau khi chạy thử và đọc lại mã | d89a7ab |
| 0.30 | 2026-12-25 | 9 | Mạng (so từng byte gửi đi); Script và hộp thoại | 2269616 |
| 0.29 | 2026-12-25 | 26 | Chạy và dừng script; Màn hình, ảnh, màu; Chạm và phím (so từng sự kiện); Mô hình; Tệp và hệ thống (so cả những gì còn lại trên đĩa); Điều khiển từ xa; Trình soạn thảo và nhật ký | c69debd |
| 0.28 | 2026-12-24 | 2 | Khớp bản gốc | c26bcc9 |
| 0.27 | 2026-12-24 | 11 | Khớp bản gốc (ghi lại từng sự kiện chạm trên iPhone với cả hai bản); Cải thiện | 8deec97 |
| 0.26 | 2026-12-24 | 1 | Thêm | 3844bbd |
| 0.25 | 2026-12-24 | 5 | Khớp bản gốc; Sửa lỗi | 12080b2 |
| 0.24 | 2026-12-24 | 4 | Thêm; Khớp bản gốc | 089787a |
| 0.23 | 2026-12-24 | 8 | Khớp bản gốc; Nhanh hơn | 30878e4 |
| 0.22 | 2026-12-24 | 3 |  | 27da04e |
| 0.21 | 2026-12-24 | 4 |  | bf0d74d |
| 0.20 | 2026-12-24 | 10 | Sửa lỗi nghiêm trọng; Khớp bản gốc | 82a4e45 |
| 0.19 | 2026-12-24 | 1 |  | cbf321f |
| 0.18 | 2026-12-24 | 2 |  | faf46a6 |
| 0.17 | 2026-12-24 | 7 |  | 17d37c4 |
| 0.16 | 2026-12-24 | 1 |  | d3efcb2 |
| 0.15 | 2026-12-24 | 5 |  | a40934f |
| 0.14 | 2026-12-23 | 3 |  | 0cfdbb4 |
| 0.13 | 2026-12-23 | 5 |  | 322441e |
| 0.12 | 2026-12-23 | 11 |  | 2c7dfca |
| 0.11 | 2026-12-23 | 6 |  | 46cae66 |
| 0.10 | 2026-12-23 | 13 |  | d91b692 |
| 0.9 | 2026-12-23 | 21 |  | ebb16cd |
| 0.8 | 2026-12-23 | 7 |  | 38b42f3 |
| 0.7 | 2026-12-23 | 8 | Mới; Đổi hành vi theo kết quả đo ở bản gốc; Nhanh hơn | 197f8af |
<!-- lich su: het -->
