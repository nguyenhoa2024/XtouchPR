# Lua SDK Coverage (DEEP AUDIT V5)

> 2026-12-19 · Bề mặt SDK Lua của XtouchPR: **17 namespace**, **185 hàm C đăng ký** (đếm `{"name",l_*}` trong `iOS/AutoBridge.c`) + nhiều helper/alias/namespace định nghĩa trong PRELUDE (crypto/base64/lfs/posix.*). Bằng chứng: `reg(L,"ns",...)` + bảng `luaL_Reg` + PRELUDE 400+ dòng. KHÔNG dùng số file Lua làm mẫu số.

## 17 namespace + nội dung
| Namespace | Nguồn | Ghi chú |
|---|---|---|
| app | host Swift | bundle_id/version/build/name/paths/open_url/can_open/used_memory/is_front/bid/localized_name |
| clipboard | host | get/set text + url/image |
| color | C thuần | rgb/red/green/blue/gray/hex/from_hex |
| **cv** | C + host | **33 hàm** (xem `OPENCV-FULL-COVERAGE.md`) |
| device | C + host | type/logical/volume/brightness/orientation/vendor_id/battery/flash/vibrate… |
| dialog | PRELUDE + host | ok/yesno/choose/number |
| file | C | read/write/append/exists/size/mode/mtime/remove + PRELUDE helpers (reads/writes/lines/crc/sha/md/relative/find_in_dir…) |
| http | host | get/post + PRELUDE put/delete/head (download có kiểm; KHÔNG có http.lua RCE) |
| image | C | new/load_file/load_data/compare/is/merge/new_text_image + method pixel/set_pixel/crop/copy/merge/png |
| json | C | encode/decode + null sentinel + PRELUDE load/dump |
| key | C/host | press/down/up + PRELUDE press alias |
| pasteboard | host | data/uti read-write |
| screen | C + host | size/snapshot/color/get_color/find_color/find_image/ocr/**ocr_detail**/is_colors + PRELUDE wait_color/tap_color/get_color_rgb/ocr_text |
| sys | C + host | msleep/log/toast/tick/time/clock/rnd/getpid/stat/realpath/local_ip/xtversion + PRELUDE alert/input_box/mkdir_p/clear_dir |
| touch | C/host | down/up + PRELUDE tap/swipe/drag |
| utils | C | base64/hex/url enc-dec + md5/sha1/sha256/crc32/gen_uuid/random_bytes |
| zip | C + host | open + method count/num_entries/name/size/read/add/add_file/extract/close |

## Namespace định nghĩa trong PRELUDE (không qua reg)
| Namespace | Hàm | Back bởi |
|---|---|---|
| **crypto** | digest(md5/sha1/sha256), **hmac** (RFC2104), **random**, **encrypt/decrypt** (AES-GCM), **keygen** | utils.* (digest/hmac/random) + host CryptoKit (encrypt/decrypt/keygen, I&U) |
| base64 | encode/decode | utils.base64_* |
| lfs | attributes/chdir/currentdir/dir/mkdir/rmdir/touch/symlinkattributes | file/sys |
| posix.* | unistd/sys.stat/time/stdlib/syslog (subset) | sys/file (năng lực thật) |

## Chữ ký / constant / enum / alias / object-method
- **Constant**: zip CREATE/EXCL/TRUNCATE/RDONLY; posix LOG_*; json.null.
- **Alias (tên gốc)**: screen.ocr_text=screen.ocr, sys.input_text=sys.input_box, sys.zeversion=sys.xtversion, key.press.
- **Object-method**: IMG_MT (image: size/width/height/pixel/set_pixel/crop/copy/merge/compare/png), ZIP_MT (zip: count/num_entries/name/size/read/add/add_file/extract/close + __gc).
- **Giá trị trả về**: ghi trong comment mỗi hàm + test khẳng định (`tests/*.c`). KHÔNG tự bịa chữ ký chưa có bằng chứng → mục chưa đủ bằng chứng xếp EV? ở `../PARITY-AUDIT.md`/`ACCEPTANCE-107-API.md`.

## Đối chiếu parity API native bản gốc
Xem `../ACCEPTANCE-107-API.md`: 107 API native bản gốc, 86 có đối ứng (nay + cv/crypto mở rộng), 21 còn lại PP/W/EV?/M. Các hàm cv/crypto mở rộng V5 là **bổ sung hệ sinh thái** (vượt 107 gốc), không tính vào mẫu số parity gốc nhưng mở rộng tương thích script người dùng.
