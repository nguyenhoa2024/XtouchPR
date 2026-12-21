// tests/posefeed — MocPoseFeed (iOS/PoseFeed.swift) chạy THẬT trên Linux: gộp move, thứ tự down/up,
// thế hệ theo ngón (R10-03), tắt không xếp hàng (R9-07). "main bận" được mô phỏng bằng hàng đợi thủ công.
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }

var queue: [() -> Void] = []
var events: [String] = []
func drain() { while !queue.isEmpty { queue.removeFirst()() } }
func feed() -> MocPoseFeed {
    let f = MocPoseFeed(dispatch: { queue.append($0) })
    f.setSink { p, fi, x, y in events.append("\(p) f\(fi) \(Int(x)),\(Int(y))") }
    return f
}

// R10-03: down, move A, up, down, move B khi main đang bận
do {
    queue = []; events = []
    let f = feed(); f.setEnabled(true)
    f.post(phase: 0, finger: 1, x: 0, y: 0)
    f.post(phase: 1, finger: 1, x: 10, y: 10)       // A
    f.post(phase: 2, finger: 1, x: 11, y: 11)
    f.post(phase: 0, finger: 1, x: 50, y: 50)
    f.post(phase: 1, finger: 1, x: 60, y: 60)       // B
    drain()
    check(events == ["0 f1 0,0", "1 f1 10,10", "2 f1 11,11", "0 f1 50,50", "1 f1 60,60"], "thế hệ theo ngón: \(events)")
}
// gộp move: 1000 move liên tiếp -> 1 closure, toạ độ cuối
do {
    queue = []; events = []
    let f = feed(); f.setEnabled(true)
    f.post(phase: 0, finger: 2, x: 0, y: 0)
    for i in 1...1000 { f.post(phase: 1, finger: 2, x: Double(i), y: Double(i)) }
    check(queue.count == 2, "gộp move: \(queue.count) closure")
    drain()
    check(events == ["0 f2 0,0", "1 f2 1000,1000"], "move cuối: \(events)")
}
// tắt: không xếp hàng; tắt khi đang có move chờ -> drain cũ không vẽ
do {
    queue = []; events = []
    let f = feed()
    for i in 0..<500 { f.post(phase: 1, finger: 3, x: Double(i), y: 0) }
    check(queue.isEmpty, "tắt: không xếp hàng")
    f.setEnabled(true)
    f.post(phase: 0, finger: 3, x: 1, y: 1)
    f.post(phase: 1, finger: 3, x: 2, y: 2)
    f.setEnabled(false)
    f.setEnabled(true)
    f.post(phase: 1, finger: 3, x: 9, y: 9)          // thế hệ mới -> closure riêng
    drain()
    check(events == ["0 f3 1,1", "1 f3 9,9"], "tắt huỷ move chờ: \(events)")
}
// nhiều ngón độc lập
do {
    queue = []; events = []
    let f = feed(); f.setEnabled(true)
    f.post(phase: 0, finger: 1, x: 1, y: 1); f.post(phase: 0, finger: 2, x: 2, y: 2)
    f.post(phase: 1, finger: 1, x: 5, y: 5); f.post(phase: 1, finger: 2, x: 6, y: 6)
    f.post(phase: 2, finger: 1, x: 5, y: 5)
    drain()
    // thứ tự giữa CÁC ngón có thể khác (ngón độc lập); thứ tự TRONG mỗi ngón phải giữ nguyên
    check(events.filter { $0.contains("f1") } == ["0 f1 1,1", "1 f1 5,5", "2 f1 5,5"], "ngón 1: \(events)")
    check(events.filter { $0.contains("f2") } == ["0 f2 2,2", "1 f2 6,6"], "ngón 2: \(events)")
}
// đa luồng: post từ luồng khác với dispatch thật vào hàng đợi có khoá (không crash, không mất up)
do {
    let ql = NSLock(); var q2: [() -> Void] = []; var ev2: [String] = []
    let f = MocPoseFeed(dispatch: { c in ql.lock(); q2.append(c); ql.unlock() })
    f.setSink { p, fi, _, _ in ev2.append("\(p)f\(fi)") }
    f.setEnabled(true)
    let g = DispatchGroup()
    for t in 0..<4 {
        g.enter()
        Thread.detachNewThread {
            for i in 0..<2000 { f.post(phase: i % 50 == 0 ? 0 : (i % 50 == 49 ? 2 : 1), finger: t, x: Double(i), y: 0) }
            g.leave()
        }
    }
    g.wait()
    ql.lock(); let all = q2; ql.unlock()
    all.forEach { $0() }
    for t in 0..<4 {
        check(ev2.filter { $0 == "0f\(t)" }.count == 40 && ev2.filter { $0 == "2f\(t)" }.count == 40, "đa luồng ngón \(t)")
    }
}

if fails == 0 { print("POSEFEED OK") } else { print("POSEFEED FAIL (\(fails))"); exit(1) }
