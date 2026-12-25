import Foundation

extension Character {
    /// Line break by the editor's rule (EditorCore.lineStarts) so line numbers agree everywhere. Form feed (0x0C) and vertical tab (0x0B) do not count.
    var endsLine: Bool { isNewline && self != "\u{0B}" && self != "\u{0C}" }
}

enum DocumentTools {
    static func lines(_ text: String) -> [String] {
        text.split(omittingEmptySubsequences: false, whereSeparator: { $0.endsLine }).map(String.init)
    }

    /// Converts only CRLF, CR, LF. U+2028, U+0085… are content (valid inside JSON strings) and stay.
    private static func endings(_ text: String, _ end: String) -> String {
        var out = "", start = text.startIndex
        for i in text.indices where text[i] == "\n" || text[i] == "\r" || text[i] == "\r\n" {
            out += text[start..<i]
            out += end
            start = text.index(after: i)
        }
        return out + text[start...]
    }

    /// Biểu thức chính quy (ICU, như NSRegularExpression); nil nếu mẫu không hợp lệ.
    static func regex(_ query: String, sensitive: Bool) -> NSRegularExpression? {
        guard !query.isEmpty else { return nil }
        return try? NSRegularExpression(pattern: query, options: sensitive ? [] : [.caseInsensitive])
    }

    /// Trần số kết quả HIỂN THỊ khi tìm (thay thế KHÔNG bị trần này — xem replace).
    static let matchLimit = 100_000
    /// Ngân sách thời gian mặc định cho một lần chạy regex (chặn biểu thức backtracking làm treo app — R8-02).
    static let regexBudget: TimeInterval = 2

    struct Hit {
        let range: Range<String.Index>
        let match: NSTextCheckingResult?          // nil với tìm chuỗi thường
    }

    struct SearchResult {
        var hits: [Hit] = []
        var truncated = false                     // dừng ở `limit`
        var timedOut = false                      // vượt ngân sách thời gian (regex)
        var badPattern = false
        var ranges: [Range<String.Index>] { hits.map(\.range) }
    }

    /// Tìm MỘT lần, dùng chung cho hiển thị lẫn thay thế (cùng danh sách -> cùng chỉ số — R8-05).
    /// Regex: chỉ nhận khớp KHÁC RỖNG và quy được về biên ký tự Swift; dừng khi đủ `limit`, khi hết `budget`
    /// (giây, kiểm qua .reportProgress — có hiệu lực cả trong lúc backtracking) hoặc khi `cancelled()` trả true.
    static func search(_ text: String, _ query: String, sensitive: Bool, regex useRegex: Bool,
                       limit: Int = matchLimit, budget: TimeInterval = regexBudget,
                       cancelled: () -> Bool = { false }) -> SearchResult {
        var result = SearchResult()
        guard !query.isEmpty, limit > 0 else { return result }
        // Chỉ nhận khoảng nằm đúng biên Character (Swift làm tròn chỉ số lệch biên -> thay sai chỗ — R8-05).
        func aligned(_ r: Range<String.Index>) -> Bool {
            r.lowerBound.samePosition(in: text) != nil && r.upperBound.samePosition(in: text) != nil
        }
        if useRegex {
            guard let re = regex(query, sensitive: sensitive) else { result.badPattern = true; return result }
            let deadline = Date().addingTimeInterval(budget)
            withoutActuallyEscaping(cancelled) { isCancelled in
                re.enumerateMatches(in: text, options: [.reportProgress],
                                    range: NSRange(text.startIndex..., in: text)) { match, _, stop in
                    if Date() >= deadline || isCancelled() { result.timedOut = true; stop.pointee = true; return }
                    guard let match, match.range.length > 0, let range = Range(match.range, in: text), aligned(range) else { return }
                    if result.hits.count >= limit { result.truncated = true; stop.pointee = true; return }
                    result.hits.append(Hit(range: range, match: match))
                }
            }
            return result
        }
        var start = text.startIndex
        var steps = 0
        while start < text.endIndex, let match = text.range(of: query,
                options: sensitive ? [] : [.caseInsensitive], range: start..<text.endIndex),
              match.upperBound > start {
            steps += 1
            if steps & 1023 == 0, cancelled() { result.timedOut = true; break }   // tác vụ bị huỷ (R9-03)
            if result.hits.count >= limit { result.truncated = true; break }
            if aligned(match) { result.hits.append(Hit(range: match, match: nil)) }
            start = match.upperBound
        }
        return result
    }

    static func matches(_ text: String, _ query: String, sensitive: Bool, regex useRegex: Bool = false) -> [Range<String.Index>] {
        search(text, query, sensitive: sensitive, regex: useRegex).ranges
    }

    enum ReplaceFailure: Error, Equatable { case tooLarge, timedOut, badPattern }

    /// Một mảnh của mẫu thay đã PHÂN TÍCH SẴN: chữ nguyên văn hoặc số nhóm bắt (chỉ nhóm TỒN TẠI).
    enum TemplatePiece: Equatable { case literal(String), group(Int) }

    /// Trần độ dài mẫu thay (byte UTF-8). Mẫu dài hơn 256 KiB không thể cho kết quả hợp lệ -> từ chối trước khi
    /// dựng mảng scalar (R9-04).
    static let templateLimit = 262_144

    /// Phân tích mẫu thay MỘT lần cho cả lần thay (R9-04): "\\" thoát ký tự kế; "$" + chữ số lấy nhiều chữ số nhất
    /// còn là số nhóm hợp lệ (như ICU); nhóm không tồn tại -> bỏ (luôn rỗng); "$" không kèm số -> nguyên văn.
    /// `groups` = numberOfRanges của biểu thức (nhóm 0 + số nhóm bắt), cố định cho mọi kết quả.
    static func parseTemplate(_ template: String, groups: Int) -> [TemplatePiece] {
        var pieces: [TemplatePiece] = [], literal = String.UnicodeScalarView()
        func flush() { if !literal.isEmpty { pieces.append(.literal(String(literal))); literal = String.UnicodeScalarView() } }
        let scalars = Array(template.unicodeScalars)
        func digit(_ k: Int) -> Int? {
            k < scalars.count && (48...57).contains(scalars[k].value) ? Int(scalars[k].value - 48) : nil
        }
        var i = 0
        while i < scalars.count {
            let c = scalars[i]
            if c == "\\", i + 1 < scalars.count { literal.append(scalars[i + 1]); i += 2; continue }
            if c == "$", let first = digit(i + 1) {
                var group = first, j = i + 2
                while let d = digit(j), group * 10 + d < groups { group = group * 10 + d; j += 1 }
                if group < groups { flush(); pieces.append(.group(group)) }
                i = j; continue
            }
            literal.append(c); i += 1
        }
        flush()
        return pieces
    }

    /// Dựng chuỗi thay cho MỘT kết quả từ mẫu đã phân tích, CÓ TRẦN byte (`budget`, R8-04) và điểm kiểm
    /// `tick()` mỗi mảnh (hết hạn/huỷ -> .timedOut — R9-04). Nhóm không khớp -> rỗng.
    static func render(_ pieces: [TemplatePiece], _ match: NSTextCheckingResult, in text: NSString, budget: Int,
                       tick: () -> Bool = { false }) -> Result<String, ReplaceFailure> {
        var out = "", used = 0
        for piece in pieces {
            if tick() { return .failure(.timedOut) }
            let value: String
            switch piece {
            case .literal(let s): value = s
            case .group(let g):
                let r = match.range(at: g)
                guard r.location != NSNotFound, r.length > 0 else { continue }
                guard r.length <= budget - used else { return .failure(.tooLarge) }   // UTF-16 ≤ UTF-8 về số đơn vị
                value = text.substring(with: r)
            }
            used += value.utf8.count
            guard used <= budget else { return .failure(.tooLarge) }
            out += value
        }
        return .success(out)
    }

    /// Tương thích: mở rộng mẫu cho một kết quả (phân tích + dựng); nil khi vượt `budget`.
    static func expand(_ template: String, _ match: NSTextCheckingResult, in text: NSString, budget: Int) -> String? {
        guard template.utf8.count <= templateLimit else { return nil }
        return try? render(parseTemplate(template, groups: match.numberOfRanges), match, in: text, budget: budget).get()
    }

    /// Thay một kết quả (index) hoặc TẤT CẢ. Thay tất cả xử lý MỌI kết quả (không cắt ở matchLimit — R8-03);
    /// regex hết ngân sách thời gian -> .timedOut (không thay một phần); kết quả > `cap` (mặc định 256 KiB) -> .tooLarge.
    /// regex = true: `replacement` là mẫu thay ($0, $1…, "\\" thoát), phân tích MỘT lần. Ngân sách `budget`
    /// (giây) tính CHUNG cho tìm + dựng chuỗi thay; `cancelled()` được kiểm định kỳ (R9-04).
    static func replacing(_ text: String, _ query: String, with replacement: String, sensitive: Bool,
                          index: Int? = nil, regex useRegex: Bool = false,
                          budget: TimeInterval = regexBudget, cap: Int = mocScriptLimit,
                          cancelled: () -> Bool = { false }) -> Result<String, ReplaceFailure> {
        guard replacement.utf8.count <= templateLimit else { return .failure(.tooLarge) }
        let deadline = Date().addingTimeInterval(budget)
        let found = search(text, query, sensitive: sensitive, regex: useRegex,
                           limit: index.map { $0 + 1 } ?? Int.max, budget: budget, cancelled: cancelled)
        if found.badPattern { return .failure(.badPattern) }
        if found.timedOut { return .failure(.timedOut) }
        var ops = 0
        func tick() -> Bool {
            ops += 1
            return ops & 1023 == 0 && (Date() >= deadline || cancelled())
        }
        let groups = found.hits.first?.match?.numberOfRanges ?? 1   // cố định cho mọi kết quả của cùng biểu thức
        let pieces = useRegex ? parseTemplate(replacement, groups: groups) : []
        let ns = text as NSString
        var output = "", start = text.startIndex
        for (n, hit) in found.hits.enumerated() where index == nil || index == n {
            if tick() { return .failure(.timedOut) }
            let prefix = text[start..<hit.range.lowerBound]
            let room = cap - output.utf8.count - prefix.utf8.count
            guard room >= 0 else { return .failure(.tooLarge) }
            let value: String
            if let match = hit.match {
                switch render(pieces, match, in: ns, budget: room, tick: tick) {
                case .success(let s): value = s
                case .failure(let f): return .failure(f)
                }
            } else {
                guard replacement.utf8.count <= room else { return .failure(.tooLarge) }
                value = replacement
            }
            output += prefix
            output += value
            start = hit.range.upperBound
        }
        output += text[start...]
        return output.utf8.count <= cap ? .success(output) : .failure(.tooLarge)
    }

    /// Tương thích chữ ký cũ: nil khi thất bại (mọi lý do).
    static func replace(_ text: String, _ query: String, with replacement: String,
                        sensitive: Bool, index: Int? = nil, regex useRegex: Bool = false) -> String? {
        try? replacing(text, query, with: replacement, sensitive: sensitive, index: index, regex: useRegex).get()
    }

    enum Operation { case left, right, comment, lf, crlf, cr }

    static func transform(_ text: String, _ operation: Operation, width: Int) -> String {
        let pad = String(repeating: " ", count: max(1, min(8, width)))
        switch operation {
        case .lf: return endings(text, "\n")
        case .crlf: return endings(text, "\r\n")
        case .cr: return endings(text, "\r")
        default: break
        }
        let rows = lines(text)
        let uncomment = rows.allSatisfy { $0.isEmpty || $0.hasPrefix("--") }
        var result = "", start = text.startIndex
        func append(_ line: Substring) {
            guard !line.isEmpty else { return }
            switch operation {
            case .right: if line.first == "\u{FEFF}" { result += "\u{FEFF}" + pad + String(line.dropFirst()) } else { result += pad + line }      // the mark of a UTF-8 file stays its first character
            case .left:
                let spaces = line.prefix(pad.count).prefix { $0 == " " }.count
                result += line.dropFirst(line.first == "\t" ? 1 : spaces)
            case .comment:
                if uncomment { result += line.dropFirst(line.hasPrefix("-- ") ? 3 : 2) }
                else { result += "-- " + line }
            default: break
            }
        }
        for i in text.indices where text[i].endsLine {
            append(text[start..<i])
            result.append(text[i])
            start = text.index(after: i)
        }
        append(text[start...])
        return result
    }

    static func display(_ source: String, numbered: Bool, visible: Bool) -> String {
        displayRows(source, numbered: numbered, visible: visible).joined(separator: "\n")
    }
    /// Từng dòng để xem trước; visible: hiện khoảng trắng, tab và dấu xuống dòng.
    static func displayRows(_ source: String, numbered: Bool, visible: Bool) -> [String] {
        let all = lines(source)
        return all.enumerated().map { i, line in
            let shown = visible ? line.replacingOccurrences(of: " ", with: "·")
                .replacingOccurrences(of: "\t", with: "→") : line
            return (numbered ? "\(i+1)  " : "") + shown + (visible && i + 1 < all.count ? "↵" : "")
        }
    }
    struct Stats: Equatable { let lines, characters, words: Int }
    static func stats(_ text: String) -> Stats {
        var rows = 1, count = 0, words = 0, inWord = false
        for c in text { count += 1; if c.endsLine { rows += 1 }; if c.isWhitespace { inWord = false } else if !inWord { inWord = true; words += 1 } }
        return Stats(lines: rows, characters: count, words: words)
    }

    static func history(_ lines: [String], matching query: String) -> [String] {
        query.isEmpty ? lines : lines.filter { $0.localizedCaseInsensitiveContains(query) }
    }
}

extension DocumentTools {
    /// Old scripts are often GBK, files from Windows UTF-16: read as what they are and saved the same way. 0x0632: kCFStringEncodingGB_18030_2000, which contains GBK and GB 2312.
    static let chinese = String.Encoding(rawValue: 0x8000_0632)
    static func decode(_ data: Data) -> (text: String, encoding: String.Encoding)? {
        let plain = String(decoding: data, as: UTF8.self)                    // keeps a mark at the start (EF BB BF), which String(data:) drops on some systems: it would be lost with the next save
        if plain.utf8.elementsEqual(data) { return (plain, .utf8) }
        for (mark, e) in [([0xFF, 0xFE], String.Encoding.utf16LittleEndian), ([0xFE, 0xFF], .utf16BigEndian)] as [([UInt8], String.Encoding)] where data.starts(with: mark) {
            let body = Data(data.dropFirst(2))
            return String(data: body, encoding: e).flatMap { $0.data(using: e) == body ? ($0, e) : nil }
        }
        guard !data.contains(0), let s = String(data: data, encoding: chinese), s.data(using: chinese) == data else { return nil }        // only what can be written back byte for byte
        return (s, chinese)
    }
    static func encode(_ text: String, _ e: String.Encoding) -> Data? {
        switch e {
        case .utf8: return Data(text.utf8)
        case .utf16LittleEndian: return text.data(using: e).map { Data([0xFF, 0xFE]) + $0 }
        case .utf16BigEndian: return text.data(using: e).map { Data([0xFE, 0xFF]) + $0 }
        default: return text.data(using: e)
        }
    }

    static func preview(_ url: URL) throws -> String { try read(url).text }
    static func read(_ url: URL) throws -> (text: String, encoding: String.Encoding) {
        let info = try url.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])
        guard info.isSymbolicLink != true, info.isRegularFile == true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let file = try HomeAccess.with(url) { try FileHandle(forReadingFrom: url) }
        defer { try? file.close() }
        // Đọc tối đa trần + 1 byte: tệp lớn hơn trần bị TỪ CHỐI, không bao giờ bị cắt cụt (mở/nhập/lưu đều dùng hàm này —
        // cắt cụt sẽ khiến TextDocument.save ghi đè tệp gốc bằng bản thiếu).
        let cap = TextDocument.limit(url)
        var data = Data()
        while data.count <= cap {
            guard let chunk = try file.read(upToCount: cap + 1 - data.count), !chunk.isEmpty else { break }
            data.append(chunk)
        }
        guard data.count <= cap else { throw CocoaError(.fileReadTooLarge) }
        guard let got = decode(data) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        return got
    }

    struct Excerpt: Equatable { let text: String, truncated: Bool }

    /// Phần đầu của tệp văn bản để xem trước: chỉ đọc `limit` byte, cắt ở ranh giới ký tự. Vẽ cả tệp 2 MiB vào một ô chữ làm đứng giao diện.
    static func excerpt(_ url: URL, limit: Int = 16 << 10) throws -> Excerpt {
        let info = try url.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])
        guard info.isSymbolicLink != true, info.isRegularFile == true else { throw CocoaError(.fileReadUnsupportedScheme) }
        let file = try HomeAccess.with(url) { try FileHandle(forReadingFrom: url) }
        defer { try? file.close() }
        var data = Data()
        while data.count <= limit {
            guard let chunk = try file.read(upToCount: limit + 1 - data.count), !chunk.isEmpty else { break }
            data.append(chunk)
        }
        guard data.count > limit else {
            guard let text = decode(data)?.text else { throw CocoaError(.fileReadInapplicableStringEncoding) }
            return Excerpt(text: text, truncated: false)
        }
        // The last character may be cut in two: up to 3 bytes less. UTF-8 first at every length, its cut end could pass for GBK.
        let ends = (0 ... min(3, limit)).map { Data(data.prefix(limit - $0)) }
        guard let text = ends.lazy.compactMap({ String(data: $0, encoding: .utf8) }).first ?? ends.lazy.compactMap({ decode($0)?.text }).first else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        return Excerpt(text: text, truncated: true)
    }
}
