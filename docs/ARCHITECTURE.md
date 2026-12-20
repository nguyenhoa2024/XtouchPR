# ARCHITECTURE — XtouchPR (kiến trúc module)

> Ngày 2026-12-19. Sơ đồ Mermaid hiển thị trực tiếp trên GitHub. Ảnh PNG tổng quan: `docs/xtouchpr-architecture.png`.
> Chi tiết binary: BINARY-ARCHITECTURE.md · tiến trình/thread: PROCESS-ARCHITECTURE.md.

## 1. Tổng quan phân lớp
```mermaid
flowchart TB
  subgraph UI["① SwiftUI (tab)"]
    T1[Tệp\nExplorer]; T2[Lua & OCR\nStudio]; T3[Nhật ký\nJournal]
    T4[Điều khiển\nRemoteControl]; T5[Tự động hóa\nAutomationPanel]
    T6[Lập lịch\nSchedulerPanel]; T7[Cài đặt\nWeb Control]
  end
  subgraph CORE["② Lõi nghiệp vụ (Swift)"]
    AH[AutomationHost]; SC[Scheduler]; BG[BackgroundScheduler]
    WC[WebControlServer]; MS[MocShared / App Group]; LC[License Client]
  end
  subgraph ENG["③ Engine automation (C)"]
    LUA[Lua 5.4.7\n_G·string·table·utf8·math·coroutine·os]
    AB[AutoBridge.c\n14 namespace API]
  end
  subgraph HOOK["④ Host hooks @_cdecl (Swift) — cần quyền"]
    HID[HID touch/key]; CAP[Capture/OCR]; PUB[Device·App·Http·Dialog·Clipboard]
  end
  subgraph WID["⑤ Extension"]
    MW[MocWidget\nWidgetKit]
  end
  UI --> CORE --> ENG
  AB --> HOOK
  MS <--> MW
  AH --> AB
  SC --> AH
  BG --> SC
  WC --> AH
```

## 2. Vai trò module
| Module | Tệp | Vai trò |
|---|---|---|
| AutomationHost | `Automation.swift` | nạp/chạy script trên queue nền, publish trạng thái, cầu host hook |
| Scheduler | `Scheduler.swift` | lịch interval/daily, lịch sử, Timer 15s, cổng license `eligibleUntil` |
| BackgroundScheduler | `BackgroundScheduler.swift` | BGTaskScheduler: đăng ký, submit/cancel, handle+expiration (claim once) |
| WebControlServer | `WebControl.swift` | NWListener LAN, PBKDF2+Keychain, role admin/viewer, epoch lifecycle |
| MocShared | `Shared/MocShared.swift` | kho App Group `MocStatus`, reload widget khi đổi nội dung |
| License Client | `XXTouchClient.swift`, `LicensePolicy.swift` | gọi XXTouch thật; chạy không cần key |
| Engine C | `iOS/AutoBridge.c` + `Lua/*.c` | sandbox automation, 14 namespace, hook Dừng, trần RAM |
| Host hooks | `Automation.swift`, `Device/App/Dialog/Clipboard/HttpHost.swift` | nối C → framework iOS |
| Widget | `MocWidget/MocWidget.swift` | WidgetKit small+medium đọc MocStatus |

## 3. Ràng buộc liên module (dependency)
```mermaid
flowchart LR
  Moc[Moc.app] -->|nhúng| MW[MocWidget.appex]
  Moc -->|SPM static| ZF[ZIPFoundation]
  Moc -->|link tĩnh| ENGINE[Lua+AutoBridge+Bridge]
  Moc -->|Shared| SHARED[MocShared]
  MW -->|Shared| SHARED
  MW -->|chia sẻ| AG[(App Group\ngroup.com.xtouchpr.XXTExplorer)]
  Moc -->|chia sẻ| AG
```
- **Chu trình phụ thuộc:** không có vòng. `Shared/` được cả 2 target biên dịch độc lập.
- **Điểm ghép quyền:** App Group phải bật ở CẢ `Moc` lẫn `MocWidget` (chưa có → degrade).

## 4. Nguyên tắc tách source ↔ quyền
- Logic nghiệp vụ (engine, scheduler, web, json/file/image/color/string) **độc lập quyền** → test được ngay.
- Module phụ thuộc quyền có **interface rõ ràng**, kiểm tra trạng thái trước khi dùng, degrade an toàn khi chưa cấp (không crash, không PASS giả). Xem ENTITLEMENT-MATRIX.md, KNOWN-LIMITATIONS.md.
