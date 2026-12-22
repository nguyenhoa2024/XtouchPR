// tests/stopwait — StopWait (iOS/StopWait.swift): chờ trả lời quyền mà vẫn nghe Dừng; callback muộn hoặc gọi hai lần không gây hại.
import Foundation
func moc_host_should_stop() -> Int32 { 0 }
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
final class Flag: @unchecked Sendable { private let l = NSLock(); private var v = false; func set() { l.lock(); v = true; l.unlock() }; var on: Bool { l.lock(); defer { l.unlock() }; return v } }
func after(_ s: Double, _ f: @escaping @Sendable () -> Void) { DispatchQueue.global().asyncAfter(deadline: .now() + s, execute: f) }

check(StopWait.value({ (done: @escaping (Int) -> Void) in done(7); done(8) }) == 7, "trả lời ngay, lần gọi thứ hai bị bỏ")
check(StopWait.value({ (done: @escaping (Bool) -> Void) in after(0.25) { done(false) } }) == false, "trả lời muộn, giá trị false khác Dừng")
let stop = Flag(), late = Flag(), began = Date()
after(0.2) { stop.set() }
let none: Int? = StopWait.value(stopped: { stop.on }) { done in after(0.8) { done(1); late.set() } }
check(none == nil && Date().timeIntervalSince(began) < 0.6 && !late.on, "Dừng trước khi có trả lời")
Thread.sleep(forTimeInterval: 0.9); check(late.on, "callback muộn chạy an toàn")
let both: Int? = StopWait.value(stopped: { true }) { $0(1) }; check(both == nil, "đã Dừng thì câu trả lời đồng ý không còn hiệu lực")
print(fails == 0 ? "STOPWAIT OK" : "STOPWAIT FAIL \(fails)"); exit(fails == 0 ? 0 : 1)
