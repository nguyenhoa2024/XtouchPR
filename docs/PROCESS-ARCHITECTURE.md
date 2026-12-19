# PROCESS-ARCHITECTURE — XtouchPR (tiến trình, thread, vòng đời)

> Ngày 2026-12-19. Mô tả mô hình chạy thật: tiến trình, hàng đợi, thread, vòng đời. Căn cứ: source +
> rà soát tĩnh (TEST-REPORT.md §4). Hành vi runtime iOS **chưa test thiết bị**.

## 1. Tiến trình
| Tiến trình | Binary | Khi nào chạy |
|---|---|---|
| App chính | `Moc.app/Moc` | người dùng mở app / BGTask đánh thức |
| Widget extension | `MocWidget.appex/MocWidget` | WidgetKit sinh khi vẽ widget (tiến trình riêng, ngắn hạn) |

- Hai tiến trình **không chia sẻ bộ nhớ**; chỉ trao đổi qua **App Group** (file container + UserDefaults suite) → `MocStatus` (Codable).
- Không có helper/daemon riêng (khác bản gốc — xem NATIVE-DYLIB-AUDIT.md §5).

## 2. Thread / hàng đợi trong app chính
```mermaid
flowchart TB
  MAIN["Main thread\nSwiftUI, UIKit, host hook UI"]
  AUTO["Serial queue vn.moc.automation\nEngine Lua moc_auto_run"]
  NET["Network.framework queue\nNWListener WebControl"]
  TIMER["RunLoop.main Timer 15s\nScheduler.tick"]
  BGT["BGTask thread\nhandle() → performBackgroundRun (về main)"]

  MAIN -- async run(script) --> AUTO
  AUTO -- host hook (main.sync CÓ guard) --> MAIN
  TIMER --> MAIN
  NET -- xử lý request --> MAIN
  BGT -- dispatch --> MAIN
```

### Quy tắc an toàn (đã rà soát)
- **Engine Lua** luôn ở serial queue `vn.moc.automation` (một script một thời điểm) → không đua trạng thái `lua_State`.
- **Host hook** cần UIKit: `if Thread.isMainThread { work() } else { DispatchQueue.main.sync(work) }`. Vì engine KHÔNG ở main, nhánh `.sync` chạy an toàn; main không bao giờ sync ngược về engine → **không deadlock 2 chiều**.
- **Nút Dừng:** cờ `should_stop` đọc trong hook Lua (mỗi 2000 lệnh) → cắt vòng lặp (test PASS).
- **WebControl:** truy cập session dưới lock + **epoch** (tăng khi start/stop) chặn callback cũ/đua login-sau-stop.

## 3. Vòng đời Scheduler ↔ BGTask
```mermaid
sequenceDiagram
  participant App
  participant SC as Scheduler
  participant BG as BackgroundScheduler
  participant OS as iOS BGTaskScheduler
  App->>BG: register() (nếu ID trong Info.plist)
  App->>BG: scheduleIfNeeded() khi vào nền (active & !awaitingNetwork)
  BG->>OS: submit earliestBeginDate = earliestDeadline / now+15m
  OS-->>BG: handle(task) khi tới hạn
  BG->>BG: submitFallbackRefresh() (ĐỒNG BỘ, mọi thread)
  BG->>SC: performBackgroundRun (về main; cổng backgroundEnabled & isEligibleNow)
  SC-->>BG: completion
  BG->>OS: submitNextRefreshOnMain() hoặc cancel nếu hết tác vụ
  BG->>OS: setTaskCompleted (claim EXACTLY-ONCE giữa completion & expirationHandler)
```
- `claim()` bảo đảm `setTaskCompleted` gọi đúng **một lần** (dù expiration và completion đua).
- Cổng license nền: `eligibleUntil` (UserDefaults) độc lập foreground → nền không chạy khi hết hạn.
- Codex: **0 finding** sau 6 vòng vá (xem reviews/bg-scheduler.md).

## 4. Vòng đời engine một lần chạy
```mermaid
flowchart LR
  A[moc_auto_run] --> B[lua_newstate\ntrần 256MiB]
  B --> C[mở _G/string/table/utf8/math/coroutine/os*]
  C --> D[đăng ký 14 namespace + metatable ảnh]
  D --> E[nạp PRELUDE]
  E --> F[set hook 2000 lệnh]
  F --> G[luaL_loadbuffer + pcall]
  G --> H[release_inputs nhả chạm/phím]
  H --> I[free_frame + lua_close]
```
`*os`: đã gỡ execute/exit/remove/rename/tmpname/getenv/setlocale.

## 5. Điểm rủi ro đã kiểm & kết luận
| Rủi ro | Trạng thái |
|---|---|
| Deadlock main.sync | ✅ có guard; không sync 2 chiều |
| Race `lua_State` | ✅ serial queue |
| Race WebControl session | ✅ lock + epoch |
| Rò chạm/phím khi dừng | ✅ `release_inputs()` |
| setTaskCompleted trùng/thiếu | ✅ `claim()` once |
| Leak bộ nhớ ảnh | ✅ `__gc` + ngân sách `g_img_native_bytes` |
| Đo leak/CPU/RAM thật (Instruments) | ❌ chưa (cần thiết bị) |
