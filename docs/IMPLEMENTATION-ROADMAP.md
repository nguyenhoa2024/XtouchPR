# IMPLEMENTATION-ROADMAP — Moc hướng tới parity với TIPA gốc

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Thứ tự triển khai theo mức hỗ trợ nền tảng. Mỗi nhóm: Source → Unit → Integration → Regression → Commit → Push.
> KHÔNG tuyên bố FULL khi chưa có kiểm thử thiết bị thật. Trạng thái cập nhật sau mỗi nhóm.

## Giai đoạn 0 — Đã có (giữ nguyên)
- Engine automation lõi: touch/key/screen/sys (22 hàm). ✅ test logic trên Ubuntu.
- App: Explorer, Studio (Lua+OCR), ImageLab, Journal, Settings, License, Điều khiển (client XXTouch).

## Giai đoạn 1 — Không cần quyền đặc biệt (ưu tiên, làm được + test ngay trên Ubuntu/Simulator)
| Nhóm | Hạng mục | Trạng thái |
|---|---|---|
| sys | msleep, log, toast, tick, time, clock, rnd | ✅ DONE (test Linux). available_memory/total_memory ✅ (host hook, marshaling Linux); version/osversion dùng app.version/device.system_version |
| json | encode, decode | ✅ DONE (test vector + unicode/surrogate, Linux) |
| utils | base64/hex/url _encode+_decode, md5, sha1, sha256, crc32 | ✅ DONE (test vector chuẩn, Linux). gen_uuid ✅ (host random), random_bytes ✅ (test Linux) |
| string | trim/ltrim/rtrim, starts_with/ends_with/contains, split, replace, pad_left/right, lines | ✅ DONE (test Linux, UTF-8 đúng) |
| file | read/write/append/exists/is_dir/size/remove/mkdir/list/copy/move/read_lines | ✅ DONE (test Linux, an toàn atomic/leak/TOCTOU) |
| screen | color (trên khung đã chụp) | ✅ color DONE. height/scale_factor/logical/rotate_xy: TODO |
| image | new(rgba)/load_file/size/pixel/crop/compare | ✅ logic C **test đầy đủ Linux** (new/pixel/crop/compare); load_file qua host decode (marshaling), decode thật **chờ thiết bị** |
| http | get/post/request (URLSession, đồng bộ) | ✅ source Swift thật + **marshaling test Linux PASS**; mạng thật **chờ thiết bị**. download ✅ (ghi atomic, marshaling test Linux) |
| dialog | alert/input/confirm (UIAlertController) | ✅ source Swift thật + **marshaling test Linux PASS**; UI thật **chờ iPhone** |
| clipboard | get/set/has_text/clear (UIPasteboard) | ✅ source Swift thật + **marshaling test Linux PASS**; hành vi thiết bị **chờ iPhone** |
| thread | coroutine cho script đa luồng hợp tác | TODO (cân nhắc thiết kế an toàn 1 lua_State) |

## Giai đoạn 2 — Cần quyền (source hoàn thiện, chờ quyền/thiết bị để test)
| Nhóm | Hạng mục | Quyền |
|---|---|---|
| touch/key | bơm HID thật, multi-finger, key.send_text/to | HID event-dispatch |
| screen | chụp TOÀN màn hình app khác | no-sandbox + framebuffer |
| device (đọc thông tin) | name/model/system_version/battery_state/idiom/battery_level/screen_scale/screen_size | ✅ source + **marshaling test Linux**; hành vi thiết bị chờ iPhone (API công khai, không cần quyền) |
| device (điều khiển) | toggle wifi/bt/airplane, brightness, volume, lock… | TODO — nhiều quyền hệ thống |
| app (open_url + info) | open_url/can_open/bundle_id/version/build/name | ✅ source + **marshaling test Linux**; hành vi chờ thiết bị (API công khai) |
| app (điều khiển) | run/close app khác, mem_* | TODO — riêng tư/đặc quyền cao trên iOS |

## Giai đoạn 3 — Tầng ứng dụng
| Hạng mục | Trạng thái |
|---|---|
| Script Manager (quản lý nhiều script) | một phần (Explorer) → mở rộng |
| Script Editor nâng cao | một phần (Studio) |
| Script Scheduler (lập lịch) | TODO |
| Web Control có xác thực + giới hạn quyền | TODO |
| Widget (WidgetKit theo API iOS) | TODO |
| Đa ngôn ngữ (bổ sung zh-Hans) | TODO |

## Nguyên tắc
- Mỗi API: tài liệu tham số/kiểu trả về/xử lý lỗi + ví dụ Lua + test. Không tự đặt tên rồi tuyên bố tương thích.
- Giữ nguyên chức năng cũ; regression phải PASS trước khi push.
- Chức năng cần quyền: lập hồ sơ Apple riêng (xem `apple-dossier.md`, `PERMISSIONS.md`).
