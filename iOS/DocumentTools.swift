import Foundation

enum DocumentTools {
    static func lines(_ text: String) -> [String] {
        text.split(omittingEmptySubsequences: false, whereSeparator: { $0.isNewline }).map(String.init)
    }

    static func matches(_ text: String, _ query: String, sensitive: Bool) -> [Range<String.Index>] {
        guard !query.isEmpty else { return [] }
        var result: [Range<String.Index>] = []
        var start = text.startIndex
        while start < text.endIndex, let match = text.range(of: query,
                options: sensitive ? [] : [.caseInsensitive], range: start..<text.endIndex),
              match.upperBound > start {
            result.append(match)
            start = match.upperBound
        }
        return result
    }

    // Build in one pass and stop before a large replacement can exhaust memory.
    static func replace(_ text: String, _ query: String, with replacement: String,
                        sensitive: Bool, index: Int? = nil) -> String? {
        let ranges = matches(text, query, sensitive: sensitive)
        var output = "", start = text.startIndex
        for (n, match) in ranges.enumerated() where index == nil || index == n {
            let prefix = text[start..<match.lowerBound]
            guard output.utf8.count + prefix.utf8.count + replacement.utf8.count <= 32768 else { return nil }
            output += prefix
            output += replacement
            start = match.upperBound
        }
        output += text[start...]
        return output.utf8.count <= 32768 ? output : nil
    }

    enum Operation { case left, right, comment, lf, crlf, cr }

    static func transform(_ text: String, _ operation: Operation, width: Int) -> String {
        let pad = String(repeating: " ", count: max(1, min(8, width)))
        let rows = lines(text)
        switch operation {
        case .lf: return rows.joined(separator: "\n")
        case .crlf: return rows.joined(separator: "\r\n")
        case .cr: return rows.joined(separator: "\r")
        default: break
        }
        let uncomment = rows.allSatisfy { $0.isEmpty || $0.hasPrefix("--") }
        var result = "", start = text.startIndex
        func append(_ line: Substring) {
            guard !line.isEmpty else { return }
            switch operation {
            case .right: result += pad + line
            case .left:
                let spaces = line.prefix(pad.count).prefix { $0 == " " }.count
                result += line.dropFirst(line.first == "\t" ? 1 : spaces)
            case .comment:
                if uncomment { result += line.dropFirst(line.hasPrefix("-- ") ? 3 : 2) }
                else { result += "-- " + line }
            default: break
            }
        }
        for i in text.indices where text[i].isNewline {
            append(text[start..<i])
            result.append(text[i])
            start = text.index(after: i)
        }
        append(text[start...])
        return result
    }

    static func display(_ source: String, numbered: Bool, visible: Bool) -> String {
        lines(source).enumerated().map { i, line in
            let shown = visible ? line.replacingOccurrences(of: " ", with: "·")
                .replacingOccurrences(of: "\t", with: "→") : line
            return (numbered ? "\(i+1)  " : "") + shown
        }.joined(separator: visible ? "↵\n" : "\n")
    }

    static func history(_ lines: [String], matching query: String) -> [String] {
        query.isEmpty ? lines : lines.filter { $0.localizedCaseInsensitiveContains(query) }
    }
}

extension DocumentTools {
    static func preview(_ url: URL) throws -> String {
        let info = try url.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])
        guard info.isSymbolicLink != true, info.isRegularFile == true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var data = Data()
        while data.count < 32769 {
            guard let chunk = try file.read(upToCount: 32769 - data.count), !chunk.isEmpty else { break }
            data.append(chunk)
        }
        guard data.count <= 32768 else { throw CocoaError(.fileReadTooLarge) }
        guard let text = String(data: data, encoding: .utf8) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        return text
    }
}
