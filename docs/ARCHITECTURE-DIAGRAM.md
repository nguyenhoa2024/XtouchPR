# XtouchPR — Sơ đồ kiến trúc

> Sơ đồ tổng quan kiến trúc ứng dụng XtouchPR (bản tái dựng hợp pháp, thu gọn từ XXTExplorer/XXTouch 1.3.8).
> Render trực tiếp trên GitHub (Mermaid). Cập nhật: 2026-12-19.

## 1. Tổng quan ứng dụng

```mermaid
flowchart TB
    subgraph UI["Giao diện SwiftUI (iOS 16+)"]
        LV[LicenseView / MocApp]
        T1[Tab: Tệp — Explorer]
        T2[Tab: Lua & OCR — Studio]
        T3[Tab: Nhật ký — Journal]
        T4[Tab: Điều khiển — RemoteControl]
        T5[Tab: Tự động hóa — AutomationPanel]
        T6[Tab: Lập lịch — SchedulerPanel]
        SET[Cài đặt + Web Control]
    end

    subgraph CORE["Lõi nghiệp vụ (Swift, độc lập quyền)"]
        AH[AutomationHost<br/>queue nền vn.moc.automation]
        SCH[Scheduler<br/>+ BackgroundScheduler]
        WC[WebControlServer]
        SHARED[MocShared — App Group<br/>MocStatus]
    end

    subgraph ENGINE["Engine automation (C) — moc_auto_run"]
        LUA[Lua 5.4.7 rút gọn<br/>90 API + 11 string]
    end

    subgraph HOST["Host hooks @_cdecl (Swift) — phụ thuộc quyền"]
        HID[HID.c: touch/key]
        CAP[Automation.swift: capture/OCR/decode]
        DEV[Device/AppInfo/Http/Dialog/Clipboard]
    end

    LV --> T1 & T2 & T3 & T4 & T5 & T6 & SET
    T5 --> AH
    T6 --> SCH
    SET --> WC
    SCH --> AH
    WC --> AH
    AH --> LUA
    LUA -. gọi ngược .-> HID & CAP & DEV
    SCH --> SHARED
    AH --> SHARED
    WC --> SHARED
    SHARED --> WIDGET[MocWidget — WidgetKit]
```

## 2. Engine automation + thư viện Lua

```mermaid
flowchart LR
    subgraph STATE["lua_State (tuần tự, cấp phát giới hạn 256 MiB)"]
        STD["Thư viện chuẩn MỞ:<br/>_G, string, table, utf8,<br/>math, coroutine,<br/>os(time/date/clock/difftime)"]
        NS["Namespace native:<br/>touch, key, screen, sys,<br/>json, utils, file, clipboard,<br/>device, http, dialog, app,<br/>image, color"]
    end
    STD -. "GỠ (sandbox):<br/>io, debug, package/loadlib,<br/>os.execute/exit/remove/…" .-> X[KHÔNG mở]
    HOOK["Hook lệnh mỗi 2000:<br/>moc_host_should_stop → dừng được"]
    STATE --> HOOK
```

## 3. Scheduler + chạy nền (BGTaskScheduler)

```mermaid
sequenceDiagram
    participant U as Người dùng
    participant SP as SchedulerPanel
    participant S as Scheduler
    participant BG as BackgroundScheduler
    participant OS as iOS BGTaskScheduler
    participant AH as AutomationHost

    U->>SP: Thêm tác vụ (chu kỳ / hằng ngày)
    SP->>S: lưu tasks (JSON Application Support)
    Note over S: Khi app MỞ: Timer 15s<br/>tick() chạy tác vụ tới hạn
    S->>AH: run(script) (tuần tự)
    Note over BG,OS: Khi app VÀO NỀN (đã xác minh license)
    BG->>OS: submit BGAppRefreshTaskRequest
    OS-->>BG: đánh thức (cửa sổ ~30s)
    BG->>BG: đặt trước lượt kế (fallback)
    BG->>S: performBackgroundRun (gate eligibility)
    S->>AH: run(script)
    BG->>OS: submit lượt kế (deadline mới) → setTaskCompleted
```

## 4. Web Control (HTTP/HTTPS trong LAN)

```mermaid
flowchart TB
    B[Trình duyệt trong LAN] -->|HTTP/HTTPS| L[NWListener<br/>WebControlServer]
    L --> R{Định tuyến}
    R -->|GET /| PAGE[Trang điều khiển tĩnh]
    R -->|POST /api/login| AUTH[PBKDF2 + Keychain<br/>chống dò 5 lần/60s]
    AUTH --> TOK[Token 32B, hết hạn 2h<br/>vai trò admin/viewer]
    R -->|GET /api/status| V{Role ≥ viewer}
    R -->|POST /api/run, /api/stop| A{Role = admin}
    V --> ST[MocStatus]
    A --> AH[AutomationHost]
    Note1["TLS: nhận chứng chỉ (PKCS#12)<br/>chủ dự án cấp — cấu hình qua UI"]
    L -.-> Note1
```

## 5. Chia sẻ dữ liệu App Group (Widget)

```mermaid
flowchart LR
    APP[App chính] -->|ghi MocStatus| AG[(App Group<br/>group.com.xtouchpr.XXTExplorer)]
    AG -->|đọc| W[MocWidget<br/>small + medium]
    APP -->|reloadAllTimelines khi đổi| W
    AG -. "chưa bật quyền App Group<br/>→ lùi .standard → 'Chưa cấu hình'" .-> F[Degrade an toàn]
```

## 6. Ranh giới source ↔ quyền hệ thống

| Lớp | Phụ thuộc quyền Apple? | Trạng thái |
|---|---|---|
| Engine C (thuật toán, Lua libs, color/image/json) | Không | ✅ test đầy đủ Linux |
| Scheduler / Web Control / Widget (logic Swift) | Không (logic) | ✅ source + parse, chờ thiết bị |
| touch/key (HID), chụp toàn màn hình | Có (HID/framebuffer) | ⏸ chờ chủ dự án + Apple |
| Chạy nền (BGTaskScheduler), App Group | Capability (chủ dự án bật) | ✅ source sẵn, interface degrade an toàn |
| TLS production | Chứng chỉ (chủ dự án cấp) | ✅ cơ chế cấu hình sẵn |

> Chi tiết quyền: `docs/PERMISSIONS.md`. Phân tích Lua stdlib: `docs/LUA-STDLIB-ANALYSIS.md`.
> Đối chiếu bản gốc: `docs/FEATURE-PARITY-AUDIT.md`.
