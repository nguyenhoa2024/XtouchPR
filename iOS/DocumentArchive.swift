import Foundation
import ZIPFoundation

enum DocumentArchive {
    static let limit = 32 * 1024 * 1024
    static let maxItems = 256
    private static let fm = FileManager.default

    private static func check(_ name: String) throws {
        guard !name.isEmpty, !PathBytes.isDotOrDotDot(name), !PathBytes.hasSlash(name),
              !name.utf8.contains(0x5C), !name.utf8.contains(0x3A), !name.utf8.contains(0),   // "\\" ":" theo byte (R39)
              name.utf8.count <= 255 else { throw CocoaError(.fileReadInvalidFileName) }
    }

    private static func allowed(_ url: URL) -> Bool {
        TextDocument.accepts(url) || url.pathExtension.lowercased() == "png"
    }

    private static func stage(_ body: (URL) throws -> Void) throws {
        let directory = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: directory) }
        try body(directory)
    }

    static func compress(_ source: URL) throws {
        let destination = source.deletingLastPathComponent().appendingPathComponent(source.lastPathComponent + ".zip")
        try stage { directory in
            let file = directory.appendingPathComponent("result.zip")
            let zip = try Archive(url: file, accessMode: .create)
            var count = 0, remaining = limit
            func add(_ url: URL, prefix: String, depth: Int) throws {
                try check(url.lastPathComponent)
                count += 1
                guard depth <= 16, count <= maxItems else { throw CocoaError(.fileReadTooLarge) }
                let info = try url.resourceValues(forKeys: [.isSymbolicLinkKey, .isDirectoryKey, .isRegularFileKey, .fileSizeKey])
                guard info.isSymbolicLink != true else { throw CocoaError(.fileReadUnsupportedScheme) }
                let name = prefix + url.lastPathComponent
                if info.isDirectory == true {
                    try zip.addEntry(with: name + "/", fileURL: url)
                    for child in try fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) {
                        try add(child, prefix: name + "/", depth: depth+1)
                    }
                } else {
                    guard info.isRegularFile == true, allowed(url) else { throw CocoaError(.fileReadUnsupportedScheme) }
                    guard let size = info.fileSize, size <= remaining else { throw CocoaError(.fileReadTooLarge) }
                    remaining -= size
                    try zip.addEntry(with: name, fileURL: url, compressionMethod: .deflate)
                }
            }
            try add(source, prefix: "", depth: 0)
            try fm.moveItem(at: file, to: destination)
        }
    }

    static func extract(_ source: URL) throws {
        let info = try source.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey, .fileSizeKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true,
              let size = info.fileSize, size <= limit + 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        let zip = try Archive(url: source, accessMode: .read)
        let destination = source.deletingLastPathComponent().appendingPathComponent(source.deletingPathExtension().lastPathComponent + " - ZIP", isDirectory: true)
        try stage { directory in
            let output = directory.appendingPathComponent("files", isDirectory: true)
            try fm.createDirectory(at: output, withIntermediateDirectories: false)
            var remaining = limit, count = 0
            for entry in zip {
                count += 1
                guard count <= maxItems, entry.uncompressedSize <= UInt64(remaining) else { throw CocoaError(.fileReadTooLarge) }
                guard entry.type == .directory || entry.type == .file else { throw CocoaError(.fileReadUnsupportedScheme) }
                var parts = PathBytes.split(entry.path, omittingEmpty: false)
                if entry.type == .directory && parts.last == "" { parts.removeLast() }
                guard !parts.isEmpty, parts.count <= 17 else { throw CocoaError(.fileReadInvalidFileName) }
                var url = output
                for name in parts {
                    try check(name)
                    url.appendPathComponent(name)
                }
                if entry.type == .directory {
                    try fm.createDirectory(at: url, withIntermediateDirectories: true)
                    continue
                }
                guard allowed(url) else { throw CocoaError(.fileReadUnsupportedScheme) }
                try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                var data = Data()
                let checksum = try zip.extract(entry) { chunk in
                    guard chunk.count <= remaining else { throw CocoaError(.fileReadTooLarge) }
                    remaining -= chunk.count
                    data.append(chunk)
                }
                guard checksum == entry.checksum, data.count == entry.uncompressedSize else { throw CocoaError(.fileReadCorruptFile) }
                try data.write(to: url, options: .withoutOverwriting)
            }
            guard count > 0 else { throw CocoaError(.fileReadCorruptFile) }
            try fm.moveItem(at: output, to: destination)
        }
    }
}
