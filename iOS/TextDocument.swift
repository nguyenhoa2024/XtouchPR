import Foundation

enum TextDocument {
    static let types: Set<String> = ["txt", "lua", "json", "xml", "strings", "snippet"]
    static func accepts(_ url: URL) -> Bool { types.contains(url.pathExtension.lowercased()) }

    static func save(_ text: String, to url: URL, original: String) throws {
        guard text.utf8.count <= 32768 else { throw CocoaError(.fileWriteOutOfSpace) }
        let current = try DocumentTools.preview(url)
        guard current.utf8.elementsEqual(original.utf8) else { throw CocoaError(.fileWriteFileExists) }
        try Data(text.utf8).write(to: url, options: .atomic)
    }

    static func snippet(_ name: String, source: String, in directory: URL) throws -> URL {
        let base = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !base.isEmpty, !base.hasPrefix("."), !base.contains("/"), !base.utf8.contains(0),
              !source.isEmpty, source.utf8.count <= 32768 else { throw CocoaError(.fileWriteInvalidFileName) }
        let url = directory.appendingPathComponent(base).appendingPathExtension("snippet")
        try Data(source.utf8).write(to: url, options: .withoutOverwriting)
        return url
    }

    static func snippets(in directory: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: .skipsHiddenFiles)
            .filter { url in
                guard url.pathExtension.lowercased() == "snippet" else { return false }
                let v = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                return v?.isRegularFile == true && v?.isSymbolicLink != true
            }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    struct Field: Identifiable {
        let id: String
        let value: String
    }

    static func fields(_ text: String) throws -> [Field] {
        guard text.utf8.count <= 32768 else { throw CocoaError(.fileReadTooLarge) }
        let object = try JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed])
        var result = [Field]()
        func visit(_ node: Any, _ path: String, depth: Int) throws {
            guard depth <= 32, path.utf8.count <= 1024 else { throw CocoaError(.fileReadTooLarge) }
            if let dict = node as? [String: Any] {
                result.append(Field(id: path, value: "{\(dict.count)}"))
                for key in dict.keys.sorted() {
                    let escaped = key.replacingOccurrences(of: "~", with: "~0").replacingOccurrences(of: "/", with: "~1")
                    if let child = dict[key] { try visit(child, path + "/" + escaped, depth: depth+1) }
                }
            } else if let array = node as? [Any] {
                result.append(Field(id: path, value: "[\(array.count)]"))
                for (i,child) in array.enumerated() { try visit(child, path + "/\(i)", depth: depth+1) }
            } else {
                let data = try JSONSerialization.data(withJSONObject: node, options: [.fragmentsAllowed])
                result.append(Field(id: path, value: String(decoding: data, as: UTF8.self)))
            }
        }
        try visit(object, "$", depth: 0)
        return result
    }
}
