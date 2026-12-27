import Foundation

/// Files a write leaves behind when the process ends in the middle: the target is whole, its new content lies next to it under a temporary name. Removed at the next start of the application, a day later:
/// another process may be writing right now. Only the names that hold nothing but such content: ".moc-part-<UUID>.tmp" (AnchoredFS), "<file>.moc-<process>-<number>.tmp" (xui_store in AutoBridge.c),
/// ".moctmp-<process>-<6 or 12 characters>" and the older ".moctmp<6 or 12 characters>" (downloads, copies, pictures: Lua/moctree.c, which does the same for the folder a script writes to).
/// Not ".moc-<UUID>.tmp": that may be the only copy of what was there before (WebDav.transfer).
enum TempSweep {
    static func isPart(_ name: String) -> Bool { owner(name) != nil }
    /// The process that writes it, 0 when the name does not tell; nil = not one of these names.
    static func owner(_ name: String) -> Int32? {
        let b = Array(name.utf8)
        func digit(_ c: UInt8) -> Bool { c >= 48 && c <= 57 }
        func sign(_ c: UInt8) -> Bool { digit(c) || c >= 65 && c <= 90 || c >= 97 && c <= 122 }
        func process(_ d: ArraySlice<UInt8>) -> Int32? { d.count <= 9 && !d.isEmpty && d.allSatisfy(digit) ? Int32(String(decoding: d, as: UTF8.self)).flatMap { $0 > 0 ? $0 : nil } : nil }
        if b.starts(with: ".moctmp".utf8) {
            let rest = b[7...]
            func ending(_ e: ArraySlice<UInt8>) -> Bool { (e.count == 6 || e.count == 12) && e.allSatisfy(sign) }
            guard rest.first == 45 else { return ending(rest) ? 0 : nil }                          // "-"
            let parts = rest.dropFirst().split(separator: 45, maxSplits: 1, omittingEmptySubsequences: false)
            return parts.count == 2 && ending(parts[1]) ? process(parts[0]) : nil
        }
        guard PathBytes.hasSuffix(name, ".tmp") else { return nil }
        if PathBytes.hasPrefix(name, ".moc-part-") { return b.count == 50 && UUID(uuidString: String(decoding: b[10 ..< 46], as: UTF8.self)) != nil ? 0 : nil }
        let body = b.dropLast(4)
        guard let dash = body.lastIndex(of: 45), dash + 1 < body.endIndex, body[(dash + 1)...].allSatisfy(digit), let start = body[..<dash].lastIndex(of: 45), start > 4,
              body[(start - 4) ... start].elementsEqual(".moc-".utf8) else { return nil }
        return process(body[(start + 1) ..< dash])
    }
    private static func alive(_ process: Int32) -> Bool { process > 0 && kill(process, 0) == 0 }                 // one of another user is not ours
    private static func newest(_ st: stat) -> Double {
        #if canImport(Darwin)
        Double(max(st.st_mtimespec.tv_sec, st.st_ctimespec.tv_sec))
        #else
        Double(max(st.st_mtim.tv_sec, st.st_ctim.tv_sec))
        #endif
    }
    /// Links are not followed. most: names looked at, so that a very large folder does not cost more than a moment. -> number of files removed
    @discardableResult
    static func run(_ root: URL, olderThan age: TimeInterval = 86400, most: Int = 200_000, now: Date = Date()) -> Int {
        guard let top = try? AnchoredFS.openRoot(root) else { return 0 }
        var left = most, gone = 0
        func visit(_ d: AnchoredFS.Dir, _ depth: Int) {
            guard depth < 32, let names = try? AnchoredFS.entries(d) else { return }
            for n in names {
                left -= 1; guard left >= 0 else { return }
                let writer = owner(n)
                guard let st = try? AnchoredFS.statAt(d, n) else { continue }
                if AnchoredFS.isDir(st) { if let sub = try? AnchoredFS.openDir(d, n) { visit(sub, depth + 1) } }
                else if let writer, AnchoredFS.isReg(st) || AnchoredFS.isLink(st), now.timeIntervalSince1970 - newest(st) > age, !alive(writer), unlinkat(d.fd, n, 0) == 0 { gone += 1 }
            }
        }
        visit(top, 0)
        return gone
    }
}
