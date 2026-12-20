# Review — Widget (WidgetKit) (bac02b0 → 6f6aac5)

App-level: widget small+medium hiển thị trạng thái engine/lịch qua App Group.

## Vòng 1 — bac02b0: 2×P1 + 1×P2
- P1a: appGroupAvailable qua UserDefaults(suiteName:) có thể non-nil dù thiếu quyền -> widget hiện
  sai trạng thái thay vì cảnh báo cấu hình. → kiểm bằng FileManager.containerURL.
- P1b: workflow TIPA không ký widget appex -> không chạy trên máy bắt buộc chữ ký. → ldid mọi *.appex.
- P2: thiếu containerBackground(for:.widget) iOS 17. → áp khi iOS 17+, giữ view iOS 16.
→ 6f6aac5

## Vòng 2 — 6f6aac5: **0 finding** (hội tụ)
"Improves App Group detection, adds ad-hoc signing for embedded extensions, preserves iOS 16 while
adopting iOS 17 widget background. No actionable regressions via static review. Device/macOS packaging unverified."

**GIỚI HẠN:** cần App Group entitlement (chủ dự án) cho CẢ app+widget để đọc dữ liệu thật.
Parse-only Linux — render widget + App Group CHỜ kiểm thử thiết bị thật.
