// tests/rungate — cổng chạy script (iOS/RunGate.swift) chạy THẬT trên Linux: giữ chỗ trước khi nạp mã, Dừng/Tạm dừng tới lúc đang nạp, os.restart.
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }

let g = RunGate()
check(!g.busy && !g.stopRequested && !g.pauseRequested, "ban đầu rảnh")
// chạy thẳng
check(g.enter(held: false) == .go && g.busy, "nhận lần chạy")
check(g.enter(held: false) == .busy && !g.reserve(), "một script mỗi lúc")
g.requestStop(); check(g.stopRequested, "cờ Dừng tới engine")
g.leave(); check(!g.busy, "rảnh lại")
check(g.enter(held: false) == .go && !g.stopRequested, "cờ Dừng cũ không ảnh hưởng lần chạy mới"); g.leave()
// nạp rồi chạy
check(g.reserve() && g.busy && !g.reserve() && g.enter(held: false) == .busy, "đang nạp đã giữ chỗ")
check(g.enter(held: true) == .go && g.busy, "nạp xong thì chạy"); g.leave()
// Dừng lúc đang nạp
g.requestStop(); check(g.reserve() && !g.stopRequested, "Dừng bấm trước khi giữ chỗ không tính")
g.requestStop(); check(g.enter(held: true) == .stopped && !g.busy && g.stopRequested, "Dừng lúc đang nạp huỷ lần chạy và trả chỗ")
check(g.reserve() && g.enter(held: true) == .go, "lần sau chạy bình thường"); g.leave()
// Tạm dừng lúc đang nạp được giữ; không có lần chạy thì không bật được
check(!g.setPaused(true) && !g.setPaused(false), "không có gì để tạm dừng")
check(g.reserve() && g.setPaused(true) && !g.setPaused(true) && g.enter(held: true) == .go && g.pauseRequested, "giữ Tạm dừng qua lúc nạp")
check(g.setPaused(false) && !g.pauseRequested, "tiếp tục"); g.leave()
check(g.reserve() && g.setPaused(true), "tạm dừng khi nạp"); g.requestStop()
check(g.enter(held: true) == .stopped && !g.pauseRequested, "Dừng thắng Tạm dừng")
// os.restart: chỗ vẫn giữ, Dừng trong lúc chờ có hiệu lực
check(g.enter(held: false) == .go && g.enter(held: true) == .go && g.busy, "chạy lại"); g.requestStop()
check(g.enter(held: true) == .stopped && !g.busy, "Dừng trong lúc chờ chạy lại")
// tự nạp rồi mới xin chạy (Web Control)
var t = g.ticket; check(g.enter(held: false, since: t) == .go, "không có Dừng"); g.leave()
t = g.ticket; g.requestStop(); check(g.enter(held: false, since: t) == .stopped && !g.busy, "Dừng lúc đang nạp")
check(g.enter(held: false, since: g.ticket) == .go && !g.stopRequested, "lần sau"); 
check(g.enter(held: false, since: g.ticket) == .busy, "bận vẫn là bận"); g.leave()

// Nhiều luồng cùng xin: đúng một lần chạy mỗi lúc; Dừng tới bất kỳ lúc nào giữa giữ chỗ và chạy đều không bị mất.
let gate = RunGate(), lock = NSLock()
var inside = 0, worst = 0, ran = 0, dropped = 0, missed = 0
DispatchQueue.concurrentPerform(iterations: 8) { n in
    for i in 0 ..< 4000 {
        guard gate.reserve() else { continue }
        let stop = (i + n) % 3 == 0
        if stop { gate.requestStop() }
        switch gate.enter(held: true) {
        case .go:
            lock.lock(); inside += 1; worst = max(worst, inside); ran += 1; if stop { missed += 1 }; lock.unlock()
            lock.lock(); inside -= 1; lock.unlock()
            gate.leave()
        case .stopped: lock.lock(); dropped += 1; lock.unlock()
        case .busy: check(false, "đã giữ chỗ mà bận")
        }
    }
}
check(worst == 1 && missed == 0 && ran > 0 && dropped > 0 && !gate.busy, "đồng thời: worst=\(worst) missed=\(missed) ran=\(ran) dropped=\(dropped)")
print(fails == 0 ? "RUNGATE OK" : "RUNGATE FAIL \(fails)")
exit(fails == 0 ? 0 : 1)
