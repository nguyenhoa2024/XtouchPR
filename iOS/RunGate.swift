import Foundation

/// Cổng chạy script: mỗi lúc một lần chạy, giữ chỗ TRƯỚC khi nạp mã. Cờ Dừng/Tạm dừng nằm cùng khoá với trạng thái nên yêu cầu tới lúc nào
/// (đang nạp, đang chờ os.restart, đang chạy) cũng có hiệu lực với đúng lần chạy đó. Foundation thuần — tests/rungate.
final class RunGate {
    enum Entry: Equatable { case go, busy, stopped }
    private enum Phase { case idle, loading, running }

    private let lock = NSLock()
    private var phase = Phase.idle, stop = false, pause = false, stops = 0
    private func locked<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }

    var stopRequested: Bool { locked { stop } }
    var pauseRequested: Bool { locked { pause } }
    var busy: Bool { locked { phase != .idle } }
    /// Số lần yêu cầu Dừng. Nơi tự nạp mã rồi mới xin chạy (Web Control) chụp số này trước khi nạp và đưa lại cho `enter`.
    var ticket: Int { locked { stops } }

    func requestStop() { locked { stop = true; stops += 1 } }

    /// true = đã đổi. Chỉ tạm dừng được khi có lần chạy (kể cả đang nạp: script sẽ chờ ngay ở điểm kiểm đầu tiên).
    func setPaused(_ on: Bool) -> Bool {
        locked {
            guard phase != .idle || !on, pause != on else { return false }
            pause = on
            return true
        }
    }

    /// Giữ chỗ để nạp mã; xoá cờ của lần chạy trước. false = đang có lần chạy khác.
    func reserve() -> Bool {
        locked {
            guard phase == .idle else { return false }
            phase = .loading; stop = false; pause = false
            return true
        }
    }

    /// Xin chạy. `held`: chỗ đã giữ từ trước (vừa nạp xong, hoặc os.restart) — cờ Dừng/Tạm dừng đặt trong lúc chờ được giữ nguyên, đã có Dừng thì
    /// trả chỗ và không chạy. `since`: `ticket` chụp trước khi nạp mã.
    func enter(held: Bool, since: Int? = nil) -> Entry {
        locked {
            guard held || phase == .idle else { return .busy }
            if held ? stop : (since.map { $0 != stops } ?? false) {
                phase = .idle; pause = false
                return .stopped
            }
            if !held { stop = false; pause = false }
            phase = .running
            return .go
        }
    }

    /// Kết thúc hoặc bỏ lần chạy.
    func leave() { locked { phase = .idle; pause = false } }
}
