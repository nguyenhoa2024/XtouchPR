import Foundation

/// Bộ tách token Lua theo đơn vị UTF-16 (chỉ số dùng thẳng cho UITextView/NSTextStorage) — tuyến tính, không dựng mảng
/// Character. Cùng quy tắc với `LuaSyntax.parts` (kiểm đối chiếu trong tests/editorcore). Chỉ để TÔ MÀU/khớp ngoặc.
enum LuaScan {
    struct Token: Equatable {
        let kind: LuaSyntax.Kind
        let range: NSRange
    }

    private static let keywords: Set<String> = [
        "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
        "goto", "if", "in", "local", "nil", "not", "or", "repeat", "return",
        "then", "true", "until", "while",
    ]

    static func isNewline(_ c: UInt16) -> Bool { c == 10 || c == 13 || c == 0x0B || c == 0x0C || c == 0x85 || c == 0x2028 || c == 0x2029 }
    static func isWord(_ c: UInt16) -> Bool {
        (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95
            || (c >= 0x80 && !isNewline(c) && c != 0xA0 && c != 0x3000 && !(0xD800 ... 0xDFFF).contains(c))   // emoji không phải chữ
    }
    private static func isDigit(_ c: UInt16) -> Bool { c >= 48 && c <= 57 }
    private static func isHex(_ c: UInt16) -> Bool { isDigit(c) || (c >= 65 && c <= 70) || (c >= 97 && c <= 102) }

    /// Token khác "thường" (từ khoá, chuỗi, chú thích, số), tăng dần theo vị trí, không chồng nhau.
    static func tokens(_ u: [UInt16], cancelled: () -> Bool = { false }) -> [Token] {
        var out: [Token] = []
        let n = u.count
        var i = 0, steps = 0
        func at(_ k: Int) -> UInt16 { k < n ? u[k] : 0 }
        /// "[[" / "[==[" bắt đầu tại k -> vị trí ngay sau dấu đóng (hoặc hết văn bản).
        func longEnd(_ k: Int) -> Int? {
            guard at(k) == 0x5B else { return nil }
            var open = k + 1
            while at(open) == 0x3D { open += 1 }
            guard at(open) == 0x5B else { return nil }
            let level = open - k - 1
            var j = open + 1
            while j < n {
                if u[j] == 0x5D {
                    var c = j + 1
                    while at(c) == 0x3D { c += 1 }
                    if c - j - 1 == level && at(c) == 0x5D { return c + 1 }
                    j = c
                } else { j += 1 }
            }
            return n
        }
        while i < n {
            steps += 1
            if steps & 4095 == 0 && cancelled() { return out }
            let c = u[i], start = i
            if c == 0x2D && at(i + 1) == 0x2D {
                i += 2
                if let e = longEnd(i) { i = e } else { while i < n && !isNewline(u[i]) { i += 1 } }
                out.append(Token(kind: .comment, range: NSRange(location: start, length: i - start)))
            } else if c == 0x27 || c == 0x22 {
                i += 1
                while i < n && !isNewline(u[i]) {
                    let ch = u[i]
                    i += 1
                    if ch == c { break }
                    if ch == 0x5C && i < n {
                        let e = u[i]
                        i += e == 13 && at(i + 1) == 10 ? 2 : 1            // "\<CRLF>" là một dấu xuống dòng
                        if e == 0x7A { while i < n && (u[i] == 32 || u[i] == 9 || isNewline(u[i])) { i += 1 } }   // \z
                    }
                }
                out.append(Token(kind: .literal, range: NSRange(location: start, length: i - start)))
            } else if let e = longEnd(i) {
                i = e
                out.append(Token(kind: .literal, range: NSRange(location: start, length: i - start)))
            } else if isDigit(c) || (c == 0x2E && isDigit(at(i + 1))) {
                let hex = c == 48 && (at(i + 1) == 0x78 || at(i + 1) == 0x58)
                if hex { i += 2 }
                func digits() { while i < n && (hex ? isHex(u[i]) : isDigit(u[i])) { i += 1 } }
                digits()
                if at(i) == 0x2E && at(i + 1) != 0x2E { i += 1; digits() }
                let e = at(i)
                if hex ? (e == 0x70 || e == 0x50) : (e == 0x65 || e == 0x45) {
                    i += 1
                    if at(i) == 0x2B || at(i) == 0x2D { i += 1 }
                    while i < n && isDigit(u[i]) { i += 1 }
                }
                out.append(Token(kind: .number, range: NSRange(location: start, length: i - start)))
            } else if isWord(c) {
                while i < n && isWord(u[i]) { i += 1 }
                if i - start <= 8, keywords.contains(String(decoding: u[start ..< i], as: UTF16.self)) {
                    out.append(Token(kind: .keyword, range: NSRange(location: start, length: i - start)))
                }
            } else if c == 0x2E && at(i + 1) == 0x2E {
                i += at(i + 2) == 0x2E ? 3 : 2
            } else { i += 1 }
        }
        return out
    }

    /// Các token giao với `range` (tìm nhị phân — chỉ tô phần đang hiển thị).
    static func slice(_ tokens: [Token], in range: NSRange) -> ArraySlice<Token> {
        var lo = 0, hi = tokens.count
        while lo < hi { let m = (lo + hi) / 2; if NSMaxRange(tokens[m].range) <= range.location { lo = m + 1 } else { hi = m } }
        var end = lo
        while end < tokens.count && tokens[end].range.location < NSMaxRange(range) { end += 1 }
        return tokens[lo ..< end]
    }

    /// Token chứa vị trí `p` (bên trong, không tính biên đầu).
    static func inside(_ tokens: [Token], _ p: Int) -> Token? {
        slice(tokens, in: NSRange(location: max(0, p - 1), length: 1)).first { $0.range.location < p && p < NSMaxRange($0.range) }
    }
}

/// Quy tắc soạn thảo của khung UITextView (iOS/CodeEditor.swift): thuần, chỉ số UTF-16, có test (tests/editorcore).
/// Mỗi hàm trả `Edit` = thay `range` bằng `text` rồi đặt vùng chọn; nil = để hệ thống tự xử lý phím đó.
enum EditorCore {
    /// How far a form scrolls so that the editor in it stands above the keyboard. All heights on the screen: the box with its line of buttons, the caret, the visible top of the page, the keyboard.
    /// A box that does not fit goes to the top of the page; then the caret decides.
    static func rise(box: ClosedRange<Double>, caret: Double, page: Double, keyboard: Double) -> Double {
        let way = max(0, min(box.upperBound - keyboard + 8, box.lowerBound - page))
        return caret - way > keyboard - 8 ? caret - keyboard + 8 : way
    }
    struct Options: Equatable {
        var width = 4            // số cột một mức thụt (1…8)
        var soft = true          // khoảng trắng thay cho Tab
        var autoIndent = false
        var autoBrackets = false
        var unit: String { soft ? String(repeating: " ", count: min(8, max(1, width))) : "\t" }
        var columns: Int { min(8, max(1, width)) }
    }

    struct Edit: Equatable {
        var range: NSRange
        var text: String
        var select: NSRange
        func apply(to s: String) -> String { (s as NSString).replacingCharacters(in: range, with: text) }
    }

    // MARK: - dòng

    /// Vị trí đầu mỗi dòng. CRLF là MỘT dấu xuống dòng. Luôn có phần tử 0.
    static func lineStarts(_ u: [UInt16]) -> [Int] { lineStarts(u[...]) }
    static func lineStarts(_ u: ArraySlice<UInt16>) -> [Int] {
        var out = [u.startIndex], i = u.startIndex
        while i < u.endIndex {
            if u[i] == 13 { i += i + 1 < u.endIndex && u[i + 1] == 10 ? 2 : 1; out.append(i) }
            else if u[i] == 10 || u[i] == 0x2028 || u[i] == 0x2029 || u[i] == 0x85 { i += 1; out.append(i) }
            else { i += 1 }
        }
        return out
    }

    /// Chỉ số dòng (0…) chứa vị trí `p`.
    static func line(_ starts: [Int], at p: Int) -> Int {
        var lo = 0, hi = starts.count
        while lo < hi { let m = (lo + hi) / 2; if starts[m] <= p { lo = m + 1 } else { hi = m } }
        return max(0, lo - 1)
    }

    private static func isBreak(_ c: UInt16) -> Bool { c == 10 || c == 13 || c == 0x2028 || c == 0x2029 || c == 0x85 }
    private static func isBlank(_ c: UInt16) -> Bool { c == 32 || c == 9 }

    /// Đầu dòng chứa `p`.
    static func lineStart(_ s: NSString, _ p: Int) -> Int {
        var i = min(max(0, p), s.length)
        while i > 0 {
            let c = s.character(at: i - 1)
            if isBreak(c) {
                if c == 13 && i < s.length && s.character(at: i) == 10 { i -= 1; continue }     // giữa CR và LF
                break
            }
            i -= 1
        }
        return i
    }
    /// Cuối phần chữ của dòng chứa `p` (không gồm dấu xuống dòng).
    static func lineEnd(_ s: NSString, _ p: Int) -> Int {
        var i = min(max(0, p), s.length)
        while i < s.length && !isBreak(s.character(at: i)) { i += 1 }
        return i
    }
    /// Đầu dòng kế tiếp (hoặc hết văn bản).
    static func nextLine(_ s: NSString, _ p: Int) -> Int {
        let e = lineEnd(s, p)
        guard e < s.length else { return e }
        return e + (s.character(at: e) == 13 && e + 1 < s.length && s.character(at: e + 1) == 10 ? 2 : 1)
    }
    /// Khoảng trắng đầu dòng bắt đầu tại `start`.
    static func leading(_ s: NSString, _ start: Int) -> String {
        var i = start
        while i < s.length && isBlank(s.character(at: i)) { i += 1 }
        return s.substring(with: NSRange(location: start, length: i - start))
    }
    /// Số cột của khoảng trắng đầu dòng (Tab nhảy tới bội `width`) — thụt treo cho dòng bị gói.
    static func columns(_ blank: String, width: Int) -> Int {
        let w = max(1, width)
        return blank.utf16.reduce(0) { $1 == 9 ? ($0 / w + 1) * w : $0 + 1 }
    }
    /// The same for the line that starts at `p`.
    static func indent(_ u: [UInt16], _ p: Int, width: Int) -> Int {
        let w = max(1, width)
        var i = p, n = 0
        while i < u.count, isBlank(u[i]) { n = u[i] == 9 ? (n / w + 1) * w : n + 1; i += 1 }
        return n
    }
    /// Kiểu xuống dòng của văn bản (theo dấu đầu tiên) — Enter chèn đúng kiểu đang dùng.
    static func newline(_ s: NSString, near p: Int) -> String {
        let e = lineEnd(s, 0)
        guard e < s.length else { return "\n" }
        if s.character(at: e) == 13 { return e + 1 < s.length && s.character(at: e + 1) == 10 ? "\r\n" : "\r" }
        return "\n"
    }

    // MARK: - gõ

    private static let pairs: [UInt16: UInt16] = [0x28: 0x29, 0x5B: 0x5D, 0x7B: 0x7D]     // ( [ {
    private static let closers: Set<UInt16> = [0x29, 0x5D, 0x7D]
    private static let quotes: Set<UInt16> = [0x22, 0x27]
    private static let dedent: Set<String> = ["end", "else", "elseif", "until", "}", ")"]

    private static func scalar(_ c: UInt16) -> String { String(decoding: [c], as: UTF16.self) }

    /// Dòng `text` (bỏ chuỗi/chú thích) kết thúc bằng thứ mở khối: then/do/else/repeat, `function …(…)`, "{" hay "(".
    static func opensBlock(_ text: String) -> Bool {
        let u = Array(text.utf16)
        let tokens = LuaScan.tokens(u)
        var code = u
        for t in tokens where t.kind == .comment || t.kind == .literal {
            for i in t.range.location ..< NSMaxRange(t.range) { code[i] = t.kind == .comment ? 32 : 1 }
        }
        while let l = code.last, isBlank(l) { code.removeLast() }
        guard let last = code.last else { return false }
        if last == 0x7B || last == 0x28 { return true }
        let words = tokens.filter { $0.kind == .keyword }
        guard let kw = words.last else { return false }
        let name = String(decoding: u[kw.range.location ..< NSMaxRange(kw.range)], as: UTF16.self)
        if ["then", "do", "else", "repeat"].contains(name) { return NSMaxRange(kw.range) == code.count }
        return name == "function" && last == 0x29                                    // "function f(a)" chưa có end cùng dòng
    }

    /// Trong chuỗi/chú thích tại cuối `prefix` (phần dòng trước con trỏ)?
    private static func inText(_ prefix: String) -> Bool {
        let u = Array(prefix.utf16)
        guard let t = LuaScan.tokens(u).last, NSMaxRange(t.range) == u.count else { return false }
        if t.kind == .comment { return true }
        guard t.kind == .literal, t.range.length > 0 else { return false }
        let q = u[t.range.location]
        if quotes.contains(q) {
            // chuỗi đã đóng: ký tự cuối là dấu nháy không bị thoát
            guard t.range.length > 1, u[u.count - 1] == q else { return true }
            var slashes = 0, k = u.count - 2
            while k > t.range.location && u[k] == 0x5C { slashes += 1; k -= 1 }
            return slashes % 2 == 1
        }
        return u[u.count - 1] != 0x5D                                                 // [[ … chưa ]]
    }

    /// Số ngoặc mở `open` trừ ngoặc đóng `close` ngoài chuỗi/chú thích trên một dòng.
    private static func balance(_ line: String, _ open: UInt16, _ close: UInt16) -> Int {
        let u = Array(line.utf16), skip = LuaScan.tokens(u).filter { $0.kind == .comment || $0.kind == .literal }
        var n = 0, k = 0                                                       // tokens are sorted: walk in parallel, a 2 MiB line is scanned once
        for (i, c) in u.enumerated() where c == open || c == close {
            while k < skip.count && NSMaxRange(skip[k].range) <= i { k += 1 }
            if k < skip.count && skip[k].range.location <= i { continue }
            n += c == open ? 1 : -1
        }
        return n
    }

    /// Mức thụt "tự nhiên" và mức cho từ đóng khối của dòng bắt đầu tại `start`, suy từ dòng không trống phía trên.
    private static func expected(_ s: NSString, _ start: Int, _ o: Options) -> (body: String, closing: String)? {
        var p = start
        while p > 0 {
            let prev = lineStart(s, p - 1 - (p >= 2 && s.character(at: p - 1) == 10 && s.character(at: p - 2) == 13 ? 1 : 0))
            let end = lineEnd(s, prev)
            let text = s.substring(with: NSRange(location: prev, length: end - prev))
            if text.utf16.contains(where: { !isBlank($0) }) {
                let ind = leading(s, prev)
                return opensBlock(text) ? (ind + o.unit, ind) : (ind, removeUnit(ind, o))
            }
            p = prev
        }
        return nil
    }

    /// Bỏ một mức thụt ở cuối khoảng trắng đầu dòng.
    static func removeUnit(_ blank: String, _ o: Options) -> String {
        var u = Array(blank.utf16)
        guard let last = u.last else { return "" }
        if last == 9 { u.removeLast(); return String(decoding: u, as: UTF16.self) }
        var n = 0
        while n < o.columns, let l = u.last, l == 32 { u.removeLast(); n += 1 }
        return String(decoding: u, as: UTF16.self)
    }

    /// Người dùng gõ `typed` (một phím) thay cho vùng chọn `sel`.
    static func type(_ typed: String, in s: NSString, at sel: NSRange, _ o: Options) -> Edit? {
        guard NSMaxRange(sel) <= s.length else { return nil }
        let u = Array(typed.utf16)
        if typed == "\n" || typed == "\r\n" || typed == "\r" {
            if o.autoIndent { return enter(s, sel, o) }
            let nl = newline(s, near: sel.location)                              // a file from Windows keeps its line ends
            return nl == typed ? nil : Edit(range: sel, text: nl, select: NSRange(location: sel.location + nl.utf16.count, length: 0))
        }
        if typed == "\t" { return tab(s, sel, o) }
        guard u.count == 1, let c = u.first else { return nil }
        let start = lineStart(s, sel.location)
        let before = s.substring(with: NSRange(location: start, length: sel.location - start))
        let after = NSMaxRange(sel)
        let next: UInt16? = after < s.length ? s.character(at: after) : nil
        if o.autoBrackets {
            if let close = pairs[c] ?? (quotes.contains(c) ? c : nil), sel.length > 0 {     // bao quanh vùng chọn
                let body = s.substring(with: sel)
                return Edit(range: sel, text: typed + body + scalar(close), select: NSRange(location: sel.location + 1, length: sel.length))
            }
            if sel.length == 0 {
                let free = next.map { isBlank($0) || isBreak($0) || closers.contains($0) || $0 == 0x2C || $0 == 0x3B } ?? true
                if let close = pairs[c], free, !inText(before) {
                    return Edit(range: sel, text: typed + scalar(close), select: NSRange(location: sel.location + 1, length: 0))
                }
                if closers.contains(c), next == c, let open = pairs.first(where: { $0.value == c })?.key, !inText(before) {
                    let whole = s.substring(with: NSRange(location: start, length: lineEnd(s, after) - start))
                    if balance(whole, open, c) <= 0 {                                      // bước qua dấu đóng có sẵn
                        return Edit(range: NSRange(location: after, length: 0), text: "", select: NSRange(location: after + 1, length: 0))
                    }
                }
                if quotes.contains(c) {
                    let text = inText(before)
                    if next == c && text && !before.hasSuffix("\\") {
                        return Edit(range: NSRange(location: after, length: 0), text: "", select: NSRange(location: after + 1, length: 0))
                    }
                    let prev = before.utf16.last
                    if !text && free && !(prev.map { LuaScan.isWord($0) || quotes.contains($0) } ?? false) {
                        return Edit(range: sel, text: typed + typed, select: NSRange(location: sel.location + 1, length: 0))
                    }
                }
            }
        }
        guard o.autoIndent, sel.length == 0, let want = expected(s, start, o) else { return nil }
        let blank = leading(s, start), word = String(before.dropFirst(blank.count))
        func reindent(_ ind: String) -> Edit? {
            guard ind != blank else { return nil }
            let text = ind + word + typed
            return Edit(range: NSRange(location: start, length: sel.location - start), text: text,
                        select: NSRange(location: start + text.utf16.count, length: 0))
        }
        // Lùi khi dòng vừa thành từ đóng khối (chỉ khi đang thụt sâu hơn); trả thụt khi gõ tiếp thành tên khác ("endpoint").
        if dedent.contains(word + typed), next.map({ !LuaScan.isWord($0) }) ?? true,
           columns(blank, width: o.columns) > columns(want.closing, width: o.columns) { return reindent(want.closing) }
        if LuaScan.isWord(c), dedent.contains(word), !dedent.contains(word + typed), word != "else" || typed != "i",
           word + typed != "elseif", blank == want.closing { return reindent(want.body) }
        return nil
    }

    private static func enter(_ s: NSString, _ sel: NSRange, _ o: Options) -> Edit {
        let start = lineStart(s, sel.location)
        let before = s.substring(with: NSRange(location: start, length: sel.location - start))
        let blank = String(leading(s, start).prefix(before.count))
        let nl = newline(s, near: sel.location), opens = opensBlock(before)
        let after = NSMaxRange(sel)
        let inner = nl + blank + (opens ? o.unit : "")
        if opens, let last = before.trimmingCharacters(in: .whitespaces).utf16.last, let close = pairs[last], after < s.length,
           s.character(at: after) == close {                                              // {|} -> ba dòng
            return Edit(range: sel, text: inner + nl + blank, select: NSRange(location: sel.location + inner.utf16.count, length: 0))
        }
        return Edit(range: sel, text: inner, select: NSRange(location: sel.location + inner.utf16.count, length: 0))
    }

    /// Phím Tab: vùng chọn nhiều dòng -> thụt khối; còn lại chèn tới mốc cột kế tiếp.
    static func tab(_ s: NSString, _ sel: NSRange, _ o: Options) -> Edit {
        if sel.length > 0, lineStart(s, sel.location) != lineStart(s, NSMaxRange(sel)) { return shift(s, sel, o, right: true) }
        guard o.soft else { return Edit(range: sel, text: "\t", select: NSRange(location: sel.location + 1, length: 0)) }
        let start = lineStart(s, sel.location)
        let col = columnOf(s.substring(with: NSRange(location: start, length: sel.location - start)), o.columns)
        let n = o.columns - col % o.columns
        return Edit(range: sel, text: String(repeating: " ", count: n), select: NSRange(location: sel.location + n, length: 0))
    }

    private static func columnOf(_ prefix: String, _ width: Int) -> Int {
        prefix.reduce(0) { $1 == "\t" ? ($0 / width + 1) * width : $0 + 1 }
    }

    /// Xoá lùi: cặp ngoặc rỗng -> xoá cả hai; trong khoảng trắng đầu dòng (thụt bằng dấu cách) -> lùi một mức.
    static func backspace(_ s: NSString, _ sel: NSRange, _ o: Options) -> Edit? {
        guard sel.length == 0, sel.location > 0, sel.location <= s.length else { return nil }
        let p = sel.location, prev = s.character(at: p - 1)
        if o.autoBrackets, p < s.length {
            let next = s.character(at: p)
            // Two adjacent quotes are an empty pair only when the one before the caret OPENS a string: not in "\"|" or "a"|"b".
            let opening = { () -> Bool in let start = lineStart(s, p - 1); return !inText(s.substring(with: NSRange(location: start, length: p - 1 - start))) }
            if pairs[prev] == next || (quotes.contains(prev) && prev == next && opening()) {
                return Edit(range: NSRange(location: p - 1, length: 2), text: "", select: NSRange(location: p - 1, length: 0))
            }
        }
        guard o.soft, o.autoIndent, prev == 32 else { return nil }
        let start = lineStart(s, p)
        let before = s.substring(with: NSRange(location: start, length: p - start))
        guard before.utf16.allSatisfy({ $0 == 32 }), before.count > 1 else { return nil }
        let n = (before.count - 1) % o.columns + 1
        guard n > 1 else { return nil }
        return Edit(range: NSRange(location: p - n, length: n), text: "", select: NSRange(location: p - n, length: 0))
    }

    // MARK: - thao tác theo dòng

    /// Vùng trọn dòng phủ vùng chọn (không gồm dấu xuống dòng cuối). Vùng chọn kết thúc ở đầu dòng -> không tính dòng đó.
    static func block(_ s: NSString, _ sel: NSRange) -> NSRange {
        let a = lineStart(s, sel.location)
        var e = NSMaxRange(sel)
        if sel.length > 0, e > a, lineStart(s, e) == e { e = lineEnd(s, lineStart(s, max(a, e - 1))) } else { e = lineEnd(s, e) }
        return NSRange(location: a, length: max(0, e - a))
    }

    private static func mapLines(_ s: NSString, _ sel: NSRange, _ f: (String) -> String) -> Edit {
        let b = block(s, sel)
        let old = s.substring(with: b) as NSString
        var out = "", p = 0
        repeat {
            let e = lineEnd(old, p), n = nextLine(old, p)
            out += f(old.substring(with: NSRange(location: p, length: e - p))) + old.substring(with: NSRange(location: e, length: n - e))
            if n == e { break }
            p = n
            if p == old.length { out += f(""); break }
        } while true
        return Edit(range: b, text: out, select: NSRange(location: b.location, length: out.utf16.count))
    }

    /// Thụt/lùi các dòng được chọn. Một con trỏ (không chọn) -> giữ con trỏ ở đúng chữ.
    static func shift(_ s: NSString, _ sel: NSRange, _ o: Options, right: Bool) -> Edit {
        var e = mapLines(s, sel) { line in
            if right { return line.isEmpty ? line : line.hasPrefix("\u{FEFF}") ? "\u{FEFF}" + o.unit + String(line.dropFirst()) : o.unit + line }
            let blank = String(line.prefix { $0 == " " || $0 == "\t" })
            return blank.isEmpty ? line : removeFirstUnit(blank, o) + line.dropFirst(blank.count)
        }
        if sel.length == 0 {
            let delta = e.text.utf16.count - e.range.length
            e.select = NSRange(location: max(e.range.location, sel.location + delta), length: 0)
        }
        return e
    }

    private static func removeFirstUnit(_ blank: String, _ o: Options) -> String {
        if blank.hasPrefix("\t") { return String(blank.dropFirst()) }
        return String(blank.dropFirst(min(o.columns, blank.prefix { $0 == " " }.count)))
    }

    /// Bật/tắt "-- " cho các dòng được chọn: mọi dòng không trống đã là chú thích -> bỏ; còn lại -> thêm ở mức thụt nhỏ nhất.
    static func comment(_ s: NSString, _ sel: NSRange) -> Edit {
        let old = s.substring(with: block(s, sel)) as NSString
        var rows: [String] = [], p = 0
        while true {
            let e = lineEnd(old, p), n = nextLine(old, p)
            rows.append(old.substring(with: NSRange(location: p, length: e - p)))
            if n == e { break }
            p = n
        }
        let used = rows.filter { !$0.allSatisfy { $0 == " " || $0 == "\t" } }
        func body(_ l: String) -> Substring { l.drop { $0 == " " || $0 == "\t" } }
        let off = !used.isEmpty && used.allSatisfy { body($0).hasPrefix("--") }
        let depth = used.map { $0.count - body($0).count }.min() ?? 0
        var e = mapLines(s, sel) { line in
            if used.isEmpty { return line + "-- " }
            if line.allSatisfy({ $0 == " " || $0 == "\t" }) { return line }
            if off {
                let b = body(line), head = line.prefix(line.count - b.count)
                return String(head) + b.dropFirst(b.hasPrefix("-- ") ? 3 : 2)
            }
            return String(line.prefix(depth)) + "-- " + line.dropFirst(depth)
        }
        if sel.length == 0 {
            let delta = e.text.utf16.count - e.range.length
            e.select = NSRange(location: min(NSMaxRange(e.range) + delta, max(e.range.location, sel.location + delta)), length: 0)
        }
        return e
    }

    /// Nhân đôi các dòng được chọn xuống dưới; vùng chọn chuyển sang bản mới.
    static func duplicate(_ s: NSString, _ sel: NSRange) -> Edit {
        let b = block(s, sel), text = s.substring(with: b), nl = newline(s, near: b.location)
        let shift = b.length + nl.utf16.count
        return Edit(range: NSRange(location: NSMaxRange(b), length: 0), text: nl + text,
                    select: NSRange(location: sel.location + shift, length: sel.length))               // dấu xuống dòng cuối khối nay nằm sau bản mới: vùng chọn giữ nguyên độ dài
    }

    /// Xoá trọn các dòng được chọn.
    static func deleteLines(_ s: NSString, _ sel: NSRange) -> Edit {
        let b = block(s, sel), next = nextLine(s, NSMaxRange(b))
        if next > NSMaxRange(b) { return Edit(range: NSRange(location: b.location, length: next - b.location), text: "", select: NSRange(location: b.location, length: 0)) }
        var a = b.location                                                             // dòng cuối: xoá cả dấu xuống dòng phía trước
        if a > 0 { a -= a >= 2 && s.character(at: a - 1) == 10 && s.character(at: a - 2) == 13 ? 2 : 1 }
        return Edit(range: NSRange(location: a, length: NSMaxRange(b) - a), text: "", select: NSRange(location: lineStart(s, a), length: 0))
    }

    /// Đổi chỗ khối dòng được chọn với dòng trên/dưới. nil = đã ở biên.
    static func moveLines(_ s: NSString, _ sel: NSRange, up: Bool) -> Edit? {
        let b = block(s, sel), text = s.substring(with: b)
        // Vùng chọn được phép gồm cả dấu xuống dòng ngay sau khối (chọn tới đầu dòng kế): cắt mất nó thì lần chuyển sau sẽ hiểu
        // là không gồm dòng trống cuối khối.
        func select(_ at: Int, _ tail: Int) -> NSRange {
            NSRange(location: at + sel.location - b.location, length: min(sel.length, NSMaxRange(b) - sel.location + tail))
        }
        if up {
            guard b.location > 0 else { return nil }
            let brk = b.location >= 2 && s.character(at: b.location - 1) == 10 && s.character(at: b.location - 2) == 13 ? 2 : 1
            let prev = lineStart(s, b.location - brk), nl = s.substring(with: NSRange(location: b.location - brk, length: brk))
            let above = s.substring(with: NSRange(location: prev, length: b.location - brk - prev))
            return Edit(range: NSRange(location: prev, length: NSMaxRange(b) - prev), text: text + nl + above,
                        select: select(prev, brk))
        }
        let next = nextLine(s, NSMaxRange(b))
        guard next > NSMaxRange(b) else { return nil }
        let nl = s.substring(with: NSRange(location: NSMaxRange(b), length: next - NSMaxRange(b))), end = lineEnd(s, next)
        let below = s.substring(with: NSRange(location: next, length: end - next))
        let moved = b.location + below.utf16.count + nl.utf16.count
        return Edit(range: NSRange(location: b.location, length: end - b.location), text: below + nl + text,
                    select: select(moved, nextLine(s, end) - end))
    }

    /// Bề rộng (cột) của dòng dài nhất — bề rộng nội dung khi tắt tự xuống dòng. Chữ rộng (CJK, emoji) tính 2 cột.
    static func longestLine(_ u: [UInt16], width: Int) -> Int { longestLine(u[...], width: width) }
    static func longestLine(_ u: ArraySlice<UInt16>, width: Int) -> Int {
        let w = max(1, width)
        var best = 0, col = 0
        for c in u {
            if isBreak(c) { best = max(best, col); col = 0 }
            else if c == 9 { col = (col / w + 1) * w }
            else if c >= 0x1100 && !(0xDC00 ... 0xDFFF).contains(c) { col += 2 }
            else if !(0xDC00 ... 0xDFFF).contains(c) { col += 1 }
        }
        return max(best, col)
    }

    /// Văn bản dạng UTF-16 kèm đầu dòng và bề rộng từng dòng, cập nhật theo ĐÚNG đoạn vừa sửa: gõ một phím trong tệp 2 MiB không quét lại cả tệp.
    struct LineMap {
        private(set) var units: [UInt16], starts: [Int]
        private var widths: [Int]
        let tab: Int
        var longest: Int { widths.max() ?? 0 }

        init(_ units: [UInt16] = [], tab: Int = 4) {
            self.units = units; self.tab = tab
            starts = EditorCore.lineStarts(units)
            widths = LineMap.widths(units, starts, end: units.count, tab)
        }
        private static func widths(_ u: [UInt16], _ starts: [Int], end: Int, _ tab: Int) -> [Int] {
            starts.indices.map { k in EditorCore.longestLine(u[starts[k] ..< (k + 1 < starts.count ? starts[k + 1] : end)], width: tab) }
        }
        /// Thay `old` (vị trí trước khi sửa) bằng `new`. Quét lại từ dòng chứa ký tự TRƯỚC chỗ sửa tới hết dòng chứa ký tự SAU chỗ sửa: CR và LF có thể vừa ghép vào nhau hoặc rời ra.
        mutating func replace(_ old: NSRange, with new: ArraySlice<UInt16>) {
            let a = old.location, b = NSMaxRange(old), delta = new.count - old.length
            let first = EditorCore.line(starts, at: max(0, a - 1)), last = EditorCore.line(starts, at: min(units.count, b + 1))
            let from = starts[first], tail = last + 1 < starts.count, end = (tail ? starts[last + 1] : units.count) + delta
            units.replaceSubrange(a ..< b, with: new)
            var fresh = EditorCore.lineStarts(units[from ..< end])
            if tail { fresh.removeLast() }                                                    // đầu dòng kế tiếp đã có sẵn trong phần đuôi
            let sizes = LineMap.widths(units, fresh, end: end, tab)
            if delta != 0 { for k in (last + 1) ..< starts.count { starts[k] += delta } }
            starts.replaceSubrange(first ... last, with: fresh)
            widths.replaceSubrange(first ... last, with: sizes)
        }
    }

    /// Gộp nhiều lần sửa liên tiếp của NSTextStorage (vị trí theo văn bản SAU lần sửa) thành một đoạn duy nhất.
    struct Pending: Equatable {
        private(set) var range = NSRange(location: NSNotFound, length: 0), delta = 0
        var isEmpty: Bool { range.location == NSNotFound }
        mutating func add(_ edited: NSRange, delta d: Int) {
            guard !isEmpty else { range = edited; delta = d; return }
            let before = NSMaxRange(edited) - d, end = NSMaxRange(range)                          // cuối đoạn vừa sửa, theo vị trí TRƯỚC lần này
            let moved = end >= before ? end + d : end > edited.location ? NSMaxRange(edited) : end
            let a = min(range.location, edited.location), b = max(moved, NSMaxRange(edited))
            range = NSRange(location: a, length: b - a); delta += d
        }
        /// Đoạn bị thay, theo văn bản cũ.
        var old: NSRange { NSRange(location: range.location, length: range.length - delta) }
    }

    /// So từng byte, nhanh như memcmp khi hai chuỗi nằm liền trong bộ nhớ.
    static func same(_ a: String, _ b: String) -> Bool {
        let quick = a.utf8.withContiguousStorageIfAvailable { x in b.utf8.withContiguousStorageIfAvailable { y in
            x.count == y.count && (x.baseAddress == y.baseAddress || x.count == 0 || memcmp(x.baseAddress!, y.baseAddress!, x.count) == 0) } }
        if let q = quick, let q { return q }
        return a.utf8.elementsEqual(b.utf8)
    }

    // MARK: - khác

    /// Ngoặc khớp với ngoặc ngay TRƯỚC hoặc ngay SAU con trỏ, bỏ qua chuỗi/chú thích. nil = không có / không khớp.
    static func bracketPair(_ u: [UInt16], tokens: [LuaScan.Token], caret: Int) -> (Int, Int)? {
        func code(_ i: Int) -> Bool {
            !LuaScan.slice(tokens, in: NSRange(location: i, length: 1)).contains { ($0.kind == .literal || $0.kind == .comment) && NSLocationInRange(i, $0.range) }
        }
        for i in [caret - 1, caret] where i >= 0 && i < u.count {
            let c = u[i]
            let forward = pairs[c] != nil
            guard forward || closers.contains(c), code(i) else { continue }
            var stack = 0, j = i
            // vùng chuỗi/chú thích được nhảy qua bằng danh sách token (không quét từng ký tự lại)
            while j >= 0 && j < u.count {
                if let t = LuaScan.slice(tokens, in: NSRange(location: j, length: 1)).first(where: { ($0.kind == .literal || $0.kind == .comment) && NSLocationInRange(j, $0.range) }) {
                    j = forward ? NSMaxRange(t.range) : t.range.location - 1
                    continue
                }
                let d = u[j]
                if pairs[d] != nil { stack += forward ? 1 : -1 } else if closers.contains(d) { stack += forward ? -1 : 1 }
                if stack == 0 {
                    let (open, close) = forward ? (c, d) : (d, c)
                    return pairs[open] == close ? (min(i, j), max(i, j)) : nil
                }
                j += forward ? 1 : -1
            }
            return nil
        }
        return nil
    }

    /// Phần của `new` khác với `old` (vị trí theo `new`) — để định dạng lại ĐÚNG các dòng vừa đổi sau khi dán nhiều dòng / hoàn tác, không chỉ quanh con trỏ.
    static func changed(_ old: [UInt16], _ new: [UInt16]) -> NSRange {
        var p = 0
        while p < old.count && p < new.count && old[p] == new[p] { p += 1 }
        var q = 0
        while q < old.count - p && q < new.count - p && old[old.count - 1 - q] == new[new.count - 1 - q] { q += 1 }
        return NSRange(location: p, length: new.count - q - p)
    }

    /// Thay đổi NHỎ NHẤT biến `old` thành `new` (bỏ phần đầu/cuối chung, không cắt đôi cặp thay thế) — cập nhật từ bên ngoài
    /// giữ được vị trí cuộn, hoàn tác và phần chưa đổi. nil = giống nhau từng byte.
    static func difference(_ old: String, _ new: String) -> Edit? {
        if same(old, new) { return nil }
        let a = Array(old.utf16), b = Array(new.utf16)
        var p = 0
        while p < a.count && p < b.count && a[p] == b[p] { p += 1 }
        func trail(_ c: UInt16) -> Bool { c & 0xFC00 == 0xDC00 }
        if p > 0, (p < a.count && trail(a[p])) || (p < b.count && trail(b[p])) { p -= 1 }
        var q = 0
        while q < a.count - p && q < b.count - p && a[a.count - 1 - q] == b[b.count - 1 - q] { q += 1 }
        if q > 0, trail(a[a.count - q]) { q -= 1 }
        let text = String(decoding: b[p ..< b.count - q], as: UTF16.self)
        return Edit(range: NSRange(location: p, length: a.count - q - p), text: text, select: NSRange(location: p + text.utf16.count, length: 0))
    }
}
