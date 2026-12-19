# NATIVE-API-READINESS — XtouchPR (trạng thái sẵn sàng theo module)

> Ngày 2026-12-19. Từ vựng trạng thái (mục IX chỉ thị):
> **READY** (đã test môi trường mục tiêu = iOS thật) · **SOURCE READY** (impl thật, chưa test iOS) ·
> **BUILD READY** (đã xác minh compile/link) · **WAITING AUTHORIZATION** · **IMPLEMENTATION MISSING** ·
> **BUILD ERROR** · **RUNTIME ERROR** · **UNSUPPORTED**. Không đánh đồng SOURCE READY/WAITING với READY.

## 1. Bảng trạng thái module
| Module | Impl | Compile/link | Test | Trạng thái |
|---|---|---|---|---|
| Native C Engine (`moc_auto_run`) | thật | ✅ C compile + `-Werror`; iOS link chưa | ✅ regression PASS | **SOURCE READY + BUILD READY (C)** |
| Lua Engine 5.4.7 | thật (28 .c) | ✅ C compile | ✅ chạy trong regression | **SOURCE READY + BUILD READY (C)** |
| AutomationHost (`Automation.swift`) | thật | 🟡 parse OK | marshaling (stub) | **SOURCE READY** |
| Host Hooks (@_cdecl) | thật | 🟡 parse OK | marshaling | **SOURCE READY** (hành vi thiết bị chưa test) |
| Scheduler | thật | 🟡 parse OK | logic (đường code); Codex 0 finding | **SOURCE READY** |
| BackgroundScheduler (BGTask) | thật | 🟡 parse OK | Codex 0 finding sau 6 vòng | **SOURCE READY + WAITING** (UIBackgroundModes runtime) |
| WebControlServer (NWListener) | thật | 🟡 parse OK | epoch/lock logic rà soát | **SOURCE READY** |
| OCR Engine (Vision host) | thật | 🟡 parse OK | marshaling (stub) | **SOURCE READY** |
| Image Engine (pixel C) | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| Color Engine | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| HTTP Module (URLSession) | thật | 🟡 parse OK | marshaling | **SOURCE READY** (cần Local Network runtime) |
| Device / App / Dialog / Clipboard | thật | 🟡 parse OK | marshaling | **SOURCE READY** (API công khai) |
| File / JSON Module | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| License Client (`XXTouchClient`/`LicensePolicy`) | thật | 🟡 parse OK | — | **SOURCE READY** |
| MocShared (App Group) | thật | 🟡 parse OK | — | **SOURCE READY + WAITING** (App Group entitlement) |
| MocWidget (WidgetKit) | thật | 🟡 parse OK | — | **SOURCE READY + WAITING** (App Group) |
| touch.* / key.* (HID) | thật | 🟡 parse OK | marshaling | **WAITING AUTHORIZATION** (entitlement HID) |
| screen chụp toàn màn hình app khác | source giữ | — | — | **WAITING AUTHORIZATION** (no-sandbox/framebuffer, HOÃN) |

## 2. Đếm theo tiêu chí bàn giao (mục XII)
| Câu hỏi | Trả lời (bằng chứng) |
|---|---|
| Bao nhiêu module hoàn thiện (có impl thật)? | **Tất cả module nghiệp vụ** ở bảng trên — **0 IMPLEMENTATION MISSING** |
| Bao nhiêu API có implementation thật? | **100%** (86 C-native + 17 PRELUDE) — không stub |
| Bao nhiêu API đã test THÀNH CÔNG (môi trường có thể test)? | nhóm "pure" (json, utils, file, color, image+methods, screen tìm màu/ảnh, string, sys.rnd/time/clock) qua regression PASS |
| Bao nhiêu API chưa test trên iOS? | **toàn bộ** — iOS runtime 0 lần |
| Bao nhiêu chức năng chờ quyền? | touch.* + key.* (HID), chụp toàn màn hình app khác, App Group (widget), nền (BGTask runtime) |
| Bao nhiêu chức năng KHÔNG được nền tảng hỗ trợ? | **0 UNSUPPORTED trong phạm vi hiện tại**; io/debug/package/thread Lua chủ đích không mở (xem LUA-STDLIB-ANALYSIS.md) |
| Source sẵn sàng build đến mức nào? | Engine C: BUILD READY. Swift: parse OK, **cần macOS để xác nhận link** |
| Lỗi compile/link còn lại? | Engine C: **0**. Swift: chưa biết link (chưa có Xcode) — **không tuyên bố sạch** |
| Quyền cần xin Apple? | Xem APPLE-PERMISSION-REQUEST.md (chủ yếu là entitlement riêng tư — cơ chế qua TrollStore, không phải App Store) |
| Chủ dự án cần cung cấp? | AppIcon/asset; quyết App Group + đường ký; Team ID/provisioning (nếu .ipa); chạy build trên macOS/CI; thiết bị test |

## 3. Không có BUILD ERROR / RUNTIME ERROR nào được biết
- BUILD ERROR: 0 ở engine C (có bằng chứng). Swift chưa link → **chưa kết luận**.
- RUNTIME ERROR: 0 trong regression; iOS runtime chưa chạy → **chưa kết luận**.
