// Lexical preview only. Never evaluate the source or change editor selection.
enum LuaSyntax {
    enum Kind { case plain, keyword, literal, comment, number }
    struct Part {
        let kind: Kind
        let text: String
    }
    private static let keywords: Set<String> = [
        "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
        "goto", "if", "in", "local", "nil", "not", "or", "repeat", "return",
        "then", "true", "until", "while"
    ]

    /// Preview limit: SwiftUI Text is very slow with tens of thousands of coloured runs.
    static let previewLimit = 32768

    // SwiftUI cancels the previous task on edits and when the preview disappears.
    static func previewParts(_ source: String) async throws -> [Part] {
        try await Task.sleep(nanoseconds: 250_000_000)
        try Task.checkCancellation()
        guard source.utf8.count <= previewLimit else { return [] }
        let tokens = parts(source)
        try Task.checkCancellation()
        return tokens
    }

    static func parts(_ source: String) -> [Part] {
        let chars = Array(source)
        var parts: [Part] = []
        var i = 0, plain = 0
        func at(_ n: Int) -> Character? { n < chars.count ? chars[n] : nil }
        func longEnd(_ start: Int) -> Int? {
            guard at(start) == "[" else { return nil }
            var open = start + 1
            while at(open) == "=" { open += 1 }
            guard at(open) == "[" else { return nil }
            var j = open + 1
            while j < chars.count {
                if chars[j] == "]" {
                    var close = j + 1
                    while at(close) == "=" { close += 1 }
                    if close - j == open - start && at(close) == "]" { return close + 1 }
                    j = close
                } else { j += 1 }
            }
            return chars.count
        }
        while i < chars.count {
            let start = i, c = chars[i]
            let kind: Kind
            if c == "-", at(i + 1) == "-" {
                kind = .comment
                i += 2
                if let end = longEnd(i) { i = end }
                else { while let ch = at(i), !ch.isNewline { i += 1 } }
            } else if c == "'" || c == "\"" {
                kind = .literal
                i += 1
                while let ch = at(i), !ch.isNewline {
                    i += 1
                    if ch == c { break }
                    if ch == "\\", let escaped = at(i) {
                        i += 1
                        // Lua's \z consumes following whitespace, including newlines.
                        if escaped == "z" {
                            while at(i)?.isWhitespace == true { i += 1 }
                        }
                    }
                }
            } else if let end = longEnd(i) {
                kind = .literal
                i = end
            } else if c.isLetter || c == "_" {
                i += 1
                while let ch = at(i), ch.isLetter || ch.isNumber || ch == "_" { i += 1 }
                guard keywords.contains(String(chars[start..<i])) else { continue }
                kind = .keyword
            } else if c == ".", at(i + 1) == "." {
                i += at(i + 2) == "." ? 3 : 2
                continue
            } else if c.isNumber || (c == "." && at(i + 1)?.isNumber == true) {
                kind = .number
                let hex = c == "0" && (at(i + 1) == "x" || at(i + 1) == "X")
                if hex { i += 2 }
                func digits() {
                    while let ch = at(i), hex ? ch.isHexDigit : ch.isNumber { i += 1 }
                }
                digits()
                if at(i) == ".", at(i + 1) != "." { i += 1; digits() }
                if let exp = at(i), (hex ? "pP" : "eE").contains(exp) {
                    i += 1
                    if at(i) == "+" || at(i) == "-" { i += 1 }
                    while at(i)?.isNumber == true { i += 1 }
                }
            } else {
                i += 1
                continue
            }
            if plain < start { parts.append(Part(kind: .plain, text: String(chars[plain..<start]))) }
            parts.append(Part(kind: kind, text: String(chars[start..<i])))
            plain = i
        }
        if plain < i { parts.append(Part(kind: .plain, text: String(chars[plain...]))) }
        return parts
    }
}
