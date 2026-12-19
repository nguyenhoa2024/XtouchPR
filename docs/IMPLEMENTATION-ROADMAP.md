# IMPLEMENTATION-ROADMAP — Moc hướng tới parity với TIPA gốc

> Thứ tự triển khai theo mức hỗ trợ nền tảng. Mỗi nhóm: Source → Unit → Integration → Regression → Commit → Push.
> KHÔNG tuyên bố FULL khi chưa có kiểm thử thiết bị thật. Trạng thái cập nhật sau mỗi nhóm.

## Giai đoạn 0 — Đã có (giữ nguyên)
- Engine automation lõi: touch/key/screen/sys (22 hàm). ✅ test logic trên Ubuntu.
- App: Explorer, Studio (Lua+OCR), ImageLab, Journal, Settings, License, Điều khiển (client XXTouch).

## Giai đoạn 1 — Không cần quyền đặc biệt (ưu tiên, làm được + test ngay trên Ubuntu/Simulator)
| Nhóm | Hạng mục | Trạng thái |
|---|---|---|
| sys | time, times, rnd, version/osversion, available_memory | TODO |
| json | encode, decode | TODO |
| utils | gen_uuid, các tiện ích chuỗi/mã hoá nhẹ | TODO |
| string/image | image.load_file/width/height/crop/compare (từ tệp) | TODO |
| screen | get_color, height, scale_factor, logical, rotate_xy (trên khung đã chụp) | TODO |
| file | bọc đọc/ghi/liệt kê trong thư mục app thành API Lua | TODO |
| http | get/post/request/download (URLSession, app-level) | TODO |
| dialog | alert/input trong app (SwiftUI) | TODO |
| clipboard | đọc/ghi pasteboard của app | TODO |
| thread | coroutine cho script đa luồng hợp tác | TODO |

## Giai đoạn 2 — Cần quyền (source hoàn thiện, chờ quyền/thiết bị để test)
| Nhóm | Hạng mục | Quyền |
|---|---|---|
| touch/key | bơm HID thật, multi-finger, key.send_text/to | HID event-dispatch |
| screen | chụp TOÀN màn hình app khác | no-sandbox + framebuffer |
| device | toggle wifi/bt/airplane, brightness, volume, lock… | nhiều quyền hệ thống |
| app | run/close/open_url/mem_* | đặc quyền cao |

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
