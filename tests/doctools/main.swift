// tests/doctools — DocumentTools (iOS/DocumentTools.swift) chạy THẬT trên Linux: tìm/thay thường + regex.
import Foundation

let mocScriptLimit = 262_144   // như iOS/Compat.swift (Compat.swift dùng UIKit nên không biên dịch ở đây)
var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }

let text = "local a = 1\nlocal bb = 22\nprint(a + bb)\n"
check(DocumentTools.matches(text, "local", sensitive: true).count == 2, "tìm thường")
check(DocumentTools.matches(text, "LOCAL", sensitive: false).count == 2, "không phân biệt hoa")
check(DocumentTools.matches(text, "[0-9]+", sensitive: true).isEmpty, "regex tắt = tìm chuỗi nguyên văn")
let nums = DocumentTools.matches(text, "[0-9]+", sensitive: true, regex: true)
check(nums.map { String(text[$0]) } == ["1", "22"], "regex [0-9]+")
check(DocumentTools.matches(text, "^local", sensitive: true, regex: true).count == 1, "^ không đa dòng (mặc định ICU)")
check(DocumentTools.matches(text, "(?m)^local", sensitive: true, regex: true).count == 2, "(?m) đa dòng")
check(DocumentTools.matches(text, "x*", sensitive: true, regex: true).isEmpty, "khớp rỗng bị bỏ")
check(DocumentTools.matches(text, "(", sensitive: true, regex: true).isEmpty, "mẫu hỏng -> rỗng")
check(DocumentTools.regex("(", sensitive: true) == nil, "regex() báo mẫu hỏng")
check(DocumentTools.replace(text, "local (\\w+)", with: "var $1", sensitive: true, regex: true)
      == "var a = 1\nvar bb = 22\nprint(a + bb)\n", "thay regex với $1")
check(DocumentTools.replace(text, "[0-9]+", with: "N", sensitive: true, index: 1, regex: true)
      == "local a = 1\nlocal bb = N\nprint(a + bb)\n", "thay regex kết quả thứ 2")
check(DocumentTools.replace(text, "local", with: "$1", sensitive: true) == "$1 a = 1\n$1 bb = 22\nprint(a + bb)\n",
      "thay thường giữ nguyên $1")
check(DocumentTools.replace(text, "(", with: "x", sensitive: true, regex: true) == nil, "thay regex mẫu hỏng -> nil")
let big = String(repeating: "a", count: 200_000)
check(DocumentTools.replace(big, "a", with: "bb", sensitive: true, regex: true) == nil, "vượt 256 KiB -> nil")
check(DocumentTools.matches("Ồ ồ", "ồ", sensitive: false, regex: true).count == 2, "Unicode không phân biệt hoa")

// R8-02: biểu thức backtracking bị chặn bởi ngân sách thời gian (không treo)
let evil = String(repeating: "a", count: 40) + "b"
var t0 = Date()
let slow = DocumentTools.search(evil, "(a+)+$", sensitive: true, regex: true, budget: 0.3)
check(slow.timedOut, "backtracking -> timedOut")
check(Date().timeIntervalSince(t0) < 2, "dừng gần đúng ngân sách")
check(DocumentTools.replacing(evil, "(a+)+$", with: "x", sensitive: true, regex: true, budget: 0.3) == .failure(.timedOut),
      "thay khi quá thời gian -> lỗi, không thay một phần")
var cancelCount = 0
let cancelled = DocumentTools.search(evil, "(a+)+$", sensitive: true, regex: true, budget: 60,
                                     cancelled: { cancelCount += 1; return cancelCount > 3 })
check(cancelled.timedOut, "huỷ giữa chừng")

// R8-03: Thay tất cả xử lý MỌI kết quả (không cắt ở 100 000); tìm hiển thị thì cắt + báo truncated
for n in [99_999, 100_000, 100_001] {
    let src = String(repeating: "a", count: n)
    let shown = DocumentTools.search(src, "a", sensitive: true, regex: true)
    check(shown.hits.count == min(n, DocumentTools.matchLimit) && shown.truncated == (n > DocumentTools.matchLimit),
          "tìm \(n): \(shown.hits.count) truncated=\(shown.truncated)")
    let out = DocumentTools.replace(src, "a", with: "b", sensitive: true, regex: true)
    check(out == String(repeating: "b", count: n), "thay tất cả regex \(n)")
    let plain = DocumentTools.replace(src, "a", with: "b", sensitive: true)
    check(plain == String(repeating: "b", count: n), "thay tất cả thường \(n)")
}

// R8-04: mẫu thay khuếch đại bị chặn sớm theo trần byte (không dựng chuỗi trung gian khổng lồ)
let wide = "<" + String(repeating: "x", count: 200_000) + ">"
t0 = Date()
check(DocumentTools.replacing(wide, "<(x+)>", with: String(repeating: "$1", count: 1000), sensitive: true, regex: true)
      == .failure(.tooLarge), "mẫu $1 x1000 -> tooLarge")
check(Date().timeIntervalSince(t0) < 2, "từ chối nhanh")
// expand khớp NSRegularExpression.replacementString cho mẫu thường gặp
let re = try! NSRegularExpression(pattern: "(\\w+)-(\\d+)")
let sample = "ab-12 cd-345"
let m = re.matches(in: sample, range: NSRange(location: 0, length: (sample as NSString).length))[1]
for tpl in ["$2:$1", "$0!", "\\$1", "$$1", "x\\\\y", "$12", "$3", "$", "plain", "ồ$1"] {
    let mine = DocumentTools.expand(tpl, m, in: sample as NSString, budget: 1000)
    let ref = re.replacementString(for: m, in: sample, offset: 0, template: tpl)
    check(mine == ref, "expand '\(tpl)': \(mine ?? "nil") vs \(ref)")
}

// R8-05: chỉ số tìm và thay trùng nhau với ký tự tổ hợp
let combo = "e\u{301}x y"
let hitsC = DocumentTools.search(combo, ".", sensitive: true, regex: true)
check(hitsC.hits.allSatisfy { $0.range.lowerBound.samePosition(in: combo) != nil }, "khớp nằm đúng biên ký tự")
if let last = hitsC.hits.indices.last {
    let replaced = DocumentTools.replace(combo, ".", with: "Z", sensitive: true, index: last, regex: true)
    check(replaced != nil && replaced != combo, "thay kết quả cuối có tác dụng: \(replaced ?? "nil")")
}

// preview: đọc ĐỦ tệp tới 256 KiB, từ chối tệp lớn hơn — KHÔNG cắt cụt (mở/nhập/lưu dùng chung)
let tmpDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("doctools-\(getpid())")
try? FileManager.default.removeItem(at: tmpDir)
try! FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
for (size, ok) in [(100_000, true), (mocScriptLimit + 1, true), (TextDocument.textLimit, true), (TextDocument.textLimit + 1, false)] {
    let f = tmpDir.appendingPathComponent("f\(size).lua")
    try! Data(String(repeating: "ồ", count: size / 3).utf8 + Data(repeating: 0x61, count: size % 3)).write(to: f)
    let got = try? DocumentTools.preview(f)
    if ok { check(got?.utf8.count == size, "preview \(size) đọc đủ: \(got?.utf8.count ?? -1)") }
    else { check(got == nil, "preview \(size) phải bị từ chối") }
}
// văn bản không phải mã chạy bằng engine: trần 2 MiB, không cắt cụt; thay thế dùng trần của tệp
for (name, size, ok) in [("a.txt", mocScriptLimit + 1, true), ("b.json", TextDocument.textLimit, true), ("c.txt", TextDocument.textLimit + 1, false), ("d.snippet", mocScriptLimit + 1, false), ("e.xui", mocScriptLimit + 1, false)] {
    let f = tmpDir.appendingPathComponent(name)
    try! Data(repeating: 0x61, count: size).write(to: f)
    check(((try? DocumentTools.preview(f))?.utf8.count == size) == ok, "trần của \(name) \(size)")
}
let roomy = String(repeating: "a", count: mocScriptLimit + 5)
check((try? DocumentTools.replacing(roomy, "a", with: "b", sensitive: true, cap: TextDocument.textLimit).get())?.utf8.count == roomy.utf8.count && (try? DocumentTools.replacing(roomy, "a", with: "b", sensitive: true).get()) == nil, "thay thế theo trần của tệp")
try? FileManager.default.removeItem(at: tmpDir)

// R9-04: mẫu thay phân tích MỘT lần; nhóm không tồn tại bị bỏ ngay khi phân tích -> không nhân công việc
let many = String(repeating: "a", count: 100_000)
let g0 = Date()
let ghost = DocumentTools.replacing(many, "a", with: String(repeating: "$9", count: 3000), sensitive: true, regex: true)
check((try? ghost.get()) == "", "nhóm $9 không tồn tại -> rỗng")
check(Date().timeIntervalSince(g0) < 2, "nhóm không tồn tại không tốn thời gian (\(Date().timeIntervalSince(g0)) s)")
check(DocumentTools.parseTemplate(String(repeating: "$9", count: 3000), groups: 1).isEmpty, "phân tích bỏ $9")
check(DocumentTools.parseTemplate("x$1y\\$1$", groups: 2) == [.literal("x"), .group(1), .literal("y$1$")], "phân tích mảnh")
// nhóm TỒN TẠI nhưng rỗng × nhiều lần: không tăng byte -> phải dừng nhờ hạn thời gian chung
let h0 = Date()
let heavy = DocumentTools.replacing(many, "a()", with: String(repeating: "$1", count: 20_000), sensitive: true,
                                    regex: true, budget: 0.5)
check(heavy == .failure(.timedOut), "nhóm rỗng nhân công việc -> timedOut")
check(Date().timeIntervalSince(h0) < 3, "dừng theo hạn (\(Date().timeIntervalSince(h0)) s)")
// huỷ trong lúc dựng chuỗi thay
var cancelTicks = 0
let cancelledReplace = DocumentTools.replacing(many, "a()", with: "$1$1", sensitive: true, regex: true, budget: 60,
                                               cancelled: { cancelTicks += 1; return cancelTicks > 2 })
check(cancelledReplace == .failure(.timedOut), "huỷ khi thay -> timedOut")
// R10-04: huỷ TRONG lúc dựng chuỗi thay — đếm số lần search gọi cancelled() trước, rồi chỉ huỷ SAU mốc đó
var searchCalls = 0
_ = DocumentTools.search("a", "a()", sensitive: true, regex: true, cancelled: { searchCalls += 1; return false })
var renderCalls = 0
let midRender = DocumentTools.replacing("a", "a()", with: String(repeating: "$1", count: 100_000), sensitive: true,
                                        regex: true, budget: 60,
                                        cancelled: { renderCalls += 1; return renderCalls > searchCalls + 5 })
check(midRender == .failure(.timedOut) && renderCalls > searchCalls + 5, "huỷ trong lúc dựng (\(searchCalls)/\(renderCalls))")
// render trực tiếp: tick báo hết hạn -> timedOut; tick không báo -> kết quả đúng
let reOne = try! NSRegularExpression(pattern: "a(b)?")
let mOne = reOne.firstMatch(in: "a", range: NSRange(location: 0, length: 1))!
let piecesOne = DocumentTools.parseTemplate("[$0|$1]", groups: mOne.numberOfRanges)
check(DocumentTools.render(piecesOne, mOne, in: "a" as NSString, budget: 100, tick: { true }) == .failure(.timedOut), "render tick")
check(DocumentTools.render(piecesOne, mOne, in: "a" as NSString, budget: 100) == .success("[a|]"), "render nhóm không khớp = rỗng")
check(DocumentTools.render(piecesOne, mOne, in: "a" as NSString, budget: 3) == .failure(.tooLarge), "render vượt trần")
// tìm thường cũng nhận huỷ
let plainCancel = DocumentTools.search(many, "a", sensitive: true, regex: false, cancelled: { true })
check(plainCancel.timedOut && plainCancel.hits.count < 100_000, "tìm thường nhận huỷ")
// mẫu quá dài bị từ chối trước khi phân tích
check(DocumentTools.replacing("a", "a", with: String(repeating: "x", count: DocumentTools.templateLimit + 1),
                              sensitive: true, regex: true) == .failure(.tooLarge), "mẫu quá dài")

// only CRLF, CR, LF are converted (R60B-10)
let mixedEnds = "a\r\nb\rc\n\u{2028}d\u{2029}\u{85}\u{0B}\u{0C}e"
check(DocumentTools.transform(mixedEnds, .lf, width: 4) == "a\nb\nc\n\u{2028}d\u{2029}\u{85}\u{0B}\u{0C}e" && DocumentTools.transform("a\n\r\n", .crlf, width: 4) == "a\r\n\r\n" && DocumentTools.transform("a\r\nb", .cr, width: 4) == "a\rb", "kiểu xuống dòng")
check(DocumentTools.lines("a\u{0C}b\nc").count == 2 && DocumentTools.stats("a\u{0C}b\nc").lines == 2 && DocumentTools.transform("a\u{0C}b", .right, width: 2) == "  a\u{0C}b", "sang trang không phải xuống dòng")

// xem trước phần đầu tệp
let exDir = FileManager.default.temporaryDirectory.appendingPathComponent("excerpt-\(UUID().uuidString)"); try! FileManager.default.createDirectory(at: exDir, withIntermediateDirectories: true)
func excerpt(_ d: Data, _ n: Int) -> DocumentTools.Excerpt? { let u = exDir.appendingPathComponent("a.txt"); try! d.write(to: u); return try? DocumentTools.excerpt(u, limit: n) }
check(excerpt(Data("abc".utf8), 3) == .init(text: "abc", truncated: false) && excerpt(Data("abcd".utf8), 3) == .init(text: "abc", truncated: true) && excerpt(Data(), 3) == .init(text: "", truncated: false), "xem trước: đúng ở biên")
for (n, want) in [(3, "aé"), (2, "a"), (4, "aé"), (6, "aé€"), (7, "aé€"), (9, "aé€"), (10, "aé€😀")] { check(excerpt(Data("aé€😀z".utf8), n)?.text == want, "không cắt giữa ký tự (\(n)): \(String(describing: excerpt(Data("aé€😀z".utf8), n)))") }
check(excerpt(Data([0x61, 0xFF, 0x62]), 10) == nil && excerpt(Data([0x61, 0x00, 0xC4, 0x62]), 10) == nil, "neither UTF-8, GBK nor UTF-16")
// Old scripts in GBK, files of Windows in UTF-16: read, and saved as they were.
let gbk = Data([0x2D, 0x2D, 0x20, 0xC4, 0xE3, 0xBA, 0xC3, 0x0D, 0x0A] + Array("print('x')".utf8))
check(excerpt(gbk, 100)?.text == "-- 你好\r\nprint('x')" && excerpt(gbk, 4)?.text == "-- " && excerpt(gbk.dropFirst(3) + gbk.dropFirst(3), 13)?.text == "你好\r\nprint('" && excerpt(Data([0xC4, 0xE3, 0xBA, 0xC3, 0xC4, 0xE3]), 5)?.text == "你好", "GBK, cut")
let coded = exDir.appendingPathComponent("old.lua")
for (raw, text) in [(gbk, "-- 你好\r\nprint('x')"), (Data([0xFF, 0xFE, 0x61, 0x00, 0x60, 0x4F]), "a你"), (Data([0xFE, 0xFF, 0x00, 0x61, 0x4F, 0x60]), "a你"), (Data([0xEF, 0xBB, 0xBF, 0x61]), "\u{FEFF}a")] {
    try! raw.write(to: coded)
    let got = try? DocumentTools.preview(coded)
    check(got.map { Array($0.unicodeScalars) } == Array(text.unicodeScalars), "read \(raw as NSData): \(got ?? "nil")")
    check((try? TextDocument.save(text, to: coded, original: got ?? "")) != nil && (try? Data(contentsOf: coded)) == raw, "saved unchanged")
    check((try? TextDocument.save(text + "ế好😀", to: coded, original: text)) != nil && (try? DocumentTools.read(coded)).map { $0.text == text + "ế好😀" } == true && ((try? Data(contentsOf: coded)) ?? Data()).starts(with: raw), "changed, same encoding")
}
check(excerpt(Data(repeating: 0x61, count: 5 << 20), 16 << 10)?.text.utf8.count == 16 << 10, "tệp lớn hơn trần soạn thảo vẫn xem trước được")
check((try? DocumentTools.excerpt(exDir)) == nil && (try? DocumentTools.excerpt(exDir.appendingPathComponent("không"))) == nil, "thư mục / tệp không có")
try? FileManager.default.removeItem(at: exDir)

if fails == 0 { print("DOCTOOLS OK") } else { print("DOCTOOLS FAIL (\(fails))"); exit(1) }
