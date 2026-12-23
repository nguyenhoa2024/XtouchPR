import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Thao tác của trình quản lý tệp KHÔNG phụ thuộc giao diện: liên kết tượng trưng, chuyển/chép nhiều mục (kéo thả),
/// gói dữ liệu kéo thả. Chỉ Foundation + POSIX — chạy thật trên Linux (tests/fileops). Giao diện ở iOS/Explorer.swift.
///
/// Phạm vi: MỌI đường dẫn là thành phần tương đối thư mục gốc (Documents). Liên kết chỉ được tạo tới mục CÓ THẬT nằm
/// trong gốc và chỉ được mở khi đích phân giải ra trong gốc — không dùng liên kết để ra khỏi vùng ứng dụng.
enum FileOps {
    enum Failure: LocalizedError, Equatable {
        case outside, exists(String), missing(String), changed(String), intoSelf, badName, cycle, sameFolder, broken, system(String)

        var errorDescription: String? {
            switch self {
            case .outside: return tr("Đích nằm ngoài thư mục của ứng dụng.")
            case .exists(let n): return String(format: tr("Đã có mục tên %@ ở đích."), n)
            case .missing(let n): return String(format: tr("Không còn mục %@."), n)
            case .changed(let n): return String(format: tr("“%@” đã bị thay bằng mục khác — hãy tải lại danh sách rồi thử lại."), n)
            case .intoSelf: return tr("Không thể đưa thư mục vào chính nó.")
            case .badName: return tr("Tên không hợp lệ.")
            case .cycle: return tr("Liên kết tới thư mục chứa nó sẽ tạo vòng lặp.")
            case .sameFolder: return tr("Mục đã ở thư mục này.")
            case .broken: return tr("Liên kết hỏng: đích không còn tồn tại.")
            case .system(let m): return m
            }
        }
    }

    /// Danh tính của một mục trên đĩa. Đường dẫn giống nhau chưa chắc là cùng một mục: giữa lúc hiện hộp hỏi và lúc người dùng xác nhận, tệp hoặc thư mục cha có thể
    /// đã bị script, Web Control thay bằng thứ khác.
    struct FileID: Hashable {
        let device: UInt64, inode: UInt64, born: Int64
        init(_ st: stat) {
            device = UInt64(truncatingIfNeeded: st.st_dev); inode = UInt64(truncatingIfNeeded: st.st_ino)
            #if canImport(Darwin)
            born = Int64(st.st_birthtimespec.tv_sec) &* 1_000_000_000 &+ Int64(st.st_birthtimespec.tv_nsec)
            #else
            born = 0
            #endif
        }
    }
    private static func verify(_ st: stat, _ expect: FileID?, _ name: String) throws { if let expect, FileID(st) != expect { throw Failure.changed(name) } }

    /// Trạng thái đích của một liên kết.
    enum LinkState: Equatable {
        case inside(rel: [String], isDir: Bool)   // đích thật, tương đối gốc
        case outside                              // trỏ ra ngoài gốc (không mở)
        case broken                               // đích không tồn tại
        case loop                                 // vòng liên kết (> maxHops)
    }

    static let maxHops = 40
    /// Trần số mục của một lần kéo thả/chuyển nhiều mục.
    static let maxItems = 1000

    // MARK: - liên kết

    /// Đường dẫn đích TƯƠNG ĐỐI để ghi vào liên kết đặt trong thư mục `dir` trỏ tới `target` (cả hai tương đối gốc).
    /// Dùng dạng tương đối vì iOS đổi đường dẫn tuyệt đối của container khi cập nhật/khôi phục ứng dụng.
    static func relativeDestination(from dir: [String], to target: [String]) -> String {
        var common = 0
        while common < dir.count && common < target.count && PathBytes.equal(dir[common], target[common]) { common += 1 }
        let parts = Array(repeating: "..", count: dir.count - common) + target[common...]
        return parts.isEmpty ? "." : parts.joined(separator: "/")
    }

    private static func readLink(_ dir: AnchoredFS.Dir, _ name: String) -> String? {
        var buf = [UInt8](repeating: 0, count: Int(PATH_MAX) + 1)
        let n = buf.withUnsafeMutableBytes { raw in
            raw.baseAddress.map { readlinkat(dir.fd, name, $0.assumingMemoryBound(to: CChar.self), raw.count - 1) } ?? -1
        }
        guard n > 0 else { return nil }
        return String(decoding: buf[0 ..< n], as: UTF8.self)
    }

    /// Nội dung thô của liên kết `comps`; nil nếu không phải liên kết.
    static func rawDestination(root: URL, _ comps: [String]) -> String? {
        guard let r = try? AnchoredFS.openRoot(root), let (d, n) = try? AnchoredFS.parent(r, comps, create: false),
              let st = try? AnchoredFS.statAt(d, n), AnchoredFS.isLink(st) else { return nil }
        return readLink(d, n)
    }

    /// Phân giải `comps` (có thể qua nhiều liên kết) mà KHÔNG rời gốc: tự đi từng thành phần bằng lstat/readlink, ".."
    /// vượt gốc hoặc đích tuyệt đối ngoài gốc -> .outside. Không dùng realpath nên không phụ thuộc đích bên ngoài.
    static func resolve(root: URL, _ comps: [String]) -> LinkState {
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path
        guard let r = try? AnchoredFS.openRoot(root) else { return .broken }
        var done: [String] = [], todo = comps, hops = 0
        while !todo.isEmpty {
            let c = todo.removeFirst()
            if c.isEmpty || PathBytes.equal(c, ".") { continue }
            if PathBytes.equal(c, "..") {
                guard !done.isEmpty else { return .outside }
                done.removeLast(); continue
            }
            guard AnchoredFS.valid(c), let dir = try? AnchoredFS.walk(r, done[...], create: false),
                  let found = try? AnchoredFS.statAt(dir, c) else { return .broken }
            if AnchoredFS.isLink(found) {
                hops += 1
                guard hops <= maxHops else { return .loop }
                guard let dest = readLink(dir, c) else { return .broken }
                if PathBytes.isAbsolute(dest) {
                    if PathBytes.equal(dest, base) { done = []; continue }
                    guard let rel = PathBytes.inside(dest, base) else { return .outside }
                    done = []
                    todo = PathBytes.split(rel) + todo
                } else {
                    todo = PathBytes.split(dest) + todo
                }
                continue
            }
            if !todo.isEmpty && !AnchoredFS.isDir(found) { return .broken }
            done.append(c)
        }
        guard let st = try? AnchoredFS.lstat(r, done) else { return .broken }
        return .inside(rel: done, isDir: AnchoredFS.isDir(st))
    }

    /// Tạo liên kết `name` trong thư mục `dir` trỏ tới `target`. Đích phải có thật và phân giải ra trong gốc; thư mục đích
    /// không được là chính `dir` hay tổ tiên của nó (vòng lặp khi duyệt cây). Không ghi đè mục có sẵn.
    static func createLink(root: URL, in dir: [String], name: String, to target: [String]) throws {
        guard AnchoredFS.valid(name), name.utf8.count <= 255 else { throw Failure.badName }
        switch resolve(root: root, target) {
        case .outside: throw Failure.outside
        case .broken, .loop: throw Failure.broken
        case .inside(let real, let isDir):
            if isDir && dir.count >= real.count && zip(real, dir).allSatisfy({ $0 == $1 }) { throw Failure.cycle }
        }
        do {
            let r = try AnchoredFS.openRoot(root)
            let d = try AnchoredFS.walk(r, dir[...], create: false)
            try placeLink(d, name, relativeDestination(from: dir, to: target))
        } catch let e as AnchoredFS.Failure { throw Failure.system(e.description) }
    }

    private static func placeLink(_ dir: AnchoredFS.Dir, _ name: String, _ dest: String) throws {
        if symlinkat(dest, dir.fd, name) != 0 {
            let e = errno
            throw e == EEXIST ? Failure.exists(name) : Failure.system(String(cString: strerror(e)))
        }
    }

    /// Xoá một mục (thư mục: đệ quy). Liên kết: xoá CHÍNH liên kết, không bao giờ đụng tới đích. `expect`: mục người dùng đã chọn; đã khác thì không xoá.
    static func remove(root: URL, _ item: [String], expect: FileID? = nil) throws {
        do {
            let r = try AnchoredFS.openRoot(root)
            let (d, n) = try AnchoredFS.parent(r, item, create: false)
            if expect != nil { guard let st = try AnchoredFS.statAt(d, n) else { throw Failure.missing(n) }; try verify(st, expect, n) }
            try AnchoredFS.removeAt(d, n)
        } catch let e as AnchoredFS.Failure { throw e.errno == ENOENT ? Failure.missing(item.last ?? "") : Failure.system(e.description) }
    }

    /// Tên còn trống trong `dir` ("a.lua", "a 2.lua"…) — cho liên kết đặt cạnh mục cùng tên.
    static func freeName(root: URL, in dir: [String], _ name: String) -> String {
        guard let r = try? AnchoredFS.openRoot(root), let d = try? AnchoredFS.walk(r, dir[...], create: false) else { return name }
        for n in 1 ... 1000 {
            let c = numbered(name, n)
            do { if try AnchoredFS.statAt(d, c) == nil { return c } } catch { return name }
        }
        return name
    }

    // MARK: - chuyển / chép

    /// `inner` là chính `outer` hoặc nằm trong `outer` (so tương đương chính tắc từng thành phần, như APFS).
    static func within(_ inner: [String], _ outer: [String]) -> Bool { inner.count >= outer.count && inner.starts(with: outer) }

    /// Kiểm một lần thả TRƯỚC khi làm (giao diện dùng để tô thư mục nhận được): nil = được.
    static func refusal(items: [[String]], into dir: [String], copy: Bool) -> Failure? {
        guard !items.isEmpty, items.count <= maxItems, items.allSatisfy({ !$0.isEmpty && $0.allSatisfy(AnchoredFS.valid) }) else { return .badName }
        if items.contains(where: { within(dir, $0) }) { return .intoSelf }
        if !copy, items.allSatisfy({ Array($0.dropLast()) == dir }) { return .sameFolder }
        return nil
    }

    /// Chuyển MỘT mục vào thư mục `dir`, không ghi đè. Liên kết tương đối trong mục được viết lại để vẫn trỏ đúng đích.
    /// Đổi tên tại chỗ, không ghi đè. Liên kết: đổi tên chính liên kết.
    static func rename(root: URL, _ item: [String], to name: String, expect: FileID? = nil) throws { _ = try relocate(root: root, item, into: Array(item.dropLast()), as: name, expect: expect) }

    static func move(root: URL, _ item: [String], into dir: [String], as newName: String? = nil) throws {
        let held = try relativeLinks(root: root, item)
        let to = try relocate(root: root, item, into: dir, as: newName)
        try repair(root: root, held, moved: [(item, to)])
    }

    private static func relocate(root: URL, _ item: [String], into dir: [String], as newName: String?, expect: FileID? = nil) throws -> [String] {
        guard let name = newName ?? item.last, AnchoredFS.valid(name) else { throw Failure.badName }
        let to = dir + [name]
        if within(dir, item) { throw Failure.intoSelf }
        do {
            let r = try AnchoredFS.openRoot(root)
            guard let st = try AnchoredFS.lstat(r, item) else { throw Failure.missing(item.last ?? "") }
            try verify(st, expect, item.last ?? "")
            if try AnchoredFS.lstat(r, to) != nil { throw Failure.exists(name) }
            _ = try AnchoredFS.walk(r, dir[...], create: false)     // thư mục đích phải có sẵn (không tự tạo khi kéo thả)
            try AnchoredFS.move(root: r, from: item, to: to)
            return to
        } catch let e as AnchoredFS.Failure {
            throw e.errno == EEXIST ? Failure.exists(name) : Failure.system(e.description)
        }
    }

    /// Liên kết tương đối đang trỏ đúng một mục trong gốc, ghi theo vị trí TRƯỚC khi chuyển.
    /// `target`: what to point at, one step when the link leads to another link. `real`: where it ends. `raw`: its text.
    private struct Held { let at: [String], target: [String], real: [String], raw: String }
    /// Trần quét một mục. Vượt trần / không đọc hết được thư mục -> lỗi TRƯỚC khi chuyển: chuyển mù có thể làm hỏng liên kết mà không ai biết.
    static var maxScan = 200_000
    static let maxDepth = 200

    private static func relativeLinks(root: URL, _ item: [String]) throws -> [Held] {
        let r = try AnchoredFS.openRoot(root)
        var out: [Held] = [], left = maxScan
        func visit(_ d: AnchoredFS.Dir, _ parent: [String], _ name: String, _ depth: Int) throws {
            left -= 1
            guard left > 0, depth < maxDepth else { throw Failure.system(tr("Thư mục có quá nhiều mục để kiểm liên kết — hãy chuyển từng phần.")) }
            guard let st = try AnchoredFS.statAt(d, name) else { return }
            let at = parent + [name]
            if AnchoredFS.isLink(st) {
                guard let raw = readLink(d, name), !PathBytes.isAbsolute(raw), case .inside(let real, _) = resolve(root: root, at) else { return }
                // Giữ đích một chặng (liên kết trỏ tới liên kết khác) khi đường chữ dẫn tới cùng mục; không thì dùng đích cuối.
                var step: [String]? = parent
                for p in PathBytes.split(raw) where !PathBytes.equal(p, ".") {
                    if PathBytes.equal(p, "..") { if step?.isEmpty == false { step?.removeLast() } else { step = nil } } else { step?.append(p) }
                }
                var target = real
                if let s = step, case .inside(let same, _) = resolve(root: root, s), same == real { target = s }
                out.append(Held(at: at, target: target, real: real, raw: raw))
            } else if AnchoredFS.isDir(st) {
                let sub = try AnchoredFS.openDir(d, name)
                for n in try AnchoredFS.entries(sub) { try visit(sub, at, n, depth + 1) }
            }
        }
        do {
            let (d, n) = try AnchoredFS.parent(r, item, create: false)
            try visit(d, Array(item.dropLast()), n, 0)
        } catch let e as AnchoredFS.Failure { throw e.errno == ENOENT ? Failure.missing(item.last ?? "") : Failure.system(e.description) }
        return out
    }

    /// Viết lại những liên kết mà chữ tương đối không còn đúng sau khi các mục trong `moved` đã đổi chỗ (cả liên kết lẫn đích đều có thể đã chuyển).
    private static func repair(root: URL, _ held: [Held], moved: [(from: [String], to: [String])]) throws {
        func now(_ p: [String]) -> [String] {
            guard let m = moved.filter({ within(p, $0.from) }).max(by: { $0.from.count < $1.from.count }) else { return p }
            return m.to + p.dropFirst(m.from.count)
        }
        do {
            let r = try AnchoredFS.openRoot(root)
            for h in held {
                let at = now(h.at), target = now(h.target)
                guard at != h.at || target != h.target else { continue }
                let dest = relativeDestination(from: Array(at.dropLast()), to: target)
                if dest == h.raw { continue }
                // The text may take a detour ("../X/../A/file") through a folder that stayed behind: only the disk says whether it still leads to the same item.
                if case .inside(let real, _) = resolve(root: root, at), real == now(h.real) { continue }
                let (d, n) = try AnchoredFS.parent(r, at, create: false)
                guard let st = try AnchoredFS.statAt(d, n), AnchoredFS.isLink(st) else { continue }
                let temp = ".moc-" + UUID().uuidString + ".tmp"
                try placeLink(d, temp, dest)
                if renameat(d.fd, temp, d.fd, n) != 0 { let e = errno; unlinkat(d.fd, temp, 0); throw Failure.system(String(cString: strerror(e))) }
            }
        } catch let e as AnchoredFS.Failure { throw Failure.system(e.description) }
    }

    /// Chép MỘT mục vào `dir`; trùng tên -> "<tên> 2", "<tên> 3"… (như nhân bản). Trả tên đã dùng.
    @discardableResult
    static func copy(root: URL, _ item: [String], into dir: [String], expect: FileID? = nil) throws -> String {
        guard let name = item.last else { throw Failure.badName }
        if within(dir, item) { throw Failure.intoSelf }
        do {
            let r = try AnchoredFS.openRoot(root)
            guard let st = try AnchoredFS.lstat(r, item) else { throw Failure.missing(name) }
            try verify(st, expect, name)
            let d = try AnchoredFS.walk(r, dir[...], create: false)
            for n in 1 ... 1000 {
                let candidate = numbered(name, n)
                if try AnchoredFS.statAt(d, candidate) != nil { continue }
                do { try AnchoredFS.copy(root: r, from: item, to: dir + [candidate]); return candidate }
                catch let e as AnchoredFS.Failure where e.errno == EEXIST { continue }
            }
            throw Failure.exists(name)
        } catch let e as AnchoredFS.Failure { throw Failure.system(e.description) }
    }

    /// "a.lua", 2 -> "a 2.lua"; ".conf", 2 -> ".conf 2"; n = 1 -> tên gốc.
    static func numbered(_ name: String, _ n: Int) -> String {
        guard n > 1 else { return name }
        guard let dot = name.utf8.lastIndex(of: PathBytes.dot), dot > name.utf8.startIndex else { return "\(name) \(n)" }
        return String(decoding: name.utf8[..<dot], as: UTF8.self) + " \(n)" + String(decoding: name.utf8[dot...], as: UTF8.self)
    }

    struct Outcome: Equatable {
        var done: [(from: [String], to: [String])] = []
        var failed: [(item: [String], reason: String)] = []
        static func == (a: Outcome, b: Outcome) -> Bool {
            a.done.elementsEqual(b.done, by: { $0.from == $1.from && $0.to == $1.to })
                && a.failed.elementsEqual(b.failed, by: { $0.item == $1.item && $0.reason == $1.reason })
        }
    }

    /// Xoá từng mục độc lập (một mục lỗi không chặn mục khác). `remove` do nơi gọi bọc khoá ghi; `tick` nhận số mục đã xong.
    struct Removal { var removed: [[String]] = [], failed: [(item: [String], reason: String)] = [] }
    static func removeEach(_ items: [[String]], tick: (Int) -> Void = { _ in }, remove: ([String]) throws -> Void) -> Removal {
        var out = Removal()
        for (n, item) in items.enumerated() {
            if Task.isCancelled { break }
            do { try remove(item); out.removed.append(item) }
            catch { out.failed.append((item, (error as? Failure)?.errorDescription ?? error.localizedDescription)) }
            tick(n + 1)
        }
        return out
    }

    /// Name typed when renaming a file with extension `old`: no extension keeps the old one; a different extension asks, never silently appends ("note.lua.txt").
    enum NewName: Equatable { case ready(String), asks(changed: String, kept: String, ext: String) }
    static func newName(_ typed: String, keeping old: String) -> NewName {
        if old.isEmpty || PathBytes.hasExtension(typed, old) { return .ready(typed) }
        let ext = (typed as NSString).pathExtension, kept = typed + "." + old
        guard (1 ... 16).contains(ext.utf8.count), ext.utf8.allSatisfy({ ($0 | 0x20 >= 0x61 && $0 | 0x20 <= 0x7A) || ($0 >= 0x30 && $0 <= 0x39) || $0 == 0x5F || $0 == 0x2D }) else { return .ready(kept) }
        return .asks(changed: typed, kept: kept, ext: ext)
    }

    /// Tên cho bản nhân đôi: "a.lua" -> "a copy.lua", "a copy 2.lua"…; nil nếu không còn tên trống.
    static func duplicateName(_ name: String, exists: (String) -> Bool) -> String? {
        let ext = (name as NSString).pathExtension, base = ext.isEmpty ? name : (name as NSString).deletingPathExtension
        for n in 1 ... 1000 {
            let c = (n == 1 ? "\(base) copy" : "\(base) copy \(n)") + (ext.isEmpty ? "" : "." + ext)
            if !exists(c) { return c }
        }
        return nil
    }

    /// Nhân đôi một mục ngay cạnh nó. Chép vào tên tạm ẩn rồi mới đặt tên thật: hết chỗ giữa chừng không để lại bản dở. (FileManager dùng bản sao APFS nên tệp lớn không tốn chỗ.)
    @discardableResult
    static func duplicate(_ url: URL) throws -> String { try HomeAccess.with(url) { try duplicateOnce(url) } }
    private static func duplicateOnce(_ url: URL) throws -> String {
        let fm = FileManager.default, dir = url.deletingLastPathComponent()
        let temp = dir.appendingPathComponent(".copy-" + UUID().uuidString)
        var done = false
        defer { if !done { try? fm.removeItem(at: temp) } }
        try fm.copyItem(at: url, to: temp)
        let taken = { (n: String) in (try? fm.attributesOfItem(atPath: dir.appendingPathComponent(n).path)) != nil }       // không theo liên kết: tên của liên kết hỏng vẫn là đã dùng
        guard let name = duplicateName(url.lastPathComponent, exists: taken) else { throw Failure.exists(url.lastPathComponent) }
        try fm.moveItem(at: temp, to: dir.appendingPathComponent(name))
        done = true
        return name
    }

    /// Bỏ mục nằm trong một mục khác cũng được chọn (chuyển thư mục cha là đủ) + mục lặp; giữ thứ tự.
    static func topMost(_ items: [[String]]) -> [[String]] {
        var out: [[String]] = []
        for (i, a) in items.enumerated() {
            let covered = items.enumerated().contains { j, b in j != i && within(a, b) && (a.count > b.count || j < i) }
            if !covered { out.append(a) }
        }
        return out
    }

    /// Chuyển/chép nhiều mục: từng mục độc lập (một mục lỗi không chặn mục khác) — kết quả nêu rõ mục nào lỗi vì sao.
    /// `expect`: danh tính của mục lúc người dùng chọn (kéo thả từ ngoài thì không có).
    static func transfer(root: URL, items: [[String]], into dir: [String], copy isCopy: Bool, expect: [[String]: FileID] = [:]) -> Outcome {
        var out = Outcome()
        let list = Array(topMost(items).prefix(maxItems))
        // Ghi lại mọi liên kết TRƯỚC khi chuyển mục đầu tiên: liên kết và đích của nó có thể cùng nằm trong lượt này, thứ tự nào cũng phải đúng.
        var held: [Held] = [], blocked: [Int: Error] = [:]
        if !isCopy { for (i, item) in list.enumerated() { do { held += try relativeLinks(root: root, item) } catch { blocked[i] = error } } }
        for (i, item) in list.enumerated() {
            if Task.isCancelled { break }                                       // Cancel pressed: finished items stay, their links are still repaired below
            do {
                if let e = blocked[i] { throw e }
                if isCopy { out.done.append((item, dir + [try copy(root: root, item, into: dir, expect: expect[item])])) }
                else {
                    if Array(item.dropLast()) == dir { throw Failure.sameFolder }
                    out.done.append((item, try relocate(root: root, item, into: dir, as: nil, expect: expect[item])))
                }
            } catch { out.failed.append((item, (error as? Failure)?.errorDescription ?? "\(error)")) }
        }
        do { try repair(root: root, held, moved: out.done) } catch { out.failed.append(([], (error as? Failure)?.errorDescription ?? "\(error)")) }
        return out
    }
}

/// Kết quả một lần thả nhiều mục (mục nội bộ và tệp từ ứng dụng khác lẫn nhau): mỗi mục hỏng đều được nêu.
struct DropReport: Equatable {
    private(set) var accepted = 0
    private(set) var failures: [String] = []
    mutating func took(_ n: Int = 1) { accepted += n }
    mutating func failed(_ name: String?, _ reason: String) {
        failures.append(name.flatMap { $0.isEmpty ? nil : $0 + ": " + reason } ?? reason)
    }
    /// nil = mọi mục đều nhận được.
    var message: String? {
        guard let first = failures.first else { return nil }
        if accepted == 0 && failures.count == 1 { return first }
        return String(format: tr("Đã nhận %ld mục, %ld mục lỗi: %@"), accepted, failures.count, failures.prefix(3).joined(separator: "; ") + (failures.count > 3 ? "…" : ""))
    }
}

/// Dữ liệu kéo thả NỘI BỘ: danh sách mục tương đối Documents + mã của lần chạy app. Mã sai (gói do ứng dụng khác tạo, hoặc
/// của lần chạy trước) -> bỏ qua, không thao tác trên tệp của người dùng theo dữ liệu ngoài.
struct DragPayload: Codable, Equatable {
    static let type = "com.xtouchpr.entry"
    /// Mã ngẫu nhiên của lần chạy này.
    static let session = UUID().uuidString

    var session: String
    var items: [String]

    static func encode(_ items: [[String]], session: String = DragPayload.session) -> Data? {
        guard !items.isEmpty, items.count <= FileOps.maxItems else { return nil }
        return try? JSONEncoder().encode(DragPayload(session: session, items: items.map { $0.joined(separator: "/") }))
    }

    static func decode(_ data: Data, session: String = DragPayload.session) -> [[String]]? {
        guard data.count <= 4 * 1024 * 1024, let p = try? JSONDecoder().decode(DragPayload.self, from: data),
              p.session == session, !p.items.isEmpty, p.items.count <= FileOps.maxItems else { return nil }
        let parts = p.items.compactMap(AnchoredFS.components).filter { !$0.isEmpty }
        return parts.count == p.items.count ? parts : nil
    }
}
