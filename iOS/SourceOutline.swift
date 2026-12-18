import Foundation

struct SourceOutline: Identifiable {
    let id: Int
    let line: Int
    let name: String

    static func functions(_ source: String) -> [Self] {
        var code = ""
        for part in LuaSyntax.parts(source) {
            if part.kind == .comment || part.kind == .literal {
                for character in part.text { code.append(character.isNewline ? "\n" : " ") }
            } else { code += part.text }
        }
        let pattern = #"\bfunction\s+([a-zA-Z_][a-zA-Z0-9_.:]*)\s*\(|\b([a-zA-Z_][a-zA-Z0-9_.]*)\s*=\s*function\s*\("#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var result: [Self] = []
        var start = code.startIndex, line = 1
        for match in regex.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
            guard let range = Range(match.range, in: code),
                  let name = Range(match.range(at: 1), in: code) ?? Range(match.range(at: 2), in: code) else { continue }
            line += code[start..<range.lowerBound].filter { $0.isNewline }.count
            start = range.lowerBound
            result.append(Self(id: result.count, line: line, name: String(code[name])))
        }
        return result
    }

    static func indent(after text: String, width: Int, soft: Bool, automatic: Bool) -> String {
        let unit = soft ? String(repeating: " ", count: min(8, max(1, width))) : "\t"
        guard automatic else { return unit }
        let last = String(text.reversed().prefix { !$0.isNewline }.reversed())
        let prefix = String(last.prefix { $0 == " " || $0 == "\t" })
        let tokens = LuaSyntax.parts(last).filter { $0.kind != .comment }
        let line = tokens.map(\.text).joined().trimmingCharacters(in: .whitespaces)
        let keyword = tokens.last { $0.kind == .keyword }?.text
        let opens = ["then","do","else","repeat"].contains(keyword ?? "") && line.hasSuffix(keyword ?? "")
        if opens || (keyword == "function" && line.hasSuffix(")")) || line.hasSuffix("{") { return prefix + unit }
        return prefix
    }
}
