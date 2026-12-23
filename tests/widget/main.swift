// tests/widget — trạng thái engine của widget (MocWidget/EngineState.swift): thiếu/cũ không được nói là "rảnh", mọi trạng thái có biểu tượng và chữ riêng.
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let now = Date(timeIntervalSince1970: 1_000_000)
func s(_ age: TimeInterval, _ run: Bool = false, _ on: Bool = true) -> EngineState { EngineState(configured: on, updatedAt: now.addingTimeInterval(-age), engineRunning: run, now: now) }
check(s(0) == .idle && s(0, true) == .running && s(899) == .idle && s(899, true) == .running, "dữ liệu mới")
check(s(900) == .stale && s(900, true) == .stale && s(1e6, true) == .stale && s(-1) == .stale, "hết 15 phút hoặc đồng hồ lùi")
check(EngineState(configured: true, updatedAt: .distantPast, engineRunning: true, now: now) == .unknown, "chưa có dữ liệu")
check(s(0, true, false) == .unconfigured && EngineState(configured: false, updatedAt: .distantPast, engineRunning: false, now: now) == .unconfigured, "chưa có App Group")
let all = EngineState.allCases
check(Set(all.map(\.text)).count == all.count && all.allSatisfy { !$0.symbol.isEmpty && $0.spoken == "XtouchPR: " + $0.text && $0.short.hasPrefix("XtouchPR: ") }, "chữ riêng")
let idle = EngineState.idle
for x in [EngineState.unconfigured, .unknown, .stale] { check(x.symbol != idle.symbol && x.symbol != EngineState.running.symbol && !x.short.contains(idle.text), "\(x) khác rảnh/đang chạy") }
// ứng dụng cho widget đọc lại khi nội dung đổi, hoặc trước khi bản widget đang giữ hết hạn
var o = MocStatus(), n = MocStatus(); o.updatedAt = now.addingTimeInterval(-15); n.updatedAt = now
func reload(_ ago: TimeInterval) -> Bool { MocStatus.needsReload(old: o, new: n, last: now.addingTimeInterval(-ago)) }
check(!reload(0) && !reload(599) && reload(600) && reload(1e9) && reload(-60) && MocStatus.refreshEvery < EngineState.maxAge, "đọc lại trước hạn, không gọi liên tục, đồng hồ lùi")
n.engineRunning = true; check(reload(0), "nội dung đổi thì đọc lại ngay")
// trạng thái không đổi: không ghi lại ở mỗi nhịp 15 giây của bộ lập lịch, nhưng đủ thường để widget không gọi nó là cũ
func save(_ age: TimeInterval) -> Bool { var a = MocStatus(), b = MocStatus(); a.updatedAt = now; b.updatedAt = now.addingTimeInterval(age); return MocStatus.needsSave(old: a, new: b) }
check(!save(0) && !save(15) && !save(59) && save(60) && save(1e9) && save(-1) && MocStatus.refreshEvery + MocStatus.writeEvery + 15 < EngineState.maxAge, "ghi lại mỗi phút, ngay khi đồng hồ lùi")
var p = MocStatus(), q = MocStatus(); p.updatedAt = now; q.updatedAt = now; q.lastRunName = "a"; check(MocStatus.needsSave(old: p, new: q), "nội dung đổi thì ghi ngay")
print(fails == 0 ? "WIDGET OK" : "WIDGET FAIL \(fails)")
exit(fails == 0 ? 0 : 1)
