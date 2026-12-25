// tests/autosample — mã Lua có sẵn của màn hình Tự động hóa (iOS/AutomationSample.swift) + câu báo lỗi lịch nền. argv: gốc repo, thư mục ghi *.lua (tests/pickerrun chạy thật).
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let root = CommandLine.arguments[1], out = URL(fileURLWithPath: CommandLine.arguments[2])
func table(_ lang: String) -> [String: String] {
    let text = try! String(contentsOfFile: "\(root)/iOS/\(lang).lproj/Localizable.strings", encoding: .utf8)
    var t: [String: String] = [:]
    for l in text.split(separator: "\n") where l.hasPrefix("\"") {
        let p = l.dropFirst().dropLast(2).components(separatedBy: "\" = \"")
        if p.count == 2 { t[p[0]] = p[1].replacingOccurrences(of: "\\\"", with: "\"") }
    }
    return t
}
let o = AutomationSample.Words.original
check(AutomationSample.example(.local) == AutomationSample.example(o), "khoá = nguyên văn tiếng Việt")
check(AutomationSample.example(o).contains("sys.log('Màn hình: '..w..'x'..h)") && AutomationSample.example(o).hasPrefix("-- Ví dụ đầy đủ API:\n-- touch.tap(100, 200)            touch.swipe("), "giữ nguyên ví dụ cũ")
var seen = Set<String>(), tried = 0
for lang in ["vi", "en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "pt-BR", "ru", "fr", "de"] {
    let t = table(lang); tried += 1
    func word(_ k: String) -> String { check(t[k] != nil, "\(lang): \(k)"); return t[k] ?? "" }
    let w = AutomationSample.Words(title: word(o.title), screen: word(o.screen), found: word(o.found), missing: word(o.missing), shot: word(o.shot))
    seen.insert(AutomationSample.example(w) + AutomationSample.snapshot(w))
    try! AutomationSample.example(w).write(to: out.appendingPathComponent("sample-\(lang).lua"), atomically: true, encoding: .utf8)
    try! AutomationSample.snapshot(w).write(to: out.appendingPathComponent("shot-\(lang).lua"), atomically: true, encoding: .utf8)
}
check(seen.count == tried && tried >= 11, "every language gives a sample of its own")
let nasty = AutomationSample.Words(title: "a\nerror('x')", screen: "it's \\ ", found: "\n", missing: "\0]]", shot: "'..error('x')..'")
try! (AutomationSample.example(nasty) + "\n" + AutomationSample.snapshot(nasty)).write(to: out.appendingPathComponent("sample-nasty.lua"), atomically: true, encoding: .utf8)
try! "assert(\(AutomationSample.quote("a'b\\c\nd\r\0e")) == 'a\\39b\\92c\\10d\\13\\0e')".write(to: out.appendingPathComponent("quote.lua"), atomically: true, encoding: .utf8)
try! AutomationSample.ocr.write(to: out.appendingPathComponent("ocr.lua"), atomically: true, encoding: .utf8)

// chạm nhanh
check(AutomationSample.tap("120", " 33.5 ") == "touch.tap(120.0, 33.5)", "toạ độ")
for bad in ["nan", "NaN", "inf", "-inf", "infinity", "1e999", "-1e999", "", " ", "x", "1,5", "12)os.exit("] { check(AutomationSample.tap(bad, "1") == nil && AutomationSample.tap("1", bad) == nil, "phải từ chối \(bad)") }
check(!AutomationSample.invalid("", " ") && !AutomationSample.invalid("5", "") && AutomationSample.invalid("5", "nan") && AutomationSample.invalid("1e999", ""), "báo lỗi khi đã gõ sai, không báo khi còn trống")

// lỗi gửi lịch nền
let r = (1 ... 4).map { BackgroundSubmission.reason(domain: "BGTaskSchedulerErrorDomain", code: $0, text: "gốc") }
check(Set(r).count == 4 && r[3] == "gốc" && BackgroundSubmission.reason(domain: "x", code: 1, text: "gốc") == "gốc", "lý do theo mã: \(r)")
print(fails == 0 ? "AUTOSAMPLE OK" : "AUTOSAMPLE FAIL \(fails)")
exit(fails == 0 ? 0 : 1)
