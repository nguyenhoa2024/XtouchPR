# Review — BGTaskScheduler (ceb5d98 → 2f2fae0)

App-level: chạy nền cho Scheduler. 6 vòng vá → hội tụ.

- V1 ceb5d98: 3×P1 + 1×P2 (cổng license nền; hoàn tất trùng khi expiration; đọc tasks off-main; lịch dùng deadline cũ) → 2f1fc09
- V2 2f1fc09: 1×P1 (submit async chạy sau setTaskCompleted → đứt chuỗi) → a74096e
- V3 a74096e: 1×P1 (expiration chờ main/submit → quá hạn bị kill) → ef80de8
- V4 ef80de8: 1×P1 (expiration hoàn tất mà chưa chắc có lượt kế) → 0813bca
- V5 0813bca: 1×P2 (fallback vẫn async-to-main) → 4817383 (fallback ĐỒNG BỘ)
- V6 4817383: 1×P2 (không hủy fallback khi hết tác vụ → đánh thức thừa) → 2f2fae0
- V7 2f2fae0: **0 finding** (hội tụ)

"Correctly cancels pending refresh when no enabled tasks/background disabled/eligibility expired.
Preserves scheduling for eligible tasks, limits cancellation to scheduler's identifier. No regressions
by static review; iOS runtime behavior not tested."

**Lưu ý:** logic test/parse Linux; hành vi nền thật (BGTaskScheduler) chờ thiết bị + chủ dự án bật capability.
