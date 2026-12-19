# NATIVE-DYLIB-AUDIT — XtouchPR (kiểm toán thư viện native)

> Ngày 2026-12-19. Yêu cầu mục III chỉ thị. **Kết luận kiến trúc: KHÔNG tách dylib** — kiến trúc link-tĩnh
> hiện tại phù hợp hơn cho một app TrollStore đơn giản (mục III cho phép giữ nếu phù hợp hơn).

## 1. Phân loại native (xem thêm BINARY-ARCHITECTURE.md §3)
| Loại | XtouchPR | Hình thức |
|---|---|---|
| Executable | `Moc`, `MocWidget` | Mach-O arm64 |
| **Static library** | Lua 5.4.7 (28 .c), AutoBridge.c, Bridge.c, ZIPFoundation | **link tĩnh vào executable** (không file .a xuất riêng) |
| Dylib (.dylib) | **KHÔNG** | — |
| Framework (.framework) nhúng | **KHÔNG** (Swift runtime từ OS) | — |
| Helper executable | **KHÔNG** | — |

## 2. Lý do KHÔNG tách dylib
- App + 1 extension, chia sẻ code qua thư mục nguồn `Shared/` (biên dịch lại), không cần dylib dùng chung lúc chạy.
- Engine là C thuần link tĩnh → **1 ảnh nhị phân, không phụ thuộc `@rpath`/`dlopen`**, ký ldid đơn giản, ít bề mặt lỗi nạp thư viện.
- iOS hạn chế `dlopen` mã chưa ký/ngoài bundle; tách dylib chỉ thêm rủi ro, không thêm lợi ích ở quy mô này.
- **Kết luận: GIỮ link tĩnh.** (Nếu sau này cần nạp plugin động mới cân nhắc dylib trong bundle, ký cùng team.)

## 3. Kiểm C/Swift interop & ABI
| Hạng mục | Hiện trạng | Bằng chứng |
|---|---|---|
| Bridging header | `iOS/Bridge.h` = `SWIFT_OBJC_BRIDGING_HEADER` | project.yml |
| Chiều C→Swift | host hook là `@_cdecl` (ABI C), C gọi trực tiếp | source |
| Chiều Swift→C | gọi `moc_auto_run`/`moc_run` (khai trong Bridge.h) | source |
| Symbol khớp | tên `moc_*` thống nhất C ↔ `@_cdecl` | regression link được qua hoststub (mọi symbol resolve) |
| ABI | C11, kiểu POD (`int`,`double`,`const char*`,`unsigned char*`,`size_t`) — ABI ổn định | hoststub khai đúng chữ ký, link sạch |
| Convention chuỗi | C trả buffer + capacity (`char *out, size_t`) — không giải phóng chéo | AutoBridge.c |

## 4. Bộ nhớ / thread / vòng đời / lỗi (native)
| Hạng mục | Cơ chế | Test |
|---|---|---|
| Cấp phát | `mem_alloc` custom, **trần 256 MiB**, trả NULL → Lua lỗi mềm | ✅ bước 3 regression |
| Bộ nhớ ảnh | ngân sách `g_img_native_bytes`, `__gc` free RGBA | ✅ auto.c |
| Thread safety | engine serial queue; state cục bộ `lua_State`/`Mem` theo lần chạy | ✅ (thiết kế) |
| Vòng đời | mỗi run: newstate → chạy → `release_inputs` → `free_frame` → close | ✅ auto.c |
| Error handling | `luaL_error`/`argerror` + `pcall`; không `abort/exit` | ✅ (grep 0 fatal) |
| Crash | không path crash cưỡng bức trong C engine | ✅ regression không crash |

## 5. Đối chiếu native bản gốc (bằng chứng Payload)
| Bản gốc | Vai trò | XtouchPR |
|---|---|---|
| `libXUI.dylib` | UI native tách rời | ✅ thay bằng SwiftUI link tĩnh |
| `libxxtouch.so` | engine/automation | ✅ thay bằng AutoBridge+Lua link tĩnh |
| `1feaks.dylib` (Frameworks/) | (tên bị cắt) | không nhúng |
| `bin/opainject`, `fastPathSign`, `reg1sterapp`, `add1s`, `ReportCrash`, `XXTUIService.app` | tiêm tiến trình, ký nhanh, đăng ký, báo crash | ❌ **không tái tạo** (lõi đặc quyền jailbreak — ngoài phạm vi hợp pháp) |

## 6. Tương thích iOS (native)
- C11 + libc/libm hệ thống → chạy mọi iOS ≥ deployment (16.0). Không API native riêng iOS version.
- `TargetConditionals.h` auto-detect `LUA_USE_IOS` trong `luaconf.h` → `os_execute`/`system()` thành no-op trên iOS (sửa P0). Xem LUA-STDLIB-ANALYSIS.md.
- **Chưa có Mach-O thật** để `otool -L`/`nm`/`lipo` — mục này suy từ nguồn + link Linux; xác nhận cuối cần macOS.
