import Foundation
import Dispatch

/// Hợp đồng chờ hộp thoại của engine (sys.alert / dialog.alert / dialog.prompt / sys.input_box / dialog.input) — R11-05:
/// - `timeoutMs > 0`: tự đóng ĐÚNG hạn script yêu cầu (engine nhận 0..86400 giây) — không còn trần cứng 5 phút cắt sớm.
/// - `timeoutMs == 0`: KHÔNG tự đóng (như bản gốc). Chỉ kết thúc khi người dùng chọn, script bị dừng, hoặc hộp đã rời
///   màn hình mà không có lựa chọn nào (`isGone`, do bộ theo dõi trên main báo) — thay cho trần 300 giây cũ.
/// - Mỗi lần chờ semaphore bị chặn bởi hạn gần nhất (bước kiểm ≤ `pollMs`), nên dừng script phản hồi nhanh.
/// Kết quả phân biệt rõ: chọn (`signaled`), dừng script (`stopped`), hết hạn (`timedOut`), hộp biến mất (`dismissed`).
enum DialogWait {
    enum End: Equatable { case signaled, stopped, timedOut, dismissed }

    /// Thời gian chờ thêm khi hộp đã rời màn hình: UIKit gọi handler của nút SAU khi hộp đóng, lựa chọn có thể tới muộn.
    static let dismissGraceMs = 500

    static func wait(_ sem: DispatchSemaphore, timeoutMs: Int, pollMs: Int = 100,
                     shouldStop: () -> Bool, isGone: () -> Bool, onEnd: () -> Void) -> End {
        let soft: DispatchTime? = timeoutMs > 0 ? .now() + .milliseconds(timeoutMs) : nil
        while true {
            var step = DispatchTime.now() + .milliseconds(max(1, pollMs))
            if let soft, soft < step { step = soft }
            if sem.wait(timeout: step) == .success { return .signaled }
            if let soft, DispatchTime.now() >= soft {
                onEnd()
                // Người dùng có thể vừa bấm đúng lúc hết hạn: ưu tiên lựa chọn đã có.
                return sem.wait(timeout: .now()) == .success ? .signaled : .timedOut
            }
            if shouldStop() { onEnd(); return .stopped }
            if isGone() {
                // Ân hạn chờ handler nút tới muộn: KHÔNG vượt hạn tự đóng và vẫn kiểm dừng script mỗi bước (R12-06).
                let graceCap = DispatchTime.now() + .milliseconds(dismissGraceMs)
                let graceEnd = soft.map { min($0, graceCap) } ?? graceCap
                while DispatchTime.now() < graceEnd {
                    var g = DispatchTime.now() + .milliseconds(max(1, pollMs))
                    if graceEnd < g { g = graceEnd }
                    if sem.wait(timeout: g) == .success { return .signaled }
                    if shouldStop() { onEnd(); return .stopped }
                }
                if let soft, DispatchTime.now() >= soft {
                    onEnd()
                    return sem.wait(timeout: .now()) == .success ? .signaled : .timedOut
                }
                return sem.wait(timeout: .now()) == .success ? .signaled : .dismissed
            }
        }
    }
}

/// Who draws a message box of a script.
enum AlertWay {
    /// true: an alert of iOS itself, as in the original. Only there the keyboard is open as soon as the box is seen: the helper process has none and has to ask for the text with a second box.
    /// It has room for three buttons and two fields. On a locked display it would wait unseen. `missed`: seconds since it last did not come (the application did not answer), nil = never.
    static func real(buttons: Int, fields: Int, locked: Bool, missed: Double?) -> Bool {
        (1...2).contains(fields) && (1...3).contains(buttons) && !locked && (missed ?? .infinity) >= 60
    }
}

/// Cờ "hộp thoại đã rời màn hình" dùng chung giữa main (bộ theo dõi ghi) và luồng engine (đọc) — có khoá.
final class DialogPresence: @unchecked Sendable {
    private let lock = NSLock()
    private var goneFlag = false
    private var finishedFlag = false
    /// Số lần kiểm liên tiếp thấy hộp không còn hiển thị; cần ≥ 2 mới báo `gone` (tránh nhầm lúc đang chuyển cảnh).
    private var misses = 0

    var isGone: Bool { lock.lock(); defer { lock.unlock() }; return goneFlag }
    var isFinished: Bool { lock.lock(); defer { lock.unlock() }; return finishedFlag }

    /// Ghi nhận một lần kiểm từ main: `visible` = hộp còn được present. Trả true khi vừa chuyển sang `gone`.
    @discardableResult
    func observe(visible: Bool) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard !goneFlag, !finishedFlag else { return false }
        misses = visible ? 0 : misses + 1
        if misses >= 2 { goneFlag = true; return true }
        return false
    }

    /// Hộp đã bị giải phóng (tham chiếu yếu về nil) = chắc chắn không còn hiển thị -> `gone` ngay (R12-01).
    func markGone() {
        lock.lock(); defer { lock.unlock() }
        if !finishedFlag { goneFlag = true }
    }

    /// Luồng engine đã thôi chờ: bộ theo dõi ngừng lên lịch.
    func finish() { lock.lock(); finishedFlag = true; lock.unlock() }
}
