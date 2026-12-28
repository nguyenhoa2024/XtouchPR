import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Nhật ký script trên đĩa: `log/sys.log` (mọi dòng; tên và trần 4000 dòng theo trang sys.log của handbook) và `log/error.log` (chỉ lỗi) trong thư mục chính. Mỗi dòng có ngày giờ;
/// quá trần thì bỏ phần đầu. Ghi trên hàng đợi riêng, qua AnchoredFS (không theo liên kết). Thuần Foundation, test: tests/scriptlog.
final class ScriptLog {
    static let folder = "log", main = "sys.log", errors = "error.log"
    static let shared = ScriptLog(root: AppScope.documents)
    static let maxLines = 4000
    /// Cài đặt "Ghi nhật ký ra tệp" (mặc định bật).
    static let enabledKey = "scriptLogFiles"
    static var enabled: Bool { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
    private let root: URL, maxBytes: Int, queue = DispatchQueue(label: "vn.moc.scriptlog", qos: .utility)
    private let stamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    /// Dung lượng và số dòng của từng tệp sau lần ghi trước; dung lượng khác đi (script hoặc người dùng sửa tệp) thì đếm lại.
    private var seen: [String: (size: Int, lines: Int)] = [:]

    init(root: URL, maxBytes: Int = 1 << 20) { self.root = root; self.maxBytes = maxBytes }

    /// Thêm các dòng (dòng nhiều hàng được thụt vào để vẫn đọc ra là một mục). Lỗi ghi (hết chỗ…) bị bỏ qua: nhật ký không được làm hỏng lần chạy.
    func append(_ lines: [String], to name: String = ScriptLog.main, at date: Date = Date()) {
        guard !lines.isEmpty else { return }
        let size = lines.reduce(0) { $0 + $1.utf8.count }
        lock.lock()
        waiting.append((name, lines, date, size)); held += size
        // A script that logs faster than the disk writes: the oldest lines go, the file would not keep them either.
        while held > Self.maxHeld, waiting.count > 1 { held -= waiting.removeFirst().size }
        let first = !writing
        writing = true
        lock.unlock()
        if first { queue.async { [self] in work() } }
    }
    /// One group, then the others in the queue: whoever waits for the file or clears it must not wait for the end of a script that logs without a pause.
    private func work() { if let b = next() { add(b.name, b.lines, b.date); queue.async { [self] in work() } } }
    /// On `queue`: everything that waits at this moment.
    private func settle() {
        lock.lock(); let n = waiting.count; lock.unlock()
        for _ in 0 ..< n { if let b = next() { add(b.name, b.lines, b.date) } }
    }
    private static let maxHeld = 16 << 20
    private let lock = NSLock()
    private var waiting: [(name: String, lines: [String], date: Date, size: Int)] = [], held = 0, writing = false       // under lock
    private func next() -> (name: String, lines: [String], date: Date, size: Int)? {
        lock.lock(); defer { lock.unlock() }
        guard !waiting.isEmpty else { writing = false; return nil }
        let b = waiting.removeFirst()
        held -= b.size
        return b
    }
    private func add(_ name: String, _ lines: [String], _ date: Date) {
        let head = stamp.string(from: date) + "  "
        let text = lines.map { head + $0.replacingOccurrences(of: "\n", with: "\n    ") + "\n" }.joined()
        do { try write(name, text); problem = nil } catch { problem = Self.reason(error) }
    }
    /// Why the last write failed (no room, no right…); nil: it is on the disk. The process that shows the log is told by the one that writes it.
    var problem: String? {
        get { lock.lock(); defer { lock.unlock() }; return trouble }
        set {
            lock.lock(); let new = trouble != newValue; trouble = newValue; lock.unlock()
            if new { Self.announce() }
        }
    }
    private var trouble: String?                                   // under lock
    private static func reason(_ e: Error) -> String { (e as? AnchoredFS.Failure)?.description ?? e.localizedDescription }
    /// Chờ mọi lần ghi đã xếp hàng (test, trước khi mở trình xem).
    func flush() { queue.sync { settle() } }
    func flushed() async { await withCheckedContinuation { c in queue.async { [self] in settle(); c.resume() } } }

    /// Phát trên main khi có thêm tệp nhật ký hoặc vừa xoá: danh sách đang hiện phải đọc lại.
    static let changed = Notification.Name("XtouchPR.scriptLogChanged")
    private static func announce() { DispatchQueue.main.async { NotificationCenter.default.post(name: changed, object: nil) } }

    /// Kết quả xoá: tệp nào không xoá được và vì sao.
    struct Cleared: Equatable {
        struct Problem: Equatable { let name: String, reason: String }
        var removed = 0, failed: [Problem] = []
    }
    /// Xoá các tệp nhật ký. Chỉ xoá TỆP THƯỜNG: thư mục hay liên kết trùng tên là của người dùng.
    @discardableResult
    func clear(_ names: [String] = [ScriptLog.main, ScriptLog.errors]) async -> Cleared { await withCheckedContinuation { c in queue.async { [self] in settle(); let r = wipe(names); Self.announce(); c.resume(returning: r) } } }
    private func wipe(_ names: [String]) -> Cleared {
        var out = Cleared()
        let d: AnchoredFS.Dir
        do { d = try AnchoredFS.walk(try AnchoredFS.openRoot(root), [Self.folder][...], create: false) }
        catch let e as AnchoredFS.Failure where e.errno == ENOENT { return out }                 // chưa từng ghi nhật ký
        catch { out.failed.append(.init(name: Self.folder, reason: Self.reason(error))); return out }
        for n in names {
            do {
                guard let st = try AnchoredFS.statAt(d, n), AnchoredFS.isReg(st) else { continue }
                if unlinkat(d.fd, n, 0) == 0 { out.removed += 1; continue }
                let e = errno
                if e != ENOENT { out.failed.append(.init(name: n, reason: String(cString: strerror(e)))) }
            } catch { out.failed.append(.init(name: n, reason: Self.reason(error))) }
        }
        return out
    }
    /// Tệp nhật ký đang có (tệp thường, không phải liên kết).
    static func existing(root: URL) -> [String] { look(root: root).names }
    /// The same, and why it is not known (a folder that cannot be read is not the same as no log).
    static func look(root: URL) -> (names: [String], problem: String?) {
        var names: [String] = [], problem: String?
        do {
            let r = try AnchoredFS.openRoot(root)
            for n in [main, errors] { do { if let st = try AnchoredFS.lstat(r, [folder, n]), AnchoredFS.isReg(st) { names.append(n) } } catch { problem = reason(error) } }
        } catch { problem = reason(error) }
        return (names, problem)
    }

    private func write(_ name: String, _ text: String) throws {
        let d = try AnchoredFS.walk(try AnchoredFS.openRoot(root), [Self.folder][...], create: true)
        var data = Data(text.utf8)
        if data.count > maxBytes {                                  // một lượt quá lớn: giữ phần cuối, cắt ở đầu dòng
            let part = data.suffix(maxBytes)
            if let nl = part.firstIndex(of: 0x0A), nl + 1 < part.endIndex { data = Data(part.suffix(from: nl + 1)) }
            else { data = Data("… ".utf8) + part.dropFirst(8).drop { $0 & 0xC0 == 0x80 } }        // chỉ một dòng quá dài: giữ phần cuối của nó, không cắt giữa ký tự
        }
        let known = try AnchoredFS.statAt(d, name)
        if let st = known {
            guard AnchoredFS.isReg(st) else { throw AnchoredFS.Failure(errno: EINVAL, what: "không phải tệp thường") }        // người dùng thay bằng liên kết/thư mục: không ghi xuyên
        }
        let fd = openat(d.fd, name, O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw AnchoredFS.Failure(errno: errno, what: "mở nhật ký") }
        defer { close(fd); if known == nil { Self.announce() } }
        guard Self.put(fd, data) else { let e = errno; seen[name] = nil; throw AnchoredFS.Failure(errno: e, what: "ghi nhật ký") }
        let old = Int(known?.st_size ?? 0), size = old + data.count
        let before = old == 0 ? 0 : seen[name].flatMap { $0.size == old ? $0.lines : nil }
        let lines = try before.map { $0 + Self.count(data) } ?? Self.count(content(d, name, limit: size))
        if lines > Self.maxLines || size > maxBytes { try trim(d, name); return }
        seen[name] = (size, lines)
    }

    /// Bỏ phần đầu tệp: chừa lại tối đa 7/8 số dòng và nửa dung lượng cho phép, để không phải làm lại ở mỗi dòng mới.
    private func trim(_ d: AnchoredFS.Dir, _ name: String) throws {
        var part = try content(d, name, limit: 4 * maxBytes)[...]
        var cut = part.startIndex, lines = Self.count(part)
        while lines > Self.maxLines * 7 / 8 || (lines > 1 && part.endIndex - cut > maxBytes / 2), let nl = part[cut...].firstIndex(of: 0x0A) { cut = nl + 1; lines -= 1 }
        part = part[cut...]
        let temp = "." + name + ".tmp"
        unlinkat(d.fd, temp, 0)
        let fd = openat(d.fd, temp, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw AnchoredFS.Failure(errno: errno, what: "cắt nhật ký") }
        let ok = Self.put(fd, Data(part))
        close(fd)
        guard ok, renameat(d.fd, temp, d.fd, name) == 0 else { let e = errno; unlinkat(d.fd, temp, 0); throw AnchoredFS.Failure(errno: e, what: "cắt nhật ký") }
        seen[name] = (part.count, lines)
    }
    /// Tối đa `limit` byte cuối của tệp.
    private func content(_ d: AnchoredFS.Dir, _ name: String, limit: Int) throws -> Data {
        let fd = openat(d.fd, name, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else { throw AnchoredFS.Failure(errno: errno, what: "đọc nhật ký") }
        let f = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        let end = try f.seekToEnd()
        try f.seek(toOffset: end > UInt64(limit) ? end - UInt64(limit) : 0)
        return try f.readToEnd() ?? Data()
    }
    private static func count<D: DataProtocol>(_ d: D) -> Int { d.regions.reduce(0) { $0 + $1.withUnsafeBytes { $0.reduce(0) { $0 + ($1 == 0x0A ? 1 : 0) } } } }
    private static func put(_ fd: Int32, _ data: Data) -> Bool {
        data.withUnsafeBytes { raw in
            guard var p = raw.baseAddress else { return true }
            var left = raw.count
            while left > 0 {
                #if canImport(Darwin)
                let n = Darwin.write(fd, p, left)
                #else
                let n = Glibc.write(fd, p, left)
                #endif
                if n < 0 { if errno == EINTR { continue }; return false }
                left -= n; p += n
            }
            return true
        }
    }
}

/// Đọc phần CUỐI của một tệp nhật ký: tối đa `limit` byte, cắt ở đầu dòng, byte không phải UTF-8 thành U+FFFD.
enum LogTail {
    /// JSON that a script logs as it came: its \\n, \\t, \\/ are shown as what they mean. The file keeps the text.
    static func readable(_ s: String) -> String {
        guard s.contains("\\"), s.contains("\"") else { return s }
        return s.replacingOccurrences(of: "\\r\\n", with: "\n    ").replacingOccurrences(of: "\\n", with: "\n    ").replacingOccurrences(of: "\\t", with: "    ").replacingOccurrences(of: "\\/", with: "/")
    }
    static let maxLines = 20_000
    struct Tail: Equatable { let lines: [String], truncated: Bool }
    /// `comps`: đường dẫn tương đối `root`, không theo liên kết.
    static func read(root: URL, _ comps: [String], limit: Int = 1 << 20) throws -> Tail {
        let f = FileHandle(fileDescriptor: try AnchoredFS.openRegular(root: try AnchoredFS.openRoot(root), comps).fd, closeOnDealloc: true)
        let end = try f.seekToEnd(), start = end > UInt64(limit) ? end - UInt64(limit) : 0
        // Lấy thêm 1 byte phía trước: nếu nó là "\n" thì phần đọc bắt đầu đúng đầu dòng, không phải bỏ dòng nào.
        try f.seek(toOffset: start == 0 ? 0 : start - 1)
        var data = Data()
        let want = Int(end - (start == 0 ? 0 : start - 1))
        while data.count < want, let part = try f.read(upToCount: want - data.count), !part.isEmpty { data.append(part) }
        if start > 0 {
            if let nl = data.firstIndex(of: 0x0A), data.index(after: nl) < data.endIndex { data = data.suffix(from: data.index(after: nl)) }
            else { data = data.dropFirst().drop { $0 & 0xC0 == 0x80 } }                    // cả phần đọc nằm trong một dòng: giữ lại, không bắt đầu giữa ký tự
        }
        var lines = data.split(separator: 0x0A, omittingEmptySubsequences: false).map { String(decoding: $0.last == 0x0D ? $0.dropLast() : $0, as: UTF8.self) }
        if lines.last == "" { lines.removeLast() }
        let cut = lines.count > maxLines                               // hàng trăm nghìn dòng trống vẫn không làm nghẽn danh sách
        return Tail(lines: cut ? Array(lines.suffix(maxLines)) : lines, truncated: start > 0 || cut)
    }
}
