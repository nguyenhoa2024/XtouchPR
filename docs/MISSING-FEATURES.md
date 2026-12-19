# MISSING-FEATURES — những gì Moc còn thiếu so với TIPA gốc

> Danh sách từ bằng chứng `1ferver/` (API Lua) + tài nguyên bundle (UI). Mức sàn — bản gốc có thể còn
> hàm native khác chưa liệt kê được. Ký hiệu: 🟡 làm được (chưa thêm) · ⛔ cần quyền/thiết bị · ▲ thuộc tầng app.
> KHÔNG thêm API trong vòng audit này — đây chỉ là danh mục.

## 1. API Lua còn thiếu (theo namespace)
### touch (thiếu 9/13)
client, left, moved, on, prev, radius, show_pose, start, top 🟡 (đa số là trạng thái/đa ngón — làm được; hiệu lực cần ⛔ HID)

### key (thiếu 5/8)
add, length, remove, **send_text** 🟡, **to** 🟡 (gõ chuỗi ký tự — cần map usage page 0x07)

### screen (thiếu ~20/24)
device, get_color, get_color_rgb, height, html, image, init, init_home_on_bottom/left/right/top,
is_keeped, js, keep, unkeep, logical, lua, rotate_xy, scale_factor 🟡
(get_color/height/scale_factor/logical/rotate_xy: làm được ngay; keep/unkeep: cache khung; html/js/lua: xuất ảnh)

### sys (thiếu ~47/50) — phần lớn ▲ hệ thống/tệp
alert, input_box, input_text, msg 🟡(UI); available_memory, memory_info, free_disk_space, statvfs 🟡;
time, times, net_time, rnd 🟡; version/osversion/cfversion/xtversion/zeversion 🟡;
serial_number, btmac, wifi_mac, localwifiaddr, mgcopyanswer ⛔(định danh/quyền);
kill, killall, nohup, task, wait, signal, getpid, getppid, socket, set_pose, clear_dir, mkdir_p,
lchmod, lchown, stat, mtime, realpath, resource, port, language, utsname ▲/⛔

### image (thiếu 14/14) — 🟡 làm được ở app-level
cv, height, is, load_data, load_file, load_image, natural, new, new_text_image, onload,
oper_merge, png, src, width

### device (thiếu 39/39) — ⛔ phần lớn cần quyền
udid, name, set_name, serial_number, battery_level/state, brightness/set_brightness,
flash_on/off, vibrator, play_sound, ifaddrs, wifi_mac, front_orien, lock/unlock_orien,
lock/unlock_screen, is_*; turn_on/off_wifi/data/bluetooth/airplane/vpn ⛔(toggle hệ thống),
assistive_touch_on/off, reduce_motion_on/off, set_volume, reset_idle, type

### app (thiếu 29/29) — ⛔/▲
run, close, quit, open_url, install, uninstall, front_bid/pid, is_front/running, bundle_path,
data_path, icon, png_data_for_bid, localized_name, bid, bundles, all_procs, pid_for_bid,
**mem_base_address, mem_find, mem_read, mem_write** ⛔ (đọc/ghi bộ nhớ app khác — đặc quyền cao),
set_speed_add, used_memory, xxtouch

### file (thiếu 32/32 dưới dạng API Lua) — ▲ có ở Explorer
read/reads, writes, appends, save, copy, move, remove, list, find, exist/exists, size, mode, type,
sha, crc, base, name, path, relative, take, md, line_count, get_line(s), set_line(s),
insert_line(s), remove_line

### http (thiếu 8/8) — ▲ URLSession
get, post, put, delete, head, request, download, lua

### dialog (11), utils (10), clipboard/pasteboard (9/2), color (2), json (7), plist (2), thread (9)
Thiếu toàn bộ dưới dạng API Lua. Nhiều cái 🟡/▲ (json/utils/color/clipboard app-level); thread 🟡 (coroutine).

## 2. Tính năng người dùng / UI còn thiếu
- ⛔/▲ **Máy chủ điều khiển web** (cc.html, applist.html, action_conf, codemirror web IDE).
- ❌ **Widget** (XXTWidgetExtension.appex).
- 🟡 **Ngôn ngữ zh-Hans** (Moc có vi/en, gốc có Base/en/zh-Hans).
- 🟡 **Trình duyệt ảnh** đầy đủ kiểu MWPhotoBrowser.
- 🟡 **Settings** đủ nhóm như Settings.Pro.bundle (Root/About/Documents/TermsOfService/3rd).
- ⛔ **Lõi jailbreak gốc**: tweak `1feaks.dylib`, dịch vụ `bin/*`, XXTUIService — ngoài phạm vi Moc.

## 3. Chưa kiểm thử (dù đã có source)
- ⛔ Bơm chạm/phím HID thật trên thiết bị.
- ⛔ Chụp toàn màn hình app khác.
- Build iOS (.tipa) — chờ bật GitHub Actions.
- Mọi kiểm thử iPhone thật = **0**.

## 4. Ưu tiên đề xuất (khi được phép làm tiếp)
1) 🟡 Nhóm "làm được ngay, không cần quyền": screen.get_color/height/scale_factor, sys.time/rnd/version, image.*, json/utils → tăng tương thích script.
2) ⛔ Nhóm "chờ quyền": touch/key/device toggle/app mem — hoàn thiện source + hồ sơ Apple (đã có).
3) ▲ Nhóm "app-level": bọc file.*/http.* thành API Lua nếu muốn script gọi trực tiếp.
