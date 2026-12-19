# Review — Script Scheduler (201c6d5 → 8d1832c)

App-level: lập lịch chạy script (Scheduler.swift/SchedulerPanel.swift + MocShared + Automation.run completion + Moc.swift lifecycle).

## Vòng 1 — 201c6d5: 2×P1 + 2×P2
- P1a: task chu kỳ mới chạy ngay (dueTaskIndex truyền sai `now`). → hợp nhất hàm `deadline(base)`.
- P1b: scheduler chạy trước khi xác minh xong / khi mất mạng. → reconcile theo active&&!busy&&!awaitingNetwork&&foreground.
- P2a: lưu sửa task đè metadata chạy đang sống. → merge chỉ trường người dùng.
- P2b: next-run hiển thị/dispatch không nhất quán khi quá hạn. → dùng chung `deadline`.
→ ca0c2cc

## Vòng 2 — ca0c2cc: 1×P1 + 1×P2
- P1: foreground có license vẫn chạy trước xác minh (submit async). → stop() trước Task.
- P2: createdAt đặt lúc mở sheet, không phải lúc lưu. → neo createdAt lúc append.
→ 6bbc5dc

## Vòng 3 — 6bbc5dc: 1×P1
- P1: self.phase chụp cũ sau await → reconcile khởi động lại dù đã vào nền. → bỏ reconcile trong Task, dựa observer.
→ 83456f5

## Vòng 4 — 83456f5: 1×P2
- P2: SwiftUI gộp busy true→false → observer không chạy → scheduler kẹt dừng sau check nhanh. → thêm checkTick.
→ d1d7351

## Vòng 5 — d1d7351: 1×P2
- P2: bỏ observer busy làm xác minh THỦ CÔNG chạy script khi đang kiểm. → stop() ngay đầu submit().
→ 8d1832c

## Vòng 6 — 8d1832c: **0 finding** (hội tụ)
"Stops the scheduler before manual license verification; checkTick reconciles afterward respecting foreground/verification. No regression via static review; runtime tests not performed."

**Lưu ý:** parse-only trên Linux (không build iOS). Hành vi runtime CHỜ kiểm thử thiết bị thật.
