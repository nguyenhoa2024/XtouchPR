// Shared copy of the journal (iOS/JournalExport.swift): every event the app records, no file names leaked, no unknown lines exported.
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
let source = CommandLine.arguments[1]                       // the iOS folder: every sentence passed to journal.record must be in the list
let events = JournalExport.keys.map(JournalExport.Event.init).sorted { ($0.shown == nil ? 0 : 1) < ($1.shown == nil ? 0 : 1) }
func out(_ body: String) -> String { JournalExport.text(["không phải giờ · " + body], events: events) }
check(out("Đã di chuyển 3 mục") == "Đã di chuyển 3 mục" && out("Đã tạo liên kết") == "Đã tạo liên kết" && out("Đã lưu script") == "Đã lưu script", "câu có số đếm và câu thường")
check(out("Đã tải bí mật · 2026.zip") == "Đã tải …" && out("Đã cài gói A, B") == "Đã cài gói …" && out("Đã lưu kết quả.txt") == "Đã lưu …", "tên tệp không được xuất")
check(out("mật khẩu là 123").isEmpty && out("Đã di chuyển ba mục").isEmpty && JournalExport.text(["Đã nén ZIP"], events: events).isEmpty, "dòng lạ")
let call = try! NSRegularExpression(pattern: #"journal\.record\((.*)$"#), word = try! NSRegularExpression(pattern: #"tr\("((?:[^"\\]|\\.)*)"\)"#)
var seen = 0
for f in try! FileManager.default.contentsOfDirectory(atPath: source) where f.hasSuffix(".swift") {
    let s = try! String(contentsOfFile: source + "/" + f, encoding: .utf8)
    for l in s.components(separatedBy: "\n") {
        guard let m = call.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)), let r = Range(m.range(at: 1), in: l) else { continue }
        var depth = 1, rest = ""                               // only the argument of journal.record, not the rest of the same line
        for c in l[r] { if c == "(" { depth += 1 } else if c == ")" { depth -= 1; if depth == 0 { break } }; rest.append(c) }
        for k in word.matches(in: rest, range: NSRange(rest.startIndex..., in: rest)) {
            let key = String(rest[Range(k.range(at: 1), in: rest)!]); seen += 1
            check(JournalExport.keys.contains(key), "\(f): “\(key)” không có trong JournalExport.keys")
        }
    }
}
check(seen >= 20, "chỉ thấy \(seen) câu nhật ký")
print(fails == 0 ? "JOURNAL OK" : "JOURNAL: \(fails) lỗi"); exit(fails == 0 ? 0 : 1)
