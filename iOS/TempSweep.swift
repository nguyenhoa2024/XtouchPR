import Foundation

/// Files a write leaves behind when the process ends in the middle: the target is whole, its new content lies next to it under a temporary name. Removed at the next start of the application, a day later:
/// another process may be writing right now. Only the two names that hold nothing but such content: ".moc-part-<UUID>.tmp" (AnchoredFS) and "<file>.moc-<process>-<number>.tmp" (xui_store in AutoBridge.c).
/// Not ".moc-<UUID>.tmp": that may be the only copy of what was there before (WebDav.transfer).
enum TempSweep {
    static func isPart(_ name: String) -> Bool {
        let b = Array(name.utf8); guard PathBytes.hasSuffix(name, ".tmp") else { return false }
        if PathBytes.hasPrefix(name, ".moc-part-") { return b.count == 50 && UUID(uuidString: String(decoding: b[10 ..< 46], as: UTF8.self)) != nil }
        var i = b.count - 5
        func digits() -> Bool { let end = i; while i >= 0, b[i] >= 48, b[i] <= 57 { i -= 1 }; return i < end }
        guard digits(), i >= 0, b[i] == 45 else { return false }                                  // "-"
        i -= 1
        return digits() && i > 4 && b[(i - 4) ... i].elementsEqual(".moc-".utf8)
    }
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
                let part = isPart(n)
                guard let st = try? AnchoredFS.statAt(d, n) else { continue }
                if AnchoredFS.isDir(st) { if let sub = try? AnchoredFS.openDir(d, n) { visit(sub, depth + 1) } }
                else if part, AnchoredFS.isReg(st), now.timeIntervalSince1970 - newest(st) > age, unlinkat(d.fd, n, 0) == 0 { gone += 1 }
            }
        }
        visit(top, 0)
        return gone
    }
}
