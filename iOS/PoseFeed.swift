import Foundation

/// Hàng đợi sự kiện chạm cho touch.show_pose phía luồng engine (thuần Foundation — test thật trên Linux, tests/posefeed).
/// Kiểm bật/tắt TRƯỚC khi đẩy sang main và GỘP các move liên tiếp của cùng ngón (chỉ giữ toạ độ mới nhất, tối đa một
/// closure move đang chờ mỗi ngón) — vòng move dày không dồn hàng đợi main, kể cả khi đang tắt (review Codex R9-07).
/// down/up giữ đúng thứ tự: move đang chờ của ngón đó được mang theo và áp TRƯỚC down/up trong cùng closure.
/// Mỗi ngón có THẾ HỆ tăng ở down/up/tắt: closure drain cũ chỉ lấy move cùng thế hệ, không "ăn" move của cử chỉ sau
/// (review Codex R10-03). `sink` (vẽ) và `dispatch` (mặc định main.async) thay được để test.
final class MocPoseFeed {
    typealias Sink = (_ phase: Int, _ finger: Int, _ x: Double, _ y: Double) -> Void
    static let shared = MocPoseFeed()

    private let lock = NSLock()
    private var on = false
    private var generation: [Int: UInt64] = [:]
    private var pendingMove: [Int: (x: Double, y: Double, gen: UInt64)] = [:]
    private var sink: Sink = { _, _, _, _ in }
    private let dispatch: (@escaping () -> Void) -> Void

    init(dispatch: @escaping (@escaping () -> Void) -> Void = { DispatchQueue.main.async(execute: $0) }) {
        self.dispatch = dispatch
    }

    func setSink(_ newSink: @escaping Sink) { lock.lock(); sink = newSink; lock.unlock() }

    func setEnabled(_ value: Bool) {
        lock.lock(); on = value
        if !value {
            pendingMove.removeAll()
            for key in generation.keys { generation[key]! &+= 1 }
        }
        lock.unlock()
    }

    /// phase 0 = down, 1 = move, 2 = up.
    func post(phase: Int, finger: Int, x: Double, y: Double) {
        lock.lock()
        guard on else { lock.unlock(); return }
        let out = sink
        if phase == 1 {
            let gen = generation[finger, default: 0]
            let scheduled = pendingMove[finger]?.gen == gen
            pendingMove[finger] = (x, y, gen)
            lock.unlock()
            if !scheduled { dispatch { self.drainMove(finger, gen) } }
            return
        }
        let carried = pendingMove.removeValue(forKey: finger)
        generation[finger, default: 0] &+= 1
        lock.unlock()
        dispatch {
            if let carried { out(1, finger, carried.x, carried.y) }
            out(phase, finger, x, y)
        }
    }

    private func drainMove(_ finger: Int, _ gen: UInt64) {
        lock.lock()
        guard let move = pendingMove[finger], move.gen == gen else { lock.unlock(); return }
        pendingMove[finger] = nil
        let out = sink
        lock.unlock()
        out(1, finger, move.x, move.y)
    }
}
