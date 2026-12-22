import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Nhật ký script trên đĩa: `log/script.log` (mọi dòng) và `log/error.log` (chỉ lỗi) trong thư mục chính — như Script Log / Error Log của bản gốc. Mỗi dòng có ngày giờ;
/// quá `maxBytes` thì đổi thành `<tên>.1` và bắt đầu tệp mới. Ghi trên hàng đợi riêng, qua AnchoredFS (không theo liên kết). Thuần Foundation, test: tests/scriptlog.
final class ScriptLog {
    static let folder = "log", main = "script.log", errors = "error.log"
    static let shared = ScriptLog(root: AppScope.documents)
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

    init(root: URL, maxBytes: Int = 1 << 20) { self.root = root; self.maxBytes = maxBytes }

    /// Thêm các dòng (dòng nhiều hàng được thụt vào để vẫn đọc ra là một mục). Lỗi ghi (hết chỗ…) bị bỏ qua: nhật ký không được làm hỏng lần chạy.
    func append(_ lines: [String], to name: String = ScriptLog.main, at date: Date = Date()) {
        guard !lines.isEmpty else { return }
        queue.async { [self] in
            let head = stamp.string(from: date) + "  "
            let text = lines.map { head + $0.replacingOccurrences(of: "\n", with: "\n    ") + "\n" }.joined()
            try? write(name, text)
        }
    }
    /// Chờ mọi lần ghi đã xếp hàng (test, trước khi mở trình xem).
    func flush() { queue.sync {} }
    func flushed() async { await withCheckedContinuation { c in queue.async { c.resume() } } }

    /// Xoá bốn tệp nhật ký. Chỉ xoá TỆP THƯỜNG: thư mục hay liên kết trùng tên là của người dùng.
    func clear() async { await withCheckedContinuation { c in queue.async { [self] in wipe(); c.resume() } } }
    private func wipe() {
        guard let d = try? AnchoredFS.walk(try AnchoredFS.openRoot(root), [Self.folder][...], create: false) else { return }
        for n in [Self.main, Self.main + ".1", Self.errors, Self.errors + ".1"] {
            if let st = try? AnchoredFS.statAt(d, n), AnchoredFS.isReg(st) { unlinkat(d.fd, n, 0) }
        }
    }
    /// Tệp nhật ký đang có (tệp thường, không phải liên kết).
    static func existing(root: URL) -> [String] {
        guard let r = try? AnchoredFS.openRoot(root) else { return [] }
        return [main, errors].filter { n in ((try? AnchoredFS.lstat(r, [folder, n])) ?? nil).map(AnchoredFS.isReg) == true }
    }

    private func write(_ name: String, _ text: String) throws {
        let d = try AnchoredFS.walk(try AnchoredFS.openRoot(root), [Self.folder][...], create: true)
        var data = Data(text.utf8)
        if data.count > maxBytes {                                  // một lượt quá lớn: giữ phần cuối, cắt ở đầu dòng
            let part = data.suffix(maxBytes)
            if let nl = part.firstIndex(of: 0x0A), nl + 1 < part.endIndex { data = Data(part.suffix(from: nl + 1)) }
            else { data = Data("… ".utf8) + part.dropFirst(8).drop { $0 & 0xC0 == 0x80 } }        // chỉ một dòng quá dài: giữ phần cuối của nó, không cắt giữa ký tự
        }
        if let st = try AnchoredFS.statAt(d, name) {
            guard AnchoredFS.isReg(st) else { throw AnchoredFS.Failure(errno: EINVAL, what: "không phải tệp thường") }        // người dùng thay bằng liên kết/thư mục: không ghi xuyên
            if Int(st.st_size) + data.count > maxBytes, renameat(d.fd, name, d.fd, name + ".1") != 0 {
                // Không xoay được (vd. người dùng để thư mục tên "<tên>.1"): bỏ bản cũ thay vì để tệp lớn mãi.
                guard unlinkat(d.fd, name, 0) == 0 else { throw AnchoredFS.Failure(errno: errno, what: "xoay nhật ký") }
            }
        }
        let fd = openat(d.fd, name, O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw AnchoredFS.Failure(errno: errno, what: "mở nhật ký") }
        defer { close(fd) }
        data.withUnsafeBytes { raw in
            guard var p = raw.baseAddress else { return }
            var left = raw.count
            while left > 0 {
                #if canImport(Darwin)
                let n = Darwin.write(fd, p, left)
                #else
                let n = Glibc.write(fd, p, left)
                #endif
                if n < 0 { if errno == EINTR { continue }; return }
                left -= n; p += n
            }
        }
    }
}

/// Đọc phần CUỐI của một tệp nhật ký: tối đa `limit` byte, cắt ở đầu dòng, byte không phải UTF-8 thành U+FFFD.
enum LogTail {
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
