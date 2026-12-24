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
a.ran(at: back.addingTimeInterval(61)); check(a.anchor == nil && a.lastRunAt == back.addingTimeInterval(61) && a.deadline == back.addingTimeInterval(121), "chạy xong thì về mốc thường")
check(!a.followClock(now: back.addingTimeInterval(61.5)), "đồng hồ chạy tới: không đụng")
// sửa lịch lúc 12:00 thành hằng ngày 11:00: lần đầu là 11:00 hôm sau, không chạy bù
let noon = cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 12))!
var d = ScheduledTask(); d.createdAt = noon.addingTimeInterval(-86_400 * 3); d.ran(at: noon.addingTimeInterval(-7200))
let daily = TaskTrigger(kind: .daily, hour: 11, minute: 0); d.reschedule(daily, enabled: true, now: noon)
check(d.trigger.deadline(base: d.base, calendar: cal) == noon.addingTimeInterval(23 * 3600) && d.lastRunAt == noon.addingTimeInterval(-7200), "lịch mới có hiệu lực từ lúc lưu, lịch sử còn nguyên")
let kept = d.base; d.reschedule(daily, enabled: true, now: noon.addingTimeInterval(600)); check(d.base == kept, "lưu mà không đổi lịch: mốc giữ nguyên")
d.reschedule(daily, enabled: false, now: noon.addingTimeInterval(700)); check(d.base == kept && !d.enabled, "tắt: mốc giữ nguyên")
d.reschedule(daily, enabled: true, now: noon.addingTimeInterval(86_400 * 5)); check(d.trigger.deadline(base: d.base, calendar: cal) > noon.addingTimeInterval(86_400 * 5), "bật lại sau nhiều ngày: không chạy bù ngay")
var h = ScheduledTask(); h.createdAt = noon.addingTimeInterval(-3590); var other = h.trigger; other.hour = 3; h.reschedule(other, enabled: true, now: noon); check(h.deadline == noon.addingTimeInterval(10), "đổi trường không dùng tới: lịch giữ nguyên")
let old = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"cũ","script":"x","trigger":{"kind":0,"intervalSeconds":60,"hour":9,"minute":0},"enabled":true,"createdAt":0,"lastMessage":""}"#
check((try? JSONDecoder().decode(ScheduledTask.self, from: Data(old.utf8)))?.anchor == nil && (try? JSONDecoder().decode(ScheduledTask.self, from: Data(old.utf8)))?.name == "cũ", "đọc được dữ liệu lịch của bản trước")
print(fails == 0 ? "LOGBUFFER OK" : "LOGBUFFER FAIL \(fails)"); exit(fails == 0 ? 0 : 1)
