# 01 — Application Overview / Tổng quan ứng dụng

## EN

**Application name:** XtouchPR
**Bundle identifier:** `com.xtouchpr.XXTExplorer`
**Platform:** iOS 15.0+ (iPhone/iPad), SwiftUI
**Category:** Developer / Automation utility
**Distribution file:** `XtouchPR.tipa`

### What it is
XtouchPR is a from-scratch, independently-written automation and file-management utility for iOS. It provides:
- A **file explorer** (sandbox-scoped) with editor, archive and property-list tools.
- A **Lua scripting engine** (native C, embedded Lua 5.3) that lets the user write and run local automation scripts on the device.
- A **local Web Control** server (HTTP over the device's local network) to edit and trigger scripts from a computer on the same LAN.
- **Image-processing primitives** (pixel ops, template/color matching) for on-screen automation.

### What it is NOT
- It is **not** a re-publication of any third-party binary. All source is written in this repository; the original closed-source app is used only as a read-only reference for static API-shape analysis.
- It does **not** download and execute remote code (the original `http.lua` remote-execution feature is intentionally omitted for security).
- It does **not** read or write other applications' process memory.
- It does **not** attempt to bypass, disable or crack any license or iOS security mechanism.

### Why some features need special entitlements
Faithful UI automation requires **synthesising touch/keyboard HID events** and, for some scripts, **capturing the full screen** (not just the app's own view). On iOS these capabilities are gated behind private entitlements. Features that do not need them are already implemented with public APIs; features that do are isolated behind a capability layer and disabled until the corresponding entitlement is present. See `03-ENTITLEMENT-REQUIREMENTS.md`.

## VI

**Tên ứng dụng:** XtouchPR · **Bundle ID:** `com.xtouchpr.XXTExplorer` · **Nền tảng:** iOS 15+, SwiftUI · **File phân phối:** `XtouchPR.tipa`

XtouchPR là tiện ích tự động hoá + quản lý tệp cho iOS, **viết mới hoàn toàn**:
- Trình quản lý tệp (trong sandbox) + editor + nén + plist.
- Engine Lua (C native, Lua 5.3 nhúng) để người dùng viết/chạy script tự động hoá cục bộ.
- Web Control cục bộ (HTTP trong LAN) để soạn/kích hoạt script từ máy tính.
- Primitive xử lý ảnh (pixel, so khớp màu/mẫu) cho tự động hoá trên màn hình.

**KHÔNG phải:** tái phát hành binary bên thứ ba (bản gốc chỉ dùng để phân tích tĩnh hình dạng API); KHÔNG tải & chạy mã từ xa (bỏ `http.lua`); KHÔNG đọc/ghi bộ nhớ app khác; KHÔNG bẻ khoá/vô hiệu hoá bảo mật iOS.

**Vì sao cần quyền đặc biệt:** tự động hoá giao diện trung thực cần **bơm sự kiện HID (chạm/phím)** và đôi khi **chụp toàn màn hình**. Trên iOS các năng lực này nằm sau entitlement riêng tư. Tính năng không cần quyền đã triển khai bằng API công khai; tính năng cần quyền bị cô lập sau lớp capability và **tắt** cho tới khi có entitlement.
