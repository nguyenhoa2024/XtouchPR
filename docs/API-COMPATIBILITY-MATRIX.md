# API-COMPATIBILITY-MATRIX — Moc engine ⇄ XXTouch

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> 🔎 **Bổ sung 2026-12-20:** liệt kê runtime đầy đủ **466 tên callable** (gồm alias, stdlib, module nhúng) ở **`docs/NATIVE-LUA-MATRIX.md`**. Bảng dưới là **16 namespace API lõi XtouchPR** (impl thật). Lớp shim tương thích upstream (luaposix/lfs/debug) có stub/bán-tương-thích đã ghi rõ: `lfs.chdir`, `posix.openlog/closelog`, `posix.access`, `posix.syslog`, `lpeg.ptree/pcode`, `thread.*` (coroutine), `cv.to_image` (identity), `sys.xtversion/zeversion` (alias). Không tính các mục này vào API lõi.

> Bảng tham số/kiểu trả về/xử lý lỗi của từng API engine Moc, kèm mức tương thích với bản gốc.
> Quy ước tương thích: **TÊN KHỚP** = cùng namespace.tên với gốc · **≈** = ý nghĩa tương đương, tên khác ·
> **MOC** = Moc thêm, không có trong gốc. Hành vi/chữ ký so với gốc: phần lớn **chưa xác minh** (gốc là
> hàm native, không có tài liệu chữ ký công khai). KHÔNG tuyên bố tương thích khi chưa có bằng chứng.

## touch
| API Moc | Tham số | Trả về | Lỗi | Gốc |
|---|---|---|---|---|
| touch.down(x,y[,finger]) | số px, finger mặc định 1 | — | — | TÊN KHỚP |
| touch.move(x,y[,finger]) | như trên | — | — | TÊN KHỚP |
| touch.up(x,y[,finger]) | như trên | — | — | TÊN KHỚP |
| touch.tap(x,y[,ms]) | ms mặc định 30 | — | — | TÊN KHỚP |
| touch.swipe(x1,y1,x2,y2[,ms,steps]) | ms 300, steps 20 | — | — | MOC |
| touch.drag = touch.swipe | | | | MOC |

## key
| key.down(name) / key.up(name) | tên phím cứng | — | tên lạ → bỏ qua | TÊN KHỚP |
| key.press(name \| page, usage) | — | — | — | TÊN KHỚP |
> Tên hỗ trợ: HOME, MENU, POWER, LOCK, VOLUME_UP, VOLUME_DOWN, MUTE, PLAY, PAUSE, PLAYPAUSE, NEXT, PREV, SNAPSHOT.

## screen
| screen.size() | — | w,h (số) | lỗi nếu chưa sẵn sàng | TÊN KHỚP |
| screen.snapshot() | — | w,h | lỗi nếu chụp chưa khả dụng | ≈ (gốc: image/keep) |
| screen.color(x,y) | số | r,g,b (0..255) | lỗi nếu ngoài biên/chưa chụp | ≈ get_color_rgb |
| screen.find_color(r,g,b[,tol]) | tol 0 | x,y hoặc nil | lỗi nếu chưa chụp | TÊN KHỚP |
| screen.is_colors(list[,tol]) | list {{x,y,r,g,b},…} | bool | — | TÊN KHỚP |
| screen.find_image(path[,tol]) | đường dẫn ảnh | x,y hoặc nil | lỗi nếu không đọc được ảnh | TÊN KHỚP |
| screen.ocr() | — | chuỗi | lỗi nếu OCR thất bại | ≈ ocr_text |
| screen.wait_color(r,g,b[,tol,timeout]) | timeout 5000ms | x,y hoặc nil | — | MOC |
| screen.tap_color(r,g,b[,tol]) | — | bool[,x,y] | — | MOC |

## sys
| sys.msleep(ms) | số ms | — | "Đã dừng" nếu bấm Dừng | TÊN KHỚP |
| sys.log(s) | chuỗi | — | — | TÊN KHỚP |
| sys.toast(s) | chuỗi | — | — | TÊN KHỚP |
| sys.tick() | — | mili-giây đơn điệu | — | MOC (gốc: time/times) |
| sys.time() | — | giây Unix (số nguyên) | — | TÊN KHỚP (hành vi chưa đối chiếu gốc) |
| sys.clock() | — | giây đơn điệu (số thực) | — | TÊN KHỚP (hành vi chưa đối chiếu gốc) |
| sys.rnd([a[,b]]) | 0/1/2 tham số | 0 arg→[0,1); 1 arg n→1..n; 2 arg→a..b | — | TÊN KHỚP (chữ ký do Moc định; chưa đối chiếu gốc) |
| sys.available_memory() | — | byte còn dùng cho tiến trình (số) hoặc nil | host hook — hành vi chờ thiết bị | MOC |
| sys.total_memory() | — | RAM máy, byte (số) hoặc nil | host hook — hành vi chờ thiết bị | MOC |

## screen (bổ sung — ghép với color)
| screen.get_color(x,y) | toạ độ 0-based | số nguyên 0xRRGGBB tại điểm | cần ⛔ chụp màn hình | ≈ get_color |
| screen.width() | — | chiều rộng màn hình (px) | — | ≈ width |
| screen.height() | — | chiều cao màn hình (px) | — | ≈ height |

## color  (thuần C — test đầy đủ Linux, không cần quyền)
| color.rgb(r,g,b) | 3 kênh 0..255 (tự clamp) | số nguyên 0xRRGGBB | — | ≈ color |
| color.explode(c) | số nguyên màu | r,g,b (0..255) | — | ≈ color |
| color.distance(c1,c2) | 2 màu | chênh lệch kênh LỚN NHẤT (0..255) | — | MOC |
| color.similar(c1,c2 [,tol]) | 2 màu, dung sai mỗi kênh (mặc định 0) | bool | — | MOC |

## json  (C thuần — test được trên Linux, không cần quyền)
| json.encode(v) | nil/bool/số/chuỗi/bảng | chuỗi JSON | lỗi nếu kiểu lạ (function/userdata), NaN/Inf, lồng > 200, hoặc >64 MiB | TÊN KHỚP (hành vi chưa đối chiếu gốc) |
| json.decode(s) | chuỗi JSON | giá trị Lua **hoặc** `nil, "thông báo lỗi"` | JSON sai/dư ký tự/lồng > 200 → `nil,err` (không ném) | TÊN KHỚP (hành vi chưa đối chiếu gốc) |
> Quy ước: bảng có khoá 1..n liên tục → mảng JSON; ngược lại → object (khoá chuỗi/số). Bảng rỗng → `[]`.
> `null` ↔ `nil` (phần tử nil trong mảng sẽ cắt mảng — đúng ngữ nghĩa Lua). Unicode `\uXXXX` + cặp surrogate → UTF-8.

## utils  (C thuần — test được trên Linux, không cần quyền)
| utils.base64_encode(s) | chuỗi (nhị phân OK) | chuỗi base64 (RFC 4648, có đệm `=`) | lỗi nếu >64 MiB | MOC (tên do Moc đặt; chưa rõ tên gốc) |
| utils.base64_decode(s) | chuỗi base64 | chuỗi gốc (bỏ qua ký tự ngoài bảng/space/newline) | lỗi nếu >64 MiB | MOC |
| utils.hex_encode(s) | chuỗi (nhị phân OK) | hex thường, 2 ký tự/byte | lỗi nếu >64 MiB | MOC |
| utils.hex_decode(s) | chuỗi hex (bỏ qua khoảng trắng) | chuỗi gốc | lỗi nếu ký tự lạ / số hex lẻ | MOC |
| utils.url_encode(s) | chuỗi | percent-encoding RFC 3986 (giữ `A-Za-z0-9-_.~`, space→`%20`) | lỗi nếu >64 MiB | MOC |
| utils.url_decode(s) | chuỗi | giải `%XX` và `+`→space | lỗi nếu `%` thiếu/sai | MOC |
| utils.md5(s) | chuỗi (nhị phân OK) | chuỗi hex 32 ký tự (RFC 1321) | — | MOC |
| utils.sha1(s) | chuỗi (nhị phân OK) | chuỗi hex 40 ký tự (RFC 3174) | — | MOC |
| utils.sha256(s) | chuỗi (nhị phân OK) | chuỗi hex 64 ký tự (FIPS 180-4) | — | MOC |
| utils.crc32(s) | chuỗi (nhị phân OK) | số nguyên CRC-32 (IEEE/zlib, poly 0xEDB88320) | — | MOC |
| utils.gen_uuid() | — | chuỗi UUID v4 (RFC 4122, 36 ký tự) | — | ≈ gen_uuid |
| utils.random_bytes(n) | n số nguyên 0..1MiB | chuỗi n byte ngẫu nhiên (CSPRNG host) hoặc `nil,err` | n<0 / >1MiB → nil,err | MOC |

## file  (C thuần POSIX — test được trên Linux; trên iOS bị sandbox giới hạn trong container app)
> Tên gốc XXTouch có namespace `file` nhưng **chữ ký chưa đối chiếu** được (binary). Dưới đây là chữ ký do Moc định.
| file.read(path) | đường dẫn | chuỗi nội dung **hoặc** `nil,err` | mở/đọc lỗi → nil,err; >128MiB → nil,err | file (tên chưa đối chiếu) |
| file.write(path,data) | đường dẫn, chuỗi (nhị phân OK) | `true` hoặc `nil,err` | ghi lỗi → nil,err | file |
| file.append(path,data) | như trên | `true` hoặc `nil,err` | — | file |
| file.exists(path) | đường dẫn | bool | — | file |
| file.is_dir(path) | đường dẫn | bool | — | file |
| file.size(path) | đường dẫn | số byte hoặc `nil` | — | file |
| file.remove(path) | đường dẫn (tệp/ thư mục rỗng) | `true` hoặc `nil,err` | — | file |
| file.mkdir(path) | đường dẫn | `true` hoặc `nil,err`; tạo **đệ quy** | — | file |
| file.list(path) | thư mục | bảng tên (bỏ `.`/`..`) hoặc `nil,err` | — | file |
| file.copy(src,dst) | 2 đường dẫn | `true` hoặc `nil,err`; sao chép byte, xoá dst nếu lỗi giữa chừng | nguồn/đích lỗi → nil,err | file |
| file.move(src,dst) | 2 đường dẫn | `true` hoặc `nil,err`; `rename`, fallback copy+remove nếu khác filesystem (EXDEV) | — | file |
| file.read_lines(path) | đường dẫn | bảng dòng (tách `\n`, bỏ `\r` cuối; không newline cuối vẫn OK) hoặc `nil,err` | >128MiB → nil,err | file |

## image (RGBA8888 trong bộ nhớ; decode từ tệp qua host hook Vision/ImageIO — logic C test ĐẦY ĐỦ trên Linux)
> Ảnh là userdata (metatable `moc.image`, `__gc` tự giải phóng). Toạ độ **1-based**. Trần 1 ảnh **64 MiB**, ngân sách tổng ảnh/lần chạy **128 MiB** (ngoài trần Lua 256 MiB). Alpha **THẲNG (straight, không premultiplied)** — `load_file` un-premultiply sau khi CoreGraphics vẽ để khớp `image.new`. `load_file` chặn kích thước **trước khi** vẽ bitmap.
> `image.new`/`crop`/`compare`/`pixel`/`size` là logic C thuần → **test đầy đủ trên Linux** (không chờ thiết bị).
> `image.load_file` cần host decode (marshaling test qua stub; decode thật chờ thiết bị).
| image.new(w,h,rgba) | w,h số nguyên>0; rgba chuỗi dài đúng w*h*4 | ảnh hoặc `nil,err` | sai độ dài/kích thước → nil,err | MOC |
| image.load_file(path) | đường dẫn | ảnh hoặc `nil,err` | decode lỗi → nil,err | ≈ image |
| img:size() | — | w,h | — | MOC |
| img:pixel(x,y) | 1-based | r,g,b,a (0..255, màu gốc như `get_color`) hoặc nil nếu ngoài biên | — | ≈ color |
| img:crop(x,y,w,h) | 1-based top-left | ảnh mới hoặc `nil,err` | ngoài biên → nil,err | image |
| img:compare(other [,tol]) / image.compare(a,b [,tol]) | tol dung sai mỗi kênh (mặc định 0) | tỉ lệ khớp 0..1, hoặc `nil,err` nếu khác kích thước | — | ≈ image |

## app (host hook Bundle.main / UIApplication — API CÔNG KHAI, không cần entitlement; marshaling test Linux, hành vi chờ thiết bị)
> KHÔNG chạy/kill app khác (API riêng tư trên iOS — ghi "không hỗ trợ"). `open_url` chờ completion (ngắt được, ≤10s).
> `can_open` phụ thuộc `LSApplicationQueriesSchemes` với scheme tuỳ biến (http/https luôn OK).
| app.bundle_id() | — | định danh bundle (chuỗi) hoặc nil | — | ≈ app |
| app.version() | — | CFBundleShortVersionString | — | ≈ app |
| app.build() | — | CFBundleVersion | — | MOC |
| app.name() | — | tên hiển thị | — | MOC |
| app.open_url(url) | chuỗi URL | `true` nếu mở được, `false` nếu không/dừng | — | ≈ app |
| app.can_open(url) | chuỗi URL | `true`/`false` (canOpenURL) | — | MOC |

## dialog (host hook UIAlertController — API CÔNG KHAI, không cần entitlement; ĐỒNG BỘ; marshaling test Linux, UI chờ thiết bị)
> Chặn luồng engine (off-main), hiện UIAlertController trên main; chờ **ngắt được** bằng cờ dừng (đóng hộp thoại khi dừng).
> Không có view controller (chưa sẵn sàng) → trả nil/huỷ, KHÔNG crash.
| dialog.alert(title [,message [,buttons]]) | buttons: bảng mảng nhãn (mặc định {"OK"}) | số thứ tự nút (1-based) hoặc nil nếu dừng | nhãn rỗng/không-chuỗi/chứa `\n` → nil,err (giữ đúng chỉ số); không present được → nil | MOC |
| dialog.input(title [,message [,default]]) | — | chuỗi người nhập (OK) hoặc nil (huỷ/dừng) | — | MOC |
| dialog.confirm(title [,message]) | nút "Huỷ"/"OK" | `true` nếu bấm OK, `false` nếu Huỷ, nil nếu dừng | — | MOC |

## http (host hook URLSession — API CÔNG KHAI, không cần entitlement; ĐỒNG BỘ; marshaling test Linux, mạng thật chờ thiết bị)
> Engine chạy trên queue nền `vn.moc.automation` (không phải main) → `http.*` chặn luồng engine an toàn
> (completion URLSession ở hàng đợi riêng, không deadlock UI). Timeout mặc định 30s (deadline TỔNG, không chỉ timeout nghỉ).
> Thân nhị phân an toàn (giữ byte `\0`). `headers` nhận bảng `{Key=Value}`; headers phản hồi trả về bảng `{Key=Value}`.
> HTTP 4xx/5xx vẫn trả body+status (không coi là lỗi). Chờ phản hồi **ngắt được** bằng cờ dừng script.
> Thân phản hồi giới hạn **64 MiB** (delegate hủy khi vượt, kể cả khi không khai Content-Length) để không vượt trần RAM engine.
| http.get(url [,headers] [,timeout]) | url (bắt buộc), headers bảng, timeout giây | `body, status, headers_table` hoặc `nil, err` | lỗi mạng/url → nil,err | ≈ http.get |
| http.post(url, body [,headers] [,timeout]) | url, body chuỗi (nhị phân OK), headers, timeout | như trên | như trên | ≈ http.post |
| http.request({url,method,headers,body,timeout}) | bảng; thiếu url → nil,err; có body & không method → POST | như trên | như trên | MOC (gộp) |
| http.download(url, path [,headers] [,timeout]) | url, đường dẫn tệp đích, headers, timeout | `true, status` hoặc `nil, err`; ghi thân ra tệp **atomic** (temp+rename, quyền 0644) | lỗi mạng → không tạo tệp | ≈ http.download |

## device (host hook UIDevice/UIScreen — API iOS CÔNG KHAI, không cần entitlement; marshaling test Linux, hành vi thiết bị chờ iPhone)
> KHÔNG expose định danh nhạy cảm (UDID/serial là API riêng tư — **không triển khai**). Bản gốc có ~39 hàm device
> (nhiều hàm cần quyền hệ thống: toggle wifi/bt/brightness…) — Moc chỉ làm phần đọc thông tin công khai.
> `screen_size()` đọc w,h từ **CÙNG một `UIScreen.bounds` snapshot** (tránh race khi xoay màn hình).
> `battery_*` bật `isBatteryMonitoringEnabled` tạm thời rồi **khôi phục** trạng thái cũ (không tắt thứ nơi khác đã bật).
| device.name() | — | tên thiết bị (chuỗi) hoặc nil | — | ≈ device (tên gốc chưa đối chiếu) |
| device.model() | — | "iPhone"/"iPad"… | — | ≈ device |
| device.system_version() | — | ví dụ "17.0" | — | ≈ device |
| device.battery_state() | — | "unplugged"/"charging"/"full"/"unknown" | — | ≈ device |
| device.idiom() | — | "phone"/"pad"/"tv"/"mac"/"unknown" | — | MOC |
| device.battery_level() | — | 0..1 (hoặc -1 nếu chưa xác định), hoặc nil | — | ≈ device |
| device.screen_scale() | — | tỉ lệ điểm→pixel (2.0/3.0) | — | ≈ device |
| device.screen_size() | — | w,h điểm logic (số) hoặc nil | — | ≈ device |

## clipboard (host hook UIPasteboard — triển khai thật, test MARSHALING trên Linux; hành vi thiết bị chờ iPhone)
> Không cần entitlement (pasteboard chung là API công khai). iOS 14+ việc ĐỌC có thể hiện thông báo "đã dán từ…".
> Text UTF-8 (`clipboard.set` dùng chuỗi NUL-kết-thúc → không giữ byte `\0` giữa chuỗi).
| clipboard.get() | — | chuỗi text hiện tại **hoặc** `nil` nếu không có | — | ≈ pasteboard (tên gốc chưa đối chiếu) |
| clipboard.set(s) | chuỗi | `true`/`false` | — | ≈ pasteboard |
| clipboard.has_text() | — | bool | — | ≈ pasteboard |
| clipboard.clear() | — | `true` | — | ≈ pasteboard |

## string (mở rộng — PRELUDE Lua, giữ nguyên thư viện string gốc)
| string.trim/ltrim/rtrim(s) | chuỗi | chuỗi đã cắt khoảng trắng | — | MOC-tiện ích |
| string.starts_with/ends_with/contains(s,p) | chuỗi, mẫu | bool (so khớp chuỗi con, không regex) | — | MOC-tiện ích |
| string.split(s[,sep]) | chuỗi, dấu phân cách (mặc định `,`; `''`→từng **ký tự UTF-8** qua `utf8.charpattern`) | bảng các phần | — | MOC-tiện ích |
| string.replace(s,find,repl) | chuỗi, mẫu plain, chuỗi thay | chuỗi đã thay MỌI lần (không chồng lấn; `find=''`→giữ nguyên) | — | MOC-tiện ích |
| string.pad_left/pad_right(s,n[,ch]) | chuỗi, bề rộng (đếm KÝ TỰ UTF-8), ký tự đệm (mặc định `' '`, phải 1 ký tự UTF-8) | chuỗi đệm tới bề rộng n (đã đủ dài→giữ nguyên) | — | MOC-tiện ích |
| string.lines(s) | chuỗi | bảng dòng (tách `\n`, bỏ `\r` cuối; newline cuối không sinh dòng rỗng — khớp file.read_lines) | — | MOC-tiện ích |

## Ví dụ Lua
```lua
local w,h = screen.snapshot()
local x,y = screen.wait_color(255,0,0, 8, 3000)   -- chờ điểm đỏ tối đa 3s
if x then touch.tap(x,y) else sys.toast('không thấy') end
key.press('VOLUME_DOWN')
sys.log('OCR: '..screen.ocr())
```

## Tổng hợp
- Hàm engine Moc (liệt kê ở bảng trên): touch/key/screen/sys + json/utils/file. Phần utils bổ sung sha1/sha256/crc32 (3 hàm, pure-C, test vector chuẩn PASS trên Linux).
- Hàm engine Moc: **22**. Trùng ĐÚNG TÊN với gốc: **14**. ≈ (tên khác): **3** (color, ocr, snapshot). MOC thêm: **5** (swipe, drag, wait_color, tap_color, tick).
- Mức tương thích Lua API theo tên so với sàn ≥269 hàm gốc: **≤5%**.
- Khớp chữ ký/hành vi từng tham số với engine gốc: **CHƯA XÁC MINH** (cần tài liệu hoặc test đối chiếu trên engine gốc).
