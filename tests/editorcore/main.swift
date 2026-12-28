// tests/editorcore — EditorCore + LuaScan (iOS/EditorCore.swift) chạy THẬT trên Linux: quy tắc gõ của khung UITextView.
import Foundation
let mocScriptLimit = 262_144   // as iOS/Compat.swift
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
typealias O = EditorCore.Options

/// Văn bản với "|" = con trỏ, hoặc "‹…›" = vùng chọn.
func parse(_ s: String) -> (NSString, NSRange) {
    if let c = s.range(of: "|") {
        return (s.replacingOccurrences(of: "|", with: "") as NSString, NSRange(location: s[..<c.lowerBound].utf16.count, length: 0))
    }
    let a = s.range(of: "‹")!, b = s.range(of: "›")!
    let loc = s[..<a.lowerBound].utf16.count
    return (s.replacingOccurrences(of: "‹", with: "").replacingOccurrences(of: "›", with: "") as NSString,
            NSRange(location: loc, length: s[a.upperBound ..< b.lowerBound].utf16.count))
}
func show(_ s: NSString, _ e: EditorCore.Edit?) -> String? {
    guard let e else { return nil }
    let out = s.replacingCharacters(in: e.range, with: e.text) as NSString
    guard NSMaxRange(e.select) <= out.length else { return "VÙNG CHỌN NGOÀI BIÊN" }
    if e.select.length == 0 { return out.replacingCharacters(in: e.select, with: "|") }
    return out.replacingCharacters(in: e.select, with: "‹" + out.substring(with: e.select) + "›")
}
func key(_ k: String, _ s: String, _ o: O) -> String? { let (t, r) = parse(s); return show(t, EditorCore.type(k, in: t, at: r, o)) }
func eq(_ got: String?, _ want: String?, _ m: String, line: Int = #line) {
    check(got == want, "\(m): được \(got.map { $0.debugDescription } ?? "nil"), cần \(want.map { $0.debugDescription } ?? "nil")", line: line)
}
let ind = O(width: 4, soft: true, autoIndent: true, autoBrackets: false)
let br = O(width: 4, soft: true, autoIndent: true, autoBrackets: true)
let plain = O()

// --- Enter
eq(key("\n", "if x then|", ind), "if x then\n    |", "mở khối")
eq(key("\n", "  local a = 1|", ind), "  local a = 1\n  |", "giữ thụt")
eq(key("\n", "f = function(a, b)|", ind), "f = function(a, b)\n    |", "function")
eq(key("\n", "x = 'then'|", ind), "x = 'then'\n|", "chuỗi không mở khối")
eq(key("\n", "x() -- do|", ind), "x() -- do\n|", "chú thích không mở khối")
eq(key("\n", "while a do -- lặp|", ind), "while a do -- lặp\n    |", "chú thích cuối dòng mở khối")
eq(key("\n", "t = {|}", ind), "t = {\n    |\n}", "{|}")
eq(key("\n", "\tt = {|}", O(width: 4, soft: false, autoIndent: true)), "\tt = {\n\t\t|\n\t}", "{|} với Tab")
eq(key("\n", "a\r\nif x then|", ind), "a\r\nif x then\r\n    |", "giữ kiểu CRLF")
eq(key("\n", "    |local x", ind), "    \n    |local x", "Enter trước chữ")
eq(key("\n", "  |  x", ind), "  \n  |  x", "Enter giữa khoảng trắng đầu dòng")
check(key("\n", "if x then|", plain) == nil, "tắt tự thụt -> hệ thống xử lý")
// --- lùi / trả thụt
eq(key("d", "if x then\n    y()\n    en|", ind), "if x then\n    y()\nend|", "end lùi")
eq(key("e", "if x then\n    y()\n    els|", ind), "if x then\n    y()\nelse|", "else lùi")
eq(key("d", "if x then\n    en|", ind), "if x then\nend|", "end ngay sau then")
eq(key("}", "t = {\n    |", ind), "t = {\n}|", "} lùi")
check(key("d", "if x then\nen|", ind) == nil, "đã đúng mức -> không đổi")
eq(key("p", "if x then\n    y()\nend|", ind), "if x then\n    y()\n    endp|", "endpoint: trả thụt")
check(key("i", "if x then\n    y()\nelse|", ind) == nil, "elsei không trả thụt")
check(key("f", "if x then\n    y()\nelsei|", ind) == nil, "elseif giữ mức")
check(key("d", "    x = en|", ind) == nil, "end không đứng đầu dòng")
check(key("d", "if x then\n    y()\n    en|abc", ind) == nil, "giữa một tên -> không lùi")
// --- ngoặc/nháy tự động
eq(key("(", "print|", br), "print(|)", "(")
eq(key("{", "t = |", br), "t = {|}", "{")
eq(key("(", "|abc", br), nil, "trước chữ -> không chèn đóng")
eq(key(")", "print(|)", br), "print()|", "bước qua )")
eq(key(")", "f(g(|)", br), nil, "thiếu ) -> chèn thật")
eq(key("}", "t = {\n|}", br), "t = {\n}|", "bước qua } dòng khác")
eq(key("\"", "x = |", br), "x = \"|\"", "nháy")
eq(key("\"", "x = \"a|\"", br), "x = \"a\"|", "bước qua nháy đóng")
eq(key("\"", "x = \"a\\|\"", br), nil, "nháy bị thoát")
eq(key("'", "don|", br), nil, "nháy sau chữ")
eq(key("(", "-- ghi chú |", br), nil, "trong chú thích")
eq(key("(", "x = 'a |", br), nil, "trong chuỗi chưa đóng")
eq(key("(", "x = 'a' .. |", br), "x = 'a' .. (|)", "sau chuỗi đã đóng")
eq(key("[", "x = ‹a+b›", br), "x = [‹a+b›]", "bao vùng chọn")
eq(key("\"", "‹a›", br), "\"‹a›\"", "nháy bao vùng chọn")
eq(key("(", "print|", ind), nil, "tắt ngoặc tự động")
// --- xoá lùi
func back(_ s: String, _ o: O) -> String? { let (t, r) = parse(s); return show(t, EditorCore.backspace(t, r, o)) }
eq(back("f(|)", br), "f|", "xoá cặp rỗng"); eq(back("x = \"|\"", br), "x = |", "xoá cặp nháy")
eq(back("f(|x)", br), nil, "không phải cặp rỗng"); eq(back("        |x", ind), "    |x", "lùi một mức")
eq(back("      |x", ind), "    |x", "lùi về mốc"); eq(back("a   |", ind), nil, "sau chữ"); eq(back("|a", ind), nil, "đầu văn bản")
eq(back("    |", plain), nil, "không tự thụt -> hệ thống")
// adjacent quotes where the one before the caret does not open (R60B-09)
eq(back("x = \"\\\"|\"", br), nil, "nháy thoát rồi nháy đóng"); eq(back("f(\"a\"|\"b\")", br), nil, "nháy đóng rồi nháy mở"); eq(back("-- '|'", br), nil, "trong chú thích")
eq(back("a\nx = '|'", br), "a\nx = |", "cặp nháy ở dòng sau")
// long line: stepping over a closer must be linear and skip brackets inside strings/comments (R60B-03)
eq(key("}", "t = {[\"}\"] = '{', {|}} -- }", br), "t = {[\"}\"] = '{', {}|} -- }", "bỏ ngoặc trong chuỗi")
do {
    let row = "{\"a\":[1,2,{\"b\":\"}\"}],\"c\":\"x\"},", line = "[" + String(repeating: row, count: 40_000) + "{}]", t0 = Date()
    let ns = line as NSString, at = NSRange(location: ns.length - 2, length: 0)
    let e = EditorCore.type("}", in: ns, at: at, br)
    eq(e?.text, "", "bước qua } ở dòng 1,3 MB"); if Date().timeIntervalSince(t0) > 3 { print("FAIL: dòng dài mất \(Date().timeIntervalSince(t0)) s"); fails += 1 }
}
// function list counts lines like the editor (R60B-12)
do {
    let src = "-- a\u{0C}b\nlocal x = 1\u{0B}\r\n\rfunction f() end\n--[[ \u{2028} \u{0C} ]] g = function() end"
    let starts = EditorCore.lineStarts(Array(src.utf16)), ns = src as NSString
    for o in SourceOutline.functions(src) { check(o.line == EditorCore.line(starts, at: ns.range(of: o.name + (o.name == "f" ? "()" : " =")).location) + 1, "dòng của hàm \(o.name): \(o.line)") }
    check(SourceOutline.functions(src).map(\.name) == ["f", "g"], "tên hàm")
}
// --- Tab
eq(key("\t", "|x", plain), "    |x", "Tab 4"); eq(key("\t", "ab|", plain), "ab  |", "Tab tới mốc")
eq(key("\t", "ab|", O(width: 4, soft: false)), "ab\t|", "Tab thật")
eq(key("\t", "‹a\nb›", plain), "‹    a\n    b›", "Tab nhiều dòng"); eq(key("\t", "‹ab›c", plain), "    |c", "Tab thay vùng chọn một dòng")
// --- theo dòng
func op(_ s: String, _ f: (NSString, NSRange) -> EditorCore.Edit?) -> String? { let (t, r) = parse(s); return show(t, f(t, r)) }
eq(op("a\n‹b\nc›\nd") { EditorCore.shift($0, $1, plain, right: true) }, "a\n‹    b\n    c›\nd", "thụt")
eq(op("a\n‹  b\n\tc›\nd") { EditorCore.shift($0, $1, plain, right: false) }, "a\n‹b\nc›\nd", "lùi")
eq(op("    ab|c") { EditorCore.shift($0, $1, plain, right: false) }, "ab|c", "lùi giữ con trỏ")
eq(op("‹a\nb\n›c") { EditorCore.shift($0, $1, plain, right: true) }, "‹    a\n    b›\nc", "chọn tới đầu dòng sau không tính dòng đó")
eq(op("‹  a\n\n    b›") { EditorCore.comment($0, $1) }, "‹  -- a\n\n  --   b›", "chú thích ở mức nhỏ nhất")
eq(op("‹  -- a\n\n  --   b›") { EditorCore.comment($0, $1) }, "‹  a\n\n    b›", "bỏ chú thích")
eq(op("ab|c") { EditorCore.comment($0, $1) }, "-- ab|c", "chú thích một dòng"); eq(op("--ab|c") { EditorCore.comment($0, $1) }, "ab|c", "bỏ -- không dấu cách")
eq(op("a\r\nb|\r\nc") { EditorCore.duplicate($0, $1) }, "a\r\nb\r\nb|\r\nc", "nhân đôi CRLF")
eq(op("‹a\n\n›b") { EditorCore.duplicate($0, $1) }, "a\n\n‹a\n\n›b", "nhân đôi lần hai vẫn đủ khối"); eq(op("‹a\n›") { EditorCore.duplicate($0, $1) }, "a\n‹a\n›", "nhân đôi khối cuối tệp")
eq(op("a\nb|\nc") { EditorCore.deleteLines($0, $1) }, "a\n|c", "xoá dòng"); eq(op("a\nb|") { EditorCore.deleteLines($0, $1) }, "|a", "xoá dòng cuối")
eq(op("a\r\nb|") { EditorCore.deleteLines($0, $1) }, "|a", "xoá dòng cuối CRLF"); eq(op("x|") { EditorCore.deleteLines($0, $1) }, "|", "xoá dòng duy nhất")
eq(op("a\nb|b\nc") { EditorCore.moveLines($0, $1, up: true) }, "b|b\na\nc", "lên"); eq(op("a\nb|b\nc") { EditorCore.moveLines($0, $1, up: false) }, "a\nc\nb|b", "xuống")
eq(op("|a\nb") { EditorCore.moveLines($0, $1, up: true) }, nil, "đã trên cùng"); eq(op("a\nb|") { EditorCore.moveLines($0, $1, up: false) }, nil, "đã dưới cùng")
eq(op("a\r\n‹b\r\nc›\r\nd") { EditorCore.moveLines($0, $1, up: false) }, "a\r\nd\r\n‹b\r\nc›", "xuống khối CRLF")
// --- số dòng / cột / khác biệt
check(EditorCore.lineStarts(Array("a\r\nb\rc\nd".utf16)) == [0, 3, 5, 7] && EditorCore.lineStarts([]) == [0], "đầu dòng")
let st = [0, 3, 5, 7]; check([0, 2, 3, 4, 6, 7, 99].map { EditorCore.line(st, at: $0) } == [0, 0, 1, 1, 2, 3, 3], "dòng theo vị trí")
check(EditorCore.columns("\t  ", width: 4) == 6 && EditorCore.columns("  \t", width: 4) == 4 && EditorCore.columns("", width: 4) == 0, "cột")
check(EditorCore.lineStart("a\r\nb" as NSString, 2) == 0 && EditorCore.lineStart("a\r\nb" as NSString, 3) == 3, "giữa CR LF")
check(EditorCore.difference("abc", "abc") == nil && EditorCore.difference("abXc", "abYYc") == EditorCore.Edit(range: NSRange(location: 2, length: 1), text: "YY", select: NSRange(location: 4, length: 0)), "khác biệt")
check(EditorCore.difference("a😀b", "a😁b")?.range == NSRange(location: 1, length: 2), "không cắt đôi cặp thay thế")
check(EditorCore.difference("é", "e\u{301}") != nil, "NFC -> NFD là thay đổi")
check(EditorCore.longestLine(Array("ab\n\tx\r\nabc".utf16), width: 4) == 5 && EditorCore.longestLine(Array("日本".utf16), width: 4) == 4 && EditorCore.longestLine(Array("😀".utf16), width: 4) == 2 && EditorCore.longestLine([], width: 4) == 0, "dòng dài nhất")
// --- ngoặc khớp
func pair(_ s: String) -> [Int]? {
    let (t, r) = parse(s); let u = Array((t as String).utf16)
    return EditorCore.bracketPair(u, tokens: LuaScan.tokens(u), caret: r.location).map { [$0.0, $0.1] }
}
check(pair("|(a[1])") == [0, 5] && pair("(a[1]|)") == [2, 4] && pair("(a[1])|") == [0, 5], "khớp ngoặc")
check(pair("|(')' --)\n)") == [0, 9] && pair("('|)')") == nil && pair("|(]") == nil && pair("|(") == nil && pair("abc|") == nil, "bỏ qua chuỗi/chú thích: \(String(describing: pair("|(')' --)\n)")))")

// --- đối chiếu bộ tách token với LuaSyntax.parts trên văn bản sinh ngẫu nhiên + mẫu thật
func viaSyntax(_ s: String) -> [LuaScan.Token] {
    var p = 0, out: [LuaScan.Token] = []
    for part in LuaSyntax.parts(s) {
        let n = part.text.utf16.count
        if part.kind != .plain { out.append(.init(kind: part.kind, range: NSRange(location: p, length: n))) }
        p += n
    }
    return out
}
var seed: UInt64 = 20261222
func rnd(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int((seed >> 33) % UInt64(n)) }
let pieces = ["if ", "then", "end", " local", " x1", "function", "(", ")", "{", "}", "[[", "]]", "[=[", "]=]", "--", "--[[", "'", "\"", "\\", "\\z", "\n", " ", "\t",
              "0x1F", "3.14", "1e-5", "..", "...", ".5", "12", "é", "日本", "😀", "=", "+", "\r\n", "_a", "0xA.8p3", "do"]
for round in 0 ..< 4000 {
    let s = (0 ..< rnd(14)).map { _ in pieces[rnd(pieces.count)] }.joined()
    let a = LuaScan.tokens(Array(s.utf16)), b = viaSyntax(s)
    if a != b { check(false, "vòng \(round) \(s.debugDescription)\n  nhanh \(a)\n  chuẩn \(b)"); break }
}
// --- tính chất: mọi thao tác cho vùng hợp lệ; thụt↔lùi, lên↔xuống là nghịch đảo
let bits = ["a", "  ", "\t", "end", "then", "{", "}", "(", ")", "\n", "\n", "\r\n", "-- ", "\"", "x y", "é", "😀"]
for round in 0 ..< 6000 {
    let str = (0 ..< rnd(16)).map { _ in bits[rnd(bits.count)] }.joined(), s = str as NSString
    // vị trí luôn ở biên ký tự như UITextView
    let cuts = str.indices.map { $0.utf16Offset(in: str) } + [s.length]
    let x = cuts[rnd(cuts.count)], y = cuts[rnd(cuts.count)], sel = NSRange(location: min(x, y), length: abs(x - y))
    let o = O(width: 1 + rnd(8), soft: rnd(2) == 0, autoIndent: rnd(2) == 0, autoBrackets: rnd(2) == 0)
    var edits: [EditorCore.Edit?] = ["\n", "\t", "(", ")", "}", "\"", "d", "e", "a"].map { EditorCore.type($0, in: s, at: sel, o) }
    edits += [EditorCore.backspace(s, sel, o), EditorCore.shift(s, sel, o, right: true), EditorCore.shift(s, sel, o, right: false), EditorCore.comment(s, sel),
              EditorCore.duplicate(s, sel), EditorCore.deleteLines(s, sel), EditorCore.moveLines(s, sel, up: true), EditorCore.moveLines(s, sel, up: false)]
    for (k, e) in edits.enumerated() {
        guard let e else { continue }
        let ok = NSMaxRange(e.range) <= s.length && e.range.location >= 0
        let out = ok ? (s.replacingCharacters(in: e.range, with: e.text) as NSString) : ""
        if !ok || NSMaxRange(e.select) > out.length || e.select.location < 0 || e.select.length < 0 {
            check(false, "vòng \(round) thao tác \(k) vùng sai \(str.debugDescription) \(sel) -> \(e)"); break
        }
    }
    if let up = EditorCore.moveLines(s, sel, up: true) {
        let t = s.replacingCharacters(in: up.range, with: up.text) as NSString
        let down = EditorCore.moveLines(t, up.select, up: false)
        let back = down.map { t.replacingCharacters(in: $0.range, with: $0.text) }
        // trộn LF/CRLF: thứ tự hai dấu xuống dòng có thể đổi chỗ, nội dung các dòng thì không
        let norm = { (x: String?) in x?.replacingOccurrences(of: "\r\n", with: "\n") }
        if norm(back) != norm(str) { check(false, "lên/xuống \(str.debugDescription) \(sel) -> \(back.debugDescription)"); break }
    }
    let r = EditorCore.shift(s, sel, o, right: true), rs = s.replacingCharacters(in: r.range, with: r.text) as NSString
    let l = EditorCore.shift(rs, r.select, o, right: false)
    if rs.replacingCharacters(in: l.range, with: l.text) != str { check(false, "thụt rồi lùi \(str.debugDescription) \(sel) \(o)"); break }
    let d = (0 ..< rnd(10)).map { _ in bits[rnd(bits.count)] }.joined()
    if let e = EditorCore.difference(str, d) { if e.apply(to: str) != d || !e.apply(to: str).utf8.elementsEqual(d.utf8) { check(false, "khác biệt \(str.debugDescription) \(d.debugDescription)"); break } }
    else if !str.utf8.elementsEqual(d.utf8) { check(false, "khác nhau mà trả nil \(str.debugDescription) \(d.debugDescription)"); break }
    // changed: thay đúng đoạn đó của `new` vào `old` thì ra `new`
    let ua = Array(str.utf16), ub = Array(d.utf16), c = EditorCore.changed(ua, ub), tail = ub.count - NSMaxRange(c)
    if Array(ua[..<c.location]) + ub[c.location ..< NSMaxRange(c)] + ua[(ua.count - tail)...] != ub { check(false, "đoạn đổi \(str.debugDescription) \(d.debugDescription) \(c)"); break }
}
// --- bảng dòng cập nhật theo đoạn sửa = dựng lại từ đầu; gộp nhiều lần sửa của NSTextStorage
for _ in 0 ..< 20_000 {
    let pieces = ["a", "bc", "\t", "\r", "\n", "\r\n", "猫", "😀", "\u{2028}", "", " x"]
    func some(_ n: Int) -> [UInt16] { Array((0 ..< rnd(n)).map { _ in pieces[rnd(pieces.count)] }.joined().utf16) }
    var text = some(14), map = EditorCore.LineMap(text, tab: 3), old = text, pend = EditorCore.Pending()
    for step in 0 ..< 4 {
        let a = rnd(text.count + 1), n = rnd(min(4, text.count - a) + 1), new = some(5)
        text.replaceSubrange(a ..< a + n, with: new)
        map.replace(NSRange(location: a, length: n), with: new[...])
        pend.add(NSRange(location: a, length: new.count), delta: new.count - n)
        if map.units != text || map.starts != EditorCore.lineStarts(text) || map.longest != EditorCore.longestLine(text, width: 3) { check(false, "bảng dòng lệch ở bước \(step): \(text)"); break }
    }
    var again = old
    guard pend.old.location >= 0, pend.old.length >= 0, NSMaxRange(pend.old) <= old.count, NSMaxRange(pend.range) <= text.count else { check(false, "đoạn gộp ngoài văn bản"); break }
    again.replaceSubrange(pend.old.location ..< NSMaxRange(pend.old), with: text[pend.range.location ..< NSMaxRange(pend.range)])
    if again != text { check(false, "gộp lần sửa sai: \(old) -> \(text) \(pend)"); break }
    old = text
}
check(EditorCore.same("é", "é") && !EditorCore.same("é", "e\u{301}") && EditorCore.same("", "") && !EditorCore.same("a", "ab") && EditorCore.same(("a" as NSString).appending("b") as String, "ab"), "so từng byte")
do {
    let doc = Array(String(repeating: "local x = f(\"a\", 12) -- chú thích dài hơn một chút\n", count: 45_000).utf16)
    var m = EditorCore.LineMap(doc, tab: 4); let t = ProcessInfo.processInfo.systemUptime
    for i in 0 ..< 200 { m.replace(NSRange(location: 5_000 * i + 7, length: 0), with: [120]) ; _ = m.longest }
    let ms = (ProcessInfo.processInfo.systemUptime - t) * 1000 / 200
    check(ms < 8, "gõ một phím trong tệp \(doc.count) đơn vị: \(ms) ms"); if CommandLine.arguments.contains("time") { print("tệp \(doc.count) đơn vị: \(ms) ms mỗi phím") }
}
// --- EditorFind: places in UTF-16, next and previous with wrapping
do {
    let t = "a😀 Print é\r\nprint print\n", f = EditorFind(t, "print", sensitive: false), u = t as NSString
    check(f.hits.map { u.substring(with: $0) } == ["Print", "print", "print"] && !f.more, "places \(f.hits)")
    check(EditorFind(t, "print", sensitive: true).hits.count == 2 && EditorFind(t, "", sensitive: false).hits.isEmpty && EditorFind(t, "none", sensitive: false).first(from: 0) == nil, "case, nothing")
    check(f.first(from: 0) == 0 && f.first(from: f.hits[1].location) == 1 && f.first(from: u.length) == 0, "first behind the caret")
    check(f.step(from: f.hits[0], forward: true) == 1 && f.step(from: f.hits[2], forward: true) == 0 && f.step(from: NSRange(location: 0, length: 0), forward: true) == 0, "next")
    check(f.step(from: f.hits[0], forward: false) == 2 && f.step(from: f.hits[2], forward: false) == 1 && f.step(from: NSRange(location: u.length, length: 0), forward: false) == 2, "previous")
    check(f.index(of: f.hits[1]) == 1 && f.index(of: NSRange(location: f.hits[1].location, length: 0)) == nil && EditorFind().step(from: f.hits[0], forward: true) == nil, "which one")
    let many = EditorFind(String(repeating: "ab ", count: 9000), "ab", sensitive: true); check(many.hits.count == EditorFind.limit && many.more && many.hits[4999].location == 4999 * 3, "limit")
    let big = String(repeating: "é = f(1)\n", count: 25_000), start = ProcessInfo.processInfo.systemUptime, g = EditorFind(big, "f(", sensitive: false)
    check(g.hits.count == 5000 && ProcessInfo.processInfo.systemUptime - start < 1.5, "a large script: \(ProcessInfo.processInfo.systemUptime - start) s")
}
// --- tốc độ: 256 KiB
let big = Array(String(repeating: "local x = f(\"a\", 12) -- chú thích\nif x then y() end\n", count: 5000).utf16)
let t0 = ProcessInfo.processInfo.systemUptime
let tk = LuaScan.tokens(big)
let dt = ProcessInfo.processInfo.systemUptime - t0
check(tk.count == 5000 * 7 && dt < 1.0, "tách \(big.count) đơn vị: \(tk.count) token, \(dt) s")
for z in [NSRange(location: 1000, length: 200), NSRange(location: 0, length: 1), NSRange(location: big.count - 3, length: 3), NSRange(location: 50, length: 0), NSRange(location: big.count, length: 0)] {
    let want = tk.filter { NSMaxRange($0.range) > z.location && $0.range.location < NSMaxRange(z) }, got = Array(LuaScan.slice(tk, in: z))
    check(got.map(\.range) == want.map(\.range) && (z.length < 200 || got.count > 10), "cắt theo vùng \(z): \(got.count) / \(want.count)")
}
var n = 0; let cut = LuaScan.tokens(big, cancelled: { n += 1; return true }); check(n == 1 && cut.count < tk.count / 20, "huỷ thì dừng ngay: \(cut.count) token")
// một dòng 256 KiB: mỗi phím phải tính lại dòng/bề rộng/đoạn đổi trong vài mili-giây
let long = Array(String(repeating: "x=1;", count: 65_536).utf16), t2 = ProcessInfo.processInfo.systemUptime
for _ in 0 ..< 10 { _ = EditorCore.lineStarts(long); _ = EditorCore.longestLine(long, width: 4); _ = EditorCore.changed(long, long) }
let each = (ProcessInfo.processInfo.systemUptime - t2) / 10; check(each < 0.05, "một dòng 256 KiB: \(each) s mỗi phím")
if CommandLine.arguments.contains("time") { print("tách 256 KiB \(dt * 1000) ms; mỗi phím trên dòng 256 KiB \(each * 1000) ms") }
// --- port fields: a prefix or a number out of range is never set
do {
    var d = PortDraft(8080); var seen: [Int] = []
    for t in ["7", "70", "700", "7000", "70000"] { d.text = t; seen.append(d.port) }
    eq(seen == [8080, 8080, 8080, 7000, 8080] ? "ok" : "\(seen)", "ok", "port: 70000 brings the old one back"); d.settle(); eq(d.text, "8080", "port: settled")
    for (t, w) in [("1023", 8080), ("1024", 1024), ("65535", 65535), ("65536", 8080), ("", 8080), ("-9000", 8080), ("+9000", 8080), ("9 000", 8080), ("٩٠٠٠", 8080)] { var d = PortDraft(8080); d.text = t; d.settle(); eq(String(d.port), String(w), "port \(t)") }
}
// The field and its setting together, as PortEntry connects them: − and + go on from the typed number, valid or not, and the setting changes once.
do {
    var value = 8080, sets = 0, d = PortDraft(value)
    func plus(_ by: Int) { let n = d.base(value) + by; d.step(to: n); if value != n { value = n; sets += 1 }; d.follow(value, typing: true) }
    d.text = "9000"; plus(1); eq("\(value) \(d.text) \(sets)", "9001 9001 1", "port: + while 9000 is being typed")
    d.text = "70000"; plus(-1); eq("\(value) \(d.text) \(sets)", "9000 9000 2", "port: - after a number out of range")
    d.text = "95"; d.follow(9000, typing: true); eq(d.text, "95", "port: its own setting does not disturb the typing"); d.follow(5000, typing: true); eq(d.text, "5000", "port: a change from elsewhere")
    eq(String(PortDraft(0).base(8080)), "8080", "port: before the field appears")
}
// The search of the settings and of the application list, as typed without accents.
for (label, words, want) in [("Dịch vụ mạng", "mang", true), ("Dịch vụ mạng", "DICH VU", true), ("Tự động hóa", "dong", true), ("Tự động hóa", "động", true), ("Đặt lại", "dat", true), ("Đặt lại", "đat", true), ("Số dòng", "mang", false), ("ABC", "", false)] {
    eq(String(looseMatch(label, words)), String(want), "search \(label) / \(words)")
}
if fails == 0 { print("EDITORCORE OK") } else { print("EDITORCORE FAIL (\(fails))"); exit(1) }
