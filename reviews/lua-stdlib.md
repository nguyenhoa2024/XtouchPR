# Review — Lua stdlib (math/coroutine/os an toàn) (f133048 → 08dacae)

## Vòng 1 — f133048: 1×P0
- P0: thêm loslib.c nhưng chưa định nghĩa LUA_USE_IOS -> os_execute dùng system() (iOS unavailable) -> vỡ build iOS.
  → luaconf.h auto-detect __APPLE__+TARGET_OS_IPHONE định nghĩa LUA_USE_IOS.
→ 08dacae

## Vòng 2 — 08dacae: **0 finding** (hội tụ)
"Correctly activates Lua's iOS compatibility branch, avoiding unavailable system() while preserving
Linux/macOS behavior. No actionable regression. Native iOS build remains unverified in this environment."

**Phân tích từng hàm:** docs/LUA-STDLIB-ANALYSIS.md. Mở math+coroutine (thuần), os.{time,date,clock,difftime};
gỡ 7 hàm os nguy hiểm; io/debug/package/thread tài liệu hoá lý do không mở.
**Lưu ý:** build Xcode trên macOS do chủ dự án xác minh (Linux chỉ test engine + mô phỏng nhánh iOS).
