// tests/logbuffer — LogBuffer (iOS/LogBuffer.swift) và mô hình lịch (iOS/ScheduledTask.swift).
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }

var b = LogBuffer(maxLines: 1000, maxBytes: 1 << 20)
for i in 0 ..< 3000 { b.append(["dòng \(i)"]) }
check(b.lines.count == 1000 && b.lines.first == "dòng 2000" && b.lines.last == "dòng 2999", "trần số dòng")
let long = String(repeating: "x", count: 300_000); for _ in 0 ..< 50 { b.append([long]) }
check(b.lines.reduce(0) { $0 + $1.utf8.count } <= 1 << 20 && b.lines.count == 3, "trần dung lượng: \(b.lines.count)")
b.append([String(repeating: "y", count: 3 << 20)]); check(b.lines.count == 1, "dòng mới nhất luôn còn, dù vượt trần"); b.append(["a", "b"]); check(b.lines == ["a", "b"], "dòng quá dài bị bỏ trước")
b.append((0 ..< 5000).map(String.init)); check(b.lines.count == 1000 && b.lines.last == "4999", "một lô lớn hơn trần"); b.removeAll(); check(b.lines.isEmpty, "xoá")
check("ngắn".withCString { LogBuffer.line($0) } == "ngắn", "dòng thường giữ nguyên")
for limit in 9 ... 14 { let s = "ăâêôơư😀đđđđ".withCString { LogBuffer.line($0, limit: limit) }; check(!s.contains("\u{FFFD}") && s.contains("byte") && s.utf8.count < 60, "cắt đúng ranh giới ở \(limit): \(s)") }

check(LogBuffer.row("ế\n x") == "ế\n x" && LogBuffer.row(String(repeating: "ế", count: 1333)).utf8.count == 3999 && LogBuffer.row(String(repeating: "x", count: 200_000)).utf8.count < 2100 && LogBuffer.row(String(repeating: "x", count: 200_000)).contains("200000"), "a row of a list is short")
// ---- lịch
var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
let t0 = Date(timeIntervalSince1970: 1_800_000_000)
var a = ScheduledTask(); a.createdAt = t0; a.trigger = .init(kind: .interval, intervalSeconds: 60)
a.ran(at: t0); check(a.deadline == t0.addingTimeInterval(60), "chu kỳ")
let back = t0.addingTimeInterval(-3600); check(a.followClock(now: back) && a.deadline == back.addingTimeInterval(60) && !a.followClock(now: back), "vặn lùi một giờ: vẫn chờ 60 giây")
a.ran(at: back.addingTimeInterval(61)); check(a.lastRunAt == back.addingTimeInterval(61) && a.deadline == back.addingTimeInterval(120), "noticed one second late: the next one keeps its planned time")
check(!a.followClock(now: back.addingTimeInterval(61.5)), "đồng hồ chạy tới: không đụng")
// "every minute" does not drift: each run is noticed 0.1 to 1 s late, the planned times stay on the minute
var e = ScheduledTask(); e.createdAt = t0; e.trigger = .init(kind: .interval, intervalSeconds: 60)
for n in 1 ... 100 { let late = 0.1 + Double(n % 10) / 10; check(e.deadline == t0.addingTimeInterval(Double(60 * n)), "cycle \(n) is planned on the minute"); e.ran(at: e.deadline.addingTimeInterval(late)) }
check(e.lastRunAt == t0.addingTimeInterval(6000.1) && e.deadline == t0.addingTimeInterval(6060), "the time of the run itself is kept for the list")
e.ran(at: e.deadline.addingTimeInterval(29.9)); check(e.deadline == t0.addingTimeInterval(6120), "late by less than half a cycle: planned time kept")
e.ran(at: e.deadline.addingTimeInterval(30)); check(e.anchor == nil && e.deadline == t0.addingTimeInterval(6210), "late by half a cycle or more (engine busy, application closed): counted from the run, no two runs close together")
e.ran(at: e.deadline.addingTimeInterval(7200)); check(e.deadline == t0.addingTimeInterval(6210 + 7200 + 60), "a missed stretch: one run, then a whole cycle")
var e2 = e; e2.ran(at: e.deadline.addingTimeInterval(0.5)); let planned = e2.deadline
check(e2.anchor != nil && !e2.followClock(now: e2.lastRunAt!), "a planned time in the past is not a clock that was set back")
if let d2 = try? JSONDecoder().decode(ScheduledTask.self, from: JSONEncoder().encode(e2)) { check(abs(d2.deadline.timeIntervalSince(planned)) < 0.001, "the planned time survives saving") } else { check(false, "saving") }
// sửa lịch lúc 12:00 thành hằng ngày 11:00: lần đầu là 11:00 hôm sau, không chạy bù
let noon = cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 12))!
var d = ScheduledTask(); d.createdAt = noon.addingTimeInterval(-86_400 * 3); d.ran(at: noon.addingTimeInterval(-7200))
let daily = TaskTrigger(kind: .daily, hour: 11, minute: 0); d.reschedule(daily, enabled: true, now: noon)
check(d.trigger.deadline(base: d.base, calendar: cal) == noon.addingTimeInterval(23 * 3600) && d.lastRunAt == noon.addingTimeInterval(-7200), "lịch mới có hiệu lực từ lúc lưu, lịch sử còn nguyên")
let kept = d.base; d.reschedule(daily, enabled: true, now: noon.addingTimeInterval(600)); check(d.base == kept, "lưu mà không đổi lịch: mốc giữ nguyên")
d.reschedule(daily, enabled: false, now: noon.addingTimeInterval(700)); check(d.base == kept && !d.enabled, "tắt: mốc giữ nguyên")
d.reschedule(daily, enabled: true, now: noon.addingTimeInterval(86_400 * 5)); check(d.trigger.deadline(base: d.base, calendar: cal) > noon.addingTimeInterval(86_400 * 5), "bật lại sau nhiều ngày: không chạy bù ngay")
var h = ScheduledTask(); h.createdAt = noon.addingTimeInterval(-3590); var other = h.trigger; other.hour = 3; h.reschedule(other, enabled: true, now: noon); check(h.deadline == noon.addingTimeInterval(10), "đổi trường không dùng tới: lịch giữ nguyên")
// a daily task that was missed for a day: the run that makes up for it shortly before today's hour stands for today's run too
let nine = TaskTrigger(kind: .daily, hour: 9, minute: 0), day0 = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 9))!
func at(_ day: Int, _ h: Int, _ m: Int = 0, _ s: Int = 0) -> Date { day0.addingTimeInterval(Double(day * 86_400 + (h - 9) * 3600 + m * 60 + s)) }
var m = ScheduledTask(); m.createdAt = at(-5, 9); m.trigger = nine; m.ran(at: at(0, 9, 0, 5))
check(m.deadline(calendar: cal) == at(1, 9), "a run at its hour: tomorrow")
check(m.deadline(calendar: cal) <= at(2, 8, 59, 50), "missed on day 1: due when the device is back on day 2")
var m1 = m; m1.ran(at: at(2, 8, 59, 50)); check(m1.deadline(calendar: cal) == at(3, 9), "made up ten seconds before the hour: not again at the hour")
var m2 = m; m2.ran(at: at(2, 8, 0, 1)); check(m2.deadline(calendar: cal) == at(3, 9), "made up within the hour before: not again")
var m3 = m; m3.ran(at: at(2, 7, 59)); check(m3.deadline(calendar: cal) == at(2, 9), "made up earlier than that: the run of day 1, today's follows at its hour")
var m4 = m; m4.ran(at: at(2, 10)); check(m4.deadline(calendar: cal) == at(3, 9), "made up after the hour: tomorrow")
var m5 = m; m5.ran(at: at(1, 9, 0, 1)); check(m5.deadline(calendar: cal) == at(2, 9), "the usual run a second late: tomorrow, nothing left out")
var m6 = ScheduledTask(); m6.createdAt = at(2, 8, 30); m6.trigger = nine; check(m6.deadline(calendar: cal) == at(2, 9), "made at 8:30: runs at 9")
var m7 = m; m7.ran(at: at(2, 8, 30)); m7.reschedule(TaskTrigger(kind: .daily, hour: 8, minute: 45), enabled: true, now: at(2, 8, 40)); check(m7.deadline(calendar: cal) == at(2, 8, 45), "another hour chosen after the run: that hour counts")
var m8 = m; m8.ran(at: at(2, 8, 30)); m8.enabled = false; m8.reschedule(nine, enabled: true, now: at(2, 8, 40)); check(m8.deadline(calendar: cal) == at(2, 9), "switched on again by the user: runs at its hour")
// the task that is due, and what keeps it waiting
var q1 = ScheduledTask(); q1.createdAt = t0; q1.trigger = .init(kind: .interval, intervalSeconds: 60)
var q2 = q1; q2.id = UUID(); q2.createdAt = t0.addingTimeInterval(-30); var q3 = q2; q3.id = UUID(); q3.createdAt = t0.addingTimeInterval(-300); q3.enabled = false
let late = t0.addingTimeInterval(90)
check(ScheduledTask.due([q1, q2, q3], now: late, engineBusy: false, recording: false) == 1, "the one that waits longest, not the one switched off")
check(ScheduledTask.due([q1, q2, q3], now: t0.addingTimeInterval(20), engineBusy: false, recording: false) == nil, "nothing is due")
check(ScheduledTask.due([q1, q2, q3], now: late, engineBusy: true, recording: false) == nil, "a script runs: it waits")
check(ScheduledTask.due([q1, q2, q3], now: late, engineBusy: false, recording: true) == nil, "touches are being recorded: it waits, the recording would hold the touches of the task")
// ---- the start-up script (iOS/StartupPlan.swift)
let era1 = "0A1B2C3D-0000-4000-8000-000000000001|/app/XtouchPR:12:1700000000:900", era2 = "0A1B2C3D-0000-4000-8000-000000000002|/app/XtouchPR:12:1700000000:900"
check(!StartupPlan.done(noted: nil, era: era1, keeper: "170000000012345") && !StartupPlan.done(noted: "", era: era1, keeper: "1"), "never ran")
check(!StartupPlan.done(noted: "170000000012345", era: era1, keeper: "170000000012345"), "the note of the version before (a keeper): once more after the update")
let noted = StartupPlan.mark(era: era1, keeper: "170000000012345")
check(StartupPlan.done(noted: noted, era: era1, keeper: "170000000099999"), "another keeper of the same start of the device (the service ended because nobody needed it): not again")
check(!StartupPlan.done(noted: noted, era: era2, keeper: "170000000099999"), "the device was switched off and on: again")
check(!StartupPlan.done(noted: noted, era: era1.replacingOccurrences(of: ":12:", with: ":13:"), keeper: "1"), "another version installed: again")
check(StartupPlan.mark(era: "", keeper: "7") == "7" && StartupPlan.done(noted: "7", era: "", keeper: "7") && !StartupPlan.done(noted: "7", era: "", keeper: "8"), "the system names no start: each keeper, as before")
check(StartupPlan.done(noted: "t1700000000|/a:1:2:3", era: "t1700000120|/a:1:2:3", keeper: "1") && !StartupPlan.done(noted: "t1700000000|/a:1:2:3", era: "t1700009000|/a:1:2:3", keeper: "1")
      && !StartupPlan.done(noted: "t1700000000|/a:1:2:3", era: "t1700000000|/a:1:2:4", keeper: "1") && !StartupPlan.done(noted: "tx|/a", era: "t5|/a", keeper: "1"), "start of the device known by its second only: a corrected clock is the same start")
var waited = 0.0, tries = 0, steps: [StartupPlan.Step] = []
while true { let s = StartupPlan.step(tries: tries, busy: waited < 20, wanted: true); steps.append(s); guard case .wait(let w) = s else { break }; waited += w; tries += 1 }
check(steps == [.wait(1), .wait(2), .wait(4), .wait(8), .wait(15), .run], "busy for 20 s at the start: asked again after 1, 2, 4, 8, 15 s, then it runs: \(steps)")
waited = 0; tries = 0; var last = StartupPlan.Step.drop
while true { last = StartupPlan.step(tries: tries, busy: true, wanted: true); guard case .wait(let w) = last else { break }; check(w >= 1 && w <= 30, "a wait of \(w)"); waited += w; tries += 1 }
check(last == .run && waited == 600 && tries == 24, "an engine that never gets free: asked a last time after ten minutes (\(waited) s, \(tries) waits), the refusal is shown")
check(StartupPlan.step(tries: 3, busy: true, wanted: false) == .drop && StartupPlan.step(tries: 0, busy: false, wanted: false) == .drop, "switched off, another script chosen or a newer start: dropped")
check(StartupPlan.step(tries: 0, busy: false, wanted: true) == .run && StartupPlan.wait(after: -1) == 1, "a free engine: at once")
let old = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"cũ","script":"x","trigger":{"kind":0,"intervalSeconds":60,"hour":9,"minute":0},"enabled":true,"createdAt":0,"lastMessage":""}"#
check((try? JSONDecoder().decode(ScheduledTask.self, from: Data(old.utf8)))?.anchor == nil && (try? JSONDecoder().decode(ScheduledTask.self, from: Data(old.utf8)))?.name == "cũ", "đọc được dữ liệu lịch của bản trước")
print(fails == 0 ? "LOGBUFFER OK" : "LOGBUFFER FAIL \(fails)"); exit(fails == 0 ? 0 : 1)
