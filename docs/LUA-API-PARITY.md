# LUA-API-PARITY — đối chiếu TỪNG API Lua (bản gốc vs XtouchPR)

> Ngày 2026-12-20. Mẫu số 176 API native gốc. Covered 78. Trạng thái: FULL / PARTIAL / MISSING / STUB /
> APPLE / PLATFORM-LIMIT / UNTESTED. **device-tested = 0.**

## 1. Bảng tóm tắt theo namespace
| Namespace | Gốc | XtouchPR khớp | Trạng thái tổng |
|---|--:|--:|---|
| json | 2 | 2 | FULL (test) |
| pasteboard | 2 | 2 | FULL (UNTESTED device) |
| plist | 2 | 2 | FULL (test) |
| image | 6 | 6 | FULL (test) |
| file | 14 | 14 | FULL (test) |
| http | 6 | 6 | FULL (UNTESTED device) |
| sys | 14 | 13 | FULL (net_time=SCOPE) |
| vocr | 4 | 3 | FULL (UNTESTED device; report_error=SCOPE) |
| key | 4 | 3 | APPLE/HID (send_text thiếu) |
| screen | 17 | 8 | PARTIAL+APPLE |
| device | 39 | 13 | PARTIAL+PLATFORM |
| touch | 3 | 1 (+down/move/up) | APPLE/HID |
| app | 23 | 5 | PARTIAL+PLATFORM |
| utils | 8 | 0 | khác-tên (gốc=Contacts/QR; XtouchPR=crypto) |
| thread | 8 | 0 | MISSING(SCOPE) |
| accelerometer | 6 | 0 | APPLE/HID |
| webview | 5 | 0 | MISSING(SCOPE) |
| clear | 8 | 0 | PLATFORM-LIMIT |
| gps | 2 | 0 | PLATFORM-LIMIT |
| ftp | 2 | 0 | MISSING(SCOPE) |
| cloud_ocr | 1 | 0 | MISSING(SCOPE) |

## 2. 78 API khớp tên (bằng chứng: đăng ký luaL_Reg hoặc PRELUDE, có test logic)
```
app.bundle_path app.data_path app.localized_name app.open_url app.used_memory
device.battery_level device.battery_state device.brightness device.flash_off device.flash_on
device.front_orien device.ifaddrs device.name device.play_sound device.reset_idle
device.set_brightness device.type device.vibrator
file.appends file.exists file.get_line file.get_lines file.insert_line file.insert_lines
file.line_count file.list file.reads file.remove_line file.set_line file.set_lines file.size file.writes
http.delete http.download http.get http.head http.post http.put
image.is image.load_data image.load_file image.new image.new_text_image image.oper_merge
json.decode json.encode  key.down key.press key.up  pasteboard.read pasteboard.write
plist.read plist.write
screen.find_color screen.find_image screen.get_color screen.get_color_rgb screen.image
screen.is_colors screen.ocr_text screen.size
sys.alert sys.available_memory sys.free_disk_space sys.input_box sys.input_text sys.log
sys.memory_info sys.msleep sys.mtime sys.rnd sys.toast sys.version sys.xtversion
touch.tap  vocr.ocr_image vocr.ocr_obj vocr.ocr_screen
```

## 3. Kiểm tra chữ ký/hành vi (mẫu, không chỉ dựa tên giống)
- `vocr.ocr_image(img) -> text` : nhận object ảnh (IMG_MT), gọi Vision host; test trả "MOC-OCR"; lỗi→lua error gọn.
- `vocr.ocr_obj(img[,orient]) -> table` : OCR chi tiết (bbox) → JSON → decode; orient 1..8.
- `file.set_lines(path,n,{lines})` : kiểm kiểu+phạm vi TRƯỚC, sửa in-memory, ghi 1 lần (NGUYÊN TỬ — không ghi dở).
- `file.insert_lines(path[,n],{lines})` : chèn bó; dạng (path,lines) chèn cuối; giữ ngữ nghĩa newline-cuối.
- `sys.memory_info() -> {available,total,used}` : nil-safe.
- `http.{put,delete,head}` : wrapper `http.request{method=...}`.
- `device.flash_on/off` : wrap `device.flash(bool)`; `vibrator=vibrate`; `front_orien=orientation`.

## 4. Lớp shim stub (xem STUB-INVENTORY.md)
posix.openlog/closelog/syslog/access, lfs.chdir, lpeg.ptree/pcode — tối giản/no-op, không gộp FULL.

## 5. Ghi chú touch/key/screen "primitive"
Danh sách codemirror gốc liệt kê touch.{on,show_pose,tap} / key.{down,up,press,send_text}. XtouchPR bổ sung
**touch.{down,move,up,swipe,drag}** và **key.{down,up}** (primitive HID) — đầy đủ hơn danh sách codemirror ở
nhóm primitive, nhưng TẤT CẢ đều UNTESTED thiết bị và gated HID. screen.{snapshot,color} tương tự (có, gated).
