# XPP / XUI / Snippet — bảng đối chiếu với tài liệu công khai

Nguồn (đọc 2026-12-22, chỉ đọc giao diện, mã XtouchPR tự viết):
<https://xxtouch.app/docs/XPP/>, <https://xxtouch.app/docs/XUI/>, <https://xxtouch.app/docs/XUI/Snippet/>,
<https://xxtouch.app/docs/handbook/xpp/>, <https://xxtouch.app/docs/handbook/xui/>; hành vi máy chủ web:
`open-http-router.lua` trong gói gốc (đọc tĩnh).

Trạng thái dùng trong bảng:

| Ký hiệu | Nghĩa |
|---|---|
| **XONG** | có mã, có test chạy thật trên Linux |
| **XONG (UI)** | có mã và đã kiểm kiểu bằng SDK giả; phần nhìn/chạm **chưa** chạy trên Xcode hay thiết bị |
| **GIỚI HẠN** | iOS không cho; trả lỗi rõ ràng |
| **UNVERIFIED** | tài liệu không nói hoặc tự mâu thuẫn; cột ghi chú nêu cách XtouchPR chọn |

Mã: `Lua/xui/xui.lua` (hai module + bộ dựng), `iOS/AutoBridge.c` (nạp, khoá, `moc_xui_document`, `moc_snippet_*`),
`iOS/XuiModel.swift`, `iOS/XppPackage.swift`, `iOS/SnippetSpec.swift` (phần thuần), `iOS/XuiForm.swift`, `iOS/SnippetView.swift` (màn hình).
Test: `tests/xuiapi.c`, `tests/xui/`, `tests/scriptpackage/`, `tests/typecheck/`.

## 1. Module `xpp`

| Hàm | Tham số | Trả về | Lỗi | Trạng thái |
|---|---|---|---|---|
| `xpp.info()` | — | bảng nội dung `Info.lua`; `{}` khi không ở trong gói | — | **XONG** (trả bản sao: sửa bảng không ảnh hưởng lần gọi sau) |
| `xpp.bundle_path()` | — | chuỗi đường dẫn gói; ngoài gói: đường dẫn script đang chạy | — | **XONG**; `""` khi chạy đoạn mã không có tệp (Web Control `/spawn`) — UNVERIFIED |
| `xpp.resource_path(name)` | `name`: chuỗi, tương đối gói | đường dẫn đầy đủ, hoặc `nil` | thiếu/không phải chuỗi → ném lỗi | **XONG**; thứ tự tìm theo quy ước Apple: gốc gói → `<ngôn ngữ>.lproj` theo ưu tiên của máy → `en.lproj` → `Base.lproj`. `..`, đường dẫn tuyệt đối → `nil` |

```lua
-- main.lua trong gói Demo.xpp
local i = xpp.info()
sys.log(i.BundleDisplayName .. " " .. i.BundleVersion)
local img = image.load_file(xpp.resource_path("res/nut.png"))
```

Khi chạy gói, thư mục làm việc là thư mục gói (đường dẫn tương đối trong script trỏ vào gói) và `package.path` có thêm
`<gói>/?.lua`, `<gói>/?/init.lua`. Cả hai được trả lại khi script kết thúc.

## 2. Module `xui`

| Hàm | Tham số | Trả về | Trạng thái |
|---|---|---|---|
| `xui.show(file)` | tệp `.xui` trong gói | không | **XONG (UI)** — không chặn script; ngoài gói → báo lỗi trong ứng dụng |
| `xui.dismiss()` | — | không | **XONG (UI)** |
| `xui.reload()` | — | không | **XONG (UI)** — dựng lại mọi trang đang mở |
| `xui.setup(file)` | tệp `.xui` | không | **XONG** — điền `value`/`default` còn thiếu, sửa giá trị sai kiểu; không có giá trị hợp lệ → bỏ khoá (UNVERIFIED) |
| `xui.get(defaults, key)` | chuỗi, chuỗi khác rỗng | giá trị hoặc `nil` | **XONG** |
| `xui.set(defaults, key, value)` | giá trị lưu được vào plist | `boolean` | **XONG**; `nil` = xoá khoá (UNVERIFIED) |
| `xui.read(defaults)` | chuỗi | bảng, `{}` khi chưa có | **XONG** |
| `xui.write(defaults, table)` | bảng khoá chuỗi | `boolean` | **XONG**; thay **toàn bộ** phân vùng ("覆盖写入"), khoá vắng mặt bị bỏ, như bản gốc (2026-12-26) |
| `xui.clear(defaults)` | chuỗi | `boolean`; `false` thường là chưa tồn tại | **XONG** |

Sai kiểu tham số → ném lỗi. Tên phân vùng rỗng, bắt đầu bằng `.`, chứa `/`, ký tự điều khiển hoặc dài hơn 200 byte →
`false`/`nil`/`{}` (chặn ghi ra ngoài `uicfg`). Kho: `uicfg/<defaults>.plist` trong thư mục chính, ghi nguyên tử, dùng chung khoá với
giao diện đang mở — script đổi thì giao diện cập nhật ngay và ngược lại.

```lua
xui.setup("main.xui")                       -- bảo đảm đủ giá trị mặc định
local lan = xui.get("com.demo.cfg", "lan")  -- số lần, đúng kiểu ô Stepper
xui.set("com.demo.cfg", "lan", lan + 1)
```

## 3. Gói XPP / XPA

| Mục | Tài liệu | XtouchPR | Trạng thái |
|---|---|---|---|
| `Info.lua` | tệp Lua trả bảng hằng | đọc với hàm thuần + `os.time/clock/date/difftime`, `device.type`, `screen.size`, `sys.version/xtversion`, `json.null` (như máy chủ web gốc) | **XONG** |
| `Executable` | `.lua` hoặc `.xxt` | `.lua` chạy; `.xxt` đã mã hoá → lỗi | **XONG** / GIỚI HẠN (mã hoá của bên thứ ba) |
| `MainInterfaceFile` | `.xui` hoặc `.xuic` | `.xui`; `.xuic` đã mã hoá → lỗi | **XONG (UI)** / GIỚI HẠN |
| Chạm vào gói | có giao diện → mở cấu hình; chỉ có Executable → chạy | như tài liệu; menu giữ: Chạy, Xem nội dung gói, Thông tin gói, Chọn làm script chạy | **XONG (UI)** |
| `MinimumSystemVersion` / `MaximumSystemVersion` | khoảng bao gồm hai đầu | kiểm khi chạy và khi mở cấu hình | **XONG** |
| `MinimumXXTVersion` | phiên bản XXTouch tối thiểu | so với mức tương thích `1.3.8` (không so với phiên bản XtouchPR) | **XONG** — UNVERIFIED về ý nghĩa với ứng dụng khác |
| `SupportedResolutions` | mảng `{width=, height=}` | so với `screen.size()`, chấp nhận cả khi xoay ngang | **XONG** |
| `SupportedDeviceTypes` | mảng, so với `device.type()`; dạng phần tử không nêu | khớp mã đầy đủ (`iPhone14,2`) hoặc họ máy (`iPhone`) | **XONG** — UNVERIFIED |
| `BundleIconFile`, `PackageControl` | hiện trong thuộc tính gói | màn "Thông tin gói" | **XONG (UI)** |
| `.xpa` | ZIP `Payload/<tên>.xpp` | cài vào thư mục đang xem; kiểm `Info.lua` trước khi thay; hỏng giữa chừng không mất gói cũ | **XONG**; nơi cài + trùng tên: tài liệu không nói → hỏi người dùng |
| `.tep`/`.tar` có `.config` `type:"xpp"` | (máy chủ web gốc) đổi thành `<tên>.xpp`, thêm `_config`/`_DEBUG`, tên thêm `-debug` | như gốc | **XONG** |
| `os.restart(path)` | không có trang tài liệu; máy chủ web gốc gọi `local ok, err = os.restart(path)` | `.lua` hoặc `.xpp`; không chạy được → `false, lỗi` | **XONG**; mọi lý do cùng một câu ``error in `os.restart`: `Script damaged`(đường dẫn)`` như bản gốc (2026-12-26) |

## 4. Tệp `.xui`

Chunk Lua trả một bảng. Hàm gọi được bên trong đúng danh sách tài liệu: `xpp`, `xui`, `string.compare_version`, `app.open_url`,
`screen.size`, `sys.version`, `sys.xtversion`, `device.type`, `device.name`, `plist.read/write`, `json.encode/decode/null` và thư viện
thuần của Lua. Không có `os`, `io`, `require`, `load`. Hạn 5 giây, 64 MiB. Lỗi hiện ngay trong trang.

Khoá gốc: `title`, `header`, `subheader`, `defaults`, `items`, `theme`, `stringsTable` — **XONG**. Chuỗi bản địa hoá:
`<ngôn ngữ>.lproj/<stringsTable>.strings` dạng văn bản (UTF-8 hoặc UTF-16, chú thích `/* */` và `//`, khoá không cần nháy) hoặc plist.
Mục hỏng bị bỏ qua, các mục sau vẫn đọc. `min`, `max`, `step`, `height` nhận `math.huge` (hiểu là 1e15); NaN báo lỗi.
Tệp của ô `Link` và `File` tìm như `xpp.resource_path`: bản chung trước, rồi `<ngôn ngữ>.lproj/`.

Cấu hình lưu ở `uicfg/<defaults>.plist` dạng XML; có ký tự XML không ghi được (ví dụ mã GS1) thì tệp đó chuyển sang plist nhị phân, `xui.*` đọc cả hai.

Theme: `style`, `backgroundImage`, mọi khoá màu ở trang Theme và bảng màu riêng của từng ô — **XONG (UI)**. Ô đè lên trang, trang con `.xui` thừa hưởng trang cha,
trang con khác (danh sách chọn, danh sách sửa được, ô nhiều dòng) dùng theme của ô. iOS 15: nền trang và màu thanh điều hướng đặt qua UIKit. UNVERIFIED vì tài liệu chỉ ghi tên màu:
`highlightedColor` (không có thì `selectedColor`) là nền dòng lúc đang nhấn; `selectedColor` còn là màu dấu chọn; `dangerColor`, `warningColor`, `successColor` là màu chữ báo khi kiểm nội dung nhập.
Dòng dẫn tới trang con giữ màu nhấn của hệ thống.

| Ô | Giá trị lưu | Trạng thái | Ghi chú |
|---|---|---|---|
| `Group` | — | **XONG (UI)** | tự thêm nhóm đầu khi thiếu, như tài liệu |
| `Link` | — | **XONG (UI)** | `.xui` → trang con; tệp trong gói → trình xem mặc định; http(s) → Safari trong ứng dụng |
| `Switch` | `trueValue`/`falseValue`; `negate` đảo trạng thái hiện | **XONG (UI)** | |
| `Button` | kết quả hành động vào `key` | **XONG (UI)** | `Reload` `LaunchScript` `OpenURL` `ScanQRCode` `SendMail` `Null` `RunCommand` (qua `os.execute` của engine, lưu mã thoát; có test với engine thật). Gốc của đường dẫn `LaunchScript`: UNVERIFIED → tìm trong gói, rồi `lua/scripts`, rồi Documents |
| `TextField` | chuỗi | **XONG (UI)** | có `prompt`/`message` → hộp nhập; `validationRegex` khớp ở bất kỳ vị trí nào — UNVERIFIED |
| `Textarea` | chuỗi | **XONG (UI)** | |
| `Radio` | giá trị đơn | **XONG (UI)** | tài liệu ghi cả giá trị đơn lẫn mảng — UNVERIFIED; mảng một phần tử vẫn đọc được. `value` của lựa chọn được phép là bảng (so theo nội dung) |
| `Checkbox`, `MultipleOption` | mảng theo thứ tự trong `options` | **XONG (UI)** | thứ tự: UNVERIFIED |
| `OrderedOption` | mảng theo thứ tự chọn, kéo để đổi | **XONG (UI)** | thứ tự: UNVERIFIED |
| `Segment`, `Option` | giá trị của lựa chọn | **XONG (UI)** | `shortTitle`, `icon`, `popoverMode`, `footerText` |
| `EditableList` | mảng chuỗi | **XONG (UI)** | `maxCount`, `validationRegex`, `itemFooterText` |
| `Slider`, `Stepper` | số | **XONG (UI)** | số nguyên khi giá trị nguyên — kiểu số UNVERIFIED |
| `DateTime` | dấu thời gian Unix, giây (chế độ `interval`), hoặc chuỗi theo `format` (TR35) | **XONG (UI)** | `interval` bỏ qua `format`, luôn lưu số giây. `minuteInterval` phải là ước của 60 (giới hạn UIKit) |
| `TitleValue` | kết quả `.snippet` | **XONG (UI)** | vuốt trái xoá giá trị đã lưu |
| `StaticText`, `Image`, `AnimatedImage`, `About` | — | **XONG (UI)** | ảnh http(s) theo ATS; `About` đọc cả `icon` và `imagePath` (tài liệu mâu thuẫn) |
| `File` | đường dẫn tuyệt đối | **XONG (UI)** | chỉ trong Documents; đường dẫn đổi khi iOS cấp lại container |
| ô khác | — | hiện dòng "không có trong tài liệu" | không bỏ im lặng |

## 5. `.snippet`

Khoá: `name`, `description`, `arguments`, `generator`, `output` — **XONG**. Kết quả là số được ghi đủ chữ số, là bảng thì ghi thành JSON. Ba nơi dùng: ô `TitleValue`; nút ★ của trình soạn mã
(tệp trong `snippets/`); chạm tệp trong `lua/scripts` khi có `output` (ghi kết quả cạnh nó).

| Bộ chọn | Truyền cho `generator` | Trạng thái |
|---|---|---|
| `pos` / `color` / `poscolor` / `poscolors` / `rect` | `{x,y}` / số RGB / `{x,y,rgb}` / mảng `{x,y,rgb}` / `{x1,y1,x2,y2}` | **XONG** (giá trị) · **XONG (UI)** (chấm trên ảnh từ thư viện hoặc Tệp) |
| `loc` | `{latitude=, longitude=}` | **XONG (UI)** — ghim trên bản đồ |
| `key` | tên phím | **XONG (UI)** |
| `app`, `apps` | Bundle ID / mảng có thứ tự | **XONG (UI)** — danh sách ứng dụng đã cài (`SystemControl.apps`), tìm theo tên/Bundle ID, nhập tay; không đọc được danh sách thì còn ứng dụng hệ thống |

`default` đặt ở gốc tệp (như ví dụ của tài liệu) áp cho bộ chọn đầu tiên — UNVERIFIED. Huỷ giữa chừng: không ghi gì — UNVERIFIED.

```lua
-- snippets/diem-mau.snippet
return {
  name = "Điểm màu",
  arguments = { { type = "poscolor", title = "Chọn điểm" } },
  generator = function(p) return ("screen.get_color(%d, %d) == 0x%06x"):format(p[1], p[2], p[3]) end,
}
```

## 6. Không làm

- `.xuic`, `.xxt`: định dạng mã hoá riêng của bản gốc.
- Trình đóng gói/mã hoá XPP của bản gốc. Tạo `.xpa` bằng cách nén thư mục `Payload` rồi đổi đuôi.
