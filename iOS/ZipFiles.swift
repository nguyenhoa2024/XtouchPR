import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Nén / xem / giải nén ZIP cho trình quản lý tệp: MỌI loại tệp, từng mục hoặc cả tệp, có mật khẩu. Đọc/ghi ZIP qua `moc_host_zip_*` (minizip-ng), mọi thao tác đĩa qua
/// AnchoredFS (không theo liên kết, không ra ngoài thư mục ứng dụng). Dựng trong thư mục tạm cạnh đích rồi đổi tên: hỏng giữa chừng không để lại gì, không ghi đè mục
/// nào. Thuần Foundation, test: tests/zipfiles.
enum ZipFiles {
    static let maxEntries = 20_000, maxTotal = 1 << 40                                    // sizes: only a damaged archive says more

    struct Failure: LocalizedError, Equatable {
        let message: String
        init(_ message: String) { self.message = message }
        var errorDescription: String? { message }
    }

    /// Một mục trong ZIP. `id`: chỉ số trong tệp ZIP.
    struct Item: Identifiable, Equatable {
        let id: Int
        let path: [String]
        let isDir: Bool
        let size: Int
        var name: String { path.joined(separator: "/") + (isDir ? "/" : "") }
    }

    /// Một tệp ZIP đã mở: giữ fd nên danh sách và lần giải nén sau đó luôn nói về CÙNG một tệp, kể cả khi tên đã bị thay bằng tệp khác.
    final class Source {
        private let fd: Int32, size: Int64, time: [Int]
        /// `comps`: đường dẫn tương đối `root`; không theo liên kết.
        init(root: URL, _ comps: [String]) throws {
            let f: (fd: Int32, st: stat)
            do { f = try AnchoredFS.openRegular(root: try AnchoredFS.openRoot(root), comps) } catch { throw ZipFiles.broken }
            fd = f.fd; size = Int64(f.st.st_size); time = Source.stamp(f.st)
        }
        deinit { close(fd) }

        private static func stamp(_ st: stat) -> [Int] {
            #if canImport(Darwin)
            return [Int(st.st_mtimespec.tv_sec), Int(st.st_mtimespec.tv_nsec)]
            #else
            return [Int(st.st_mtim.tv_sec), Int(st.st_mtim.tv_nsec)]
            #endif
        }
        /// Nội dung bị ghi đè tại chỗ sau khi mở?
        private var changed: Bool { var st = stat(); return fstat(fd, &st) != 0 || Int64(st.st_size) != size || Source.stamp(st) != time }
        /// Ném lỗi khi tệp đã bị sửa: gọi sau khi đọc danh sách và ngay trước khi đưa kết quả giải nén ra.
        func check() throws { if changed { throw Failure(tr("Tệp ZIP đã thay đổi — hãy mở lại.")) } }

        func items() throws -> [Item] { let got = try ZipFiles.list(try zip()); try check(); return got }

        func zip(password: String? = nil) throws -> UpdatePackage.Zip {
            try check()
            // Phần cuối phải có bản ghi kết thúc: minizip-ng vẫn mở được một phần tệp tải thiếu -> giải nén thiếu mà báo xong.
            var tail = [UInt8](repeating: 0, count: Int(min(size, Int64(UpdatePackage.tailLength)))), got = 0
            while got < tail.count {
                let from = off_t(size) - off_t(tail.count) + off_t(got)
                let n = tail.withUnsafeMutableBytes { pread(fd, $0.baseAddress! + got, $0.count - got, from) }
                if n < 0 && errno == EINTR { continue }
                guard n > 0 else { throw ZipFiles.broken }
                got += n
            }
            guard UpdatePackage.isComplete(tail: Data(tail)) else { throw ZipFiles.broken }
            let copy = fcntl(fd, F_DUPFD_CLOEXEC, 0)
            guard copy >= 0, let zip = ZipReader.open(fd: copy, password: password?.isEmpty == true ? nil : password, legacyNames: true) else { throw ZipFiles.broken }
            return zip
        }
    }
    private static var broken: Failure { Failure(tr("Không mở được ZIP: tệp hỏng, tải thiếu hoặc không phải ZIP.")) }

    /// Các mục trong ZIP theo thứ tự. Đường dẫn ra ngoài (`..`…), tên không đọc được -> từ chối cả tệp.
    static func list(_ zip: UpdatePackage.Zip) throws -> [Item] {
        guard zip.entries.count <= maxEntries else { throw Failure(String(format: tr("ZIP có quá nhiều mục (tối đa %ld)."), maxEntries)) }
        var out: [Item] = [], total = 0
        for (i, e) in zip.entries.enumerated() {
            guard !e.name.isEmpty else { throw Failure(tr("ZIP chứa tên tệp không đọc được.")) }
            let path: [String]
            do { path = try ScriptPackage.components(e.name) } catch { throw Failure(String(format: tr("ZIP chứa đường dẫn không an toàn: %@"), String(e.name.prefix(120)))) }
            let isDir = PathBytes.hasSuffix(e.name, "/")
            guard !path.isEmpty, !isMacExtra(path, isDir) else { continue }                // "./" hoặc tệp phụ của macOS
            guard e.size >= 0, e.size <= maxTotal, total <= maxTotal - e.size else { throw Failure(tr("ZIP ghi dung lượng không hợp lệ.")) }
            total += e.size
            out.append(Item(id: i, path: path, isDir: isDir, size: e.size))
        }
        return out
    }
    /// Phần macOS tự thêm khi nén: thư mục gốc `__MACOSX` với các tệp `._*` bên trong. Mọi tệp khác, kể cả tệp ẩn (`._x`, `.DS_Store`), được giữ.
    private static func isMacExtra(_ p: [String], _ isDir: Bool) -> Bool { PathBytes.equal(p[0], "__MACOSX") && (isDir || PathBytes.hasPrefix(p[p.count - 1], "._")) }

    /// Các mục cần giải nén khi chọn `ids` (chọn thư mục = mọi thứ bên trong). nil = tất cả.
    static func chosen(_ items: [Item], _ ids: Set<Int>?) -> [Item] {
        guard let ids else { return items }
        final class Node { var next: [[UInt8]: Node] = [:], all = false }          // cây các thư mục được chọn: mỗi mục dừng ở thành phần đầu tiên không khớp
        let top = Node()
        for it in items where it.isDir && ids.contains(it.id) {
            var at = top
            for c in it.path.lazy.map({ Array($0.utf8) }) { let n = at.next[c] ?? Node(); at.next[c] = n; at = n }                  // so theo byte như tên trong ZIP
            at.all = true
        }
        func inside(_ path: [String]) -> Bool {
            var at = top
            for c in path.dropLast() { guard let n = at.next[Array(c.utf8)] else { return false }; if n.all { return true }; at = n }
            return false
        }
        return items.filter { ids.contains($0.id) || inside($0.path) }
    }

    /// Giải nén vào thư mục MỚI tên `folder` (trùng thì thêm số) trong `dir`. Trả tên thư mục đã tạo. `tick` nhận số mục đã xong, trả false = dừng.
    /// `verify` chạy ngay trước khi đặt tên thư mục kết quả (tệp ZIP bị sửa giữa chừng -> không đưa ra).
    static func extract(_ zip: UpdatePackage.Zip, only ids: Set<Int>? = nil, root: URL, into dir: [String], folder: String, room: Int64? = nil,
                        verify: () throws -> Void = {}, tick: (Int) -> Bool = { _ in true }) throws -> String {
        let items = chosen(try list(zip), ids)
        guard !items.isEmpty else { throw Failure(tr("ZIP không có mục nào để giải nén.")) }
        guard AnchoredFS.valid(folder) else { throw Failure(tr("Tên không hợp lệ.")) }
        // Tên trùng khi không phân biệt hoa/thường, tệp đè thư mục… -> từ chối trước khi ghi (ổ của iOS gộp chúng làm một).
        do { try ScriptPackage.validateLayout(items.map { .init(path: ["x"] + $0.path, isDir: $0.isDir, data: Data()) }) }
        catch { throw Failure(tr("ZIP có các tên xung đột nhau nên không giải nén được.") + " (\(error))") }
        let base = try AnchoredFS.openRoot(root), stage = ".zip-" + UUID().uuidString
        // Before anything is written: a full disk harms every app on the device. `room` = free space for tests.
        var need: Int64 = 0
        for it in items where !it.isDir { need = need.addingReportingOverflow(Int64(it.size)).overflow ? .max : need + Int64(it.size) }
        if let free = room ?? AnchoredFS.room(base), need > free { throw Failure(tr("Không đủ chỗ trống để giải nén.")) }
        try AnchoredFS.makeDirs(root: base, dir + [stage])
        var moved = false
        defer { if !moved { discard(base, dir + [stage]) } }
        for (n, it) in items.enumerated() {
            guard tick(n) else { throw Failure(tr("Đã huỷ.")) }
            if it.isDir { try AnchoredFS.makeDirs(root: base, dir + [stage] + it.path); continue }
            if let save = zip.save {
                let to = dir + [stage] + it.path
                if it.path.count > 1 { try AnchoredFS.makeDirs(root: base, dir + [stage] + it.path.dropLast()) }
                let fd = try AnchoredFS.createNew(root: base, to); defer { close(fd) }
                guard save(it.id, fd) else { throw Failure(String(format: tr("Không đọc được %@ (tệp hỏng, hoặc cần đúng mật khẩu)."), it.name)) }
                var st = stat()
                guard fstat(fd, &st) == 0, Int(st.st_size) == it.size else { throw Failure(String(format: tr("%@ không đúng dung lượng ghi trong ZIP."), it.name)) }
                continue
            }
            guard let data = zip.read(it.id) else { throw Failure(String(format: tr("Không đọc được %@ (tệp hỏng, hoặc cần đúng mật khẩu)."), it.name)) }
            guard data.count == it.size else { throw Failure(String(format: tr("%@ không đúng dung lượng ghi trong ZIP."), it.name)) }
            try AnchoredFS.writeFile(root: base, dir + [stage] + it.path, data: data, createParents: true)
        }
        let name = FileOps.freeName(root: root, in: dir, folder)
        guard tick(items.count) else { throw Failure(tr("Đã huỷ.")) }                  // lần hỏi cuối, sát lúc đưa ra
        try verify()
        try AnchoredFS.move(root: base, from: dir + [stage], to: dir + [name])
        moved = true
        return name
    }

    /// Nén `items` (đường dẫn tương đối `root`) thành `name`.zip trong `dir`. Liên kết tượng trưng không được nén. Trả (tên tệp, số liên kết đã bỏ).
    static func compress(root: URL, items: [[String]], into dir: [String], name: String, password: String? = nil, tick: (Int) -> Bool = { _ in true }) throws -> (name: String, skipped: Int) {
        let base = try AnchoredFS.openRoot(root), top = FileOps.topMost(items)
        guard !top.isEmpty else { throw Failure(tr("Chưa chọn mục nào.")) }
        guard AnchoredFS.valid(name + ".zip") else { throw Failure(tr("Tên không hợp lệ.")) }
        let temp = ".zip-" + UUID().uuidString + ".tmp"
        var handle: UnsafeMutableRawPointer?, done = false
        // Tệp tạm tạo bằng openat trong thư mục đích đã mở; minizip ghi thẳng vào fd đó, không mở lại theo đường dẫn.
        guard moc_host_zip_open_fd(try AnchoredFS.createNew(root: base, dir + [temp]), 1, password, password == nil ? 0 : 1, &handle) == 0, let handle else {
            discard(base, dir + [temp]); throw Failure(tr("Không tạo được tệp ZIP."))
        }
        var open = true
        defer {
            if open { _ = moc_host_zip_close(handle, 1) }
            if !done { discard(base, dir + [temp]) }
        }
        var count = 0, skipped = 0, names = Set<String>()
        func add(_ parent: AnchoredFS.Dir, _ leaf: String, as entry: String, depth: Int) throws {
            guard let st = try AnchoredFS.statAt(parent, leaf) else { throw Failure(String(format: tr("Không còn mục %@."), leaf)) }
            if AnchoredFS.isLink(st) { skipped += 1; return }
            count += 1
            guard count <= maxEntries, depth <= ScriptPackage.maxDepth else { throw Failure(String(format: tr("Quá nhiều mục để nén (tối đa %ld)."), maxEntries)) }
            guard tick(count) else { throw Failure(tr("Đã huỷ.")) }
            if AnchoredFS.isDir(st) {
                guard moc_host_zip_put(handle, entry + "/", Int64(modified(st)), UInt32(st.st_mode), 1) == 0, moc_host_zip_put_end(handle) == 0 else { throw Failure(tr("Ghi ZIP thất bại (hết chỗ trống?).")) }
                let d = try AnchoredFS.openDir(parent, leaf)
                for child in try AnchoredFS.entries(d).sorted() { try add(d, child, as: entry + "/" + child, depth: depth + 1) }
                return
            }
            guard AnchoredFS.isReg(st) else { skipped += 1; return }
            let fd = openat(parent.fd, leaf, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
            guard fd >= 0 else { throw Failure(String(format: tr("Không đọc được %@."), entry)) }
            defer { close(fd) }
            var own = stat()
            guard fstat(fd, &own) == 0, AnchoredFS.isReg(own) else { throw Failure(String(format: tr("Không đọc được %@."), entry)) }
            guard moc_host_zip_put(handle, entry, Int64(modified(own)), UInt32(own.st_mode), 0) == 0 else { throw Failure(tr("Ghi ZIP thất bại (hết chỗ trống?).")) }
            var piece = [UInt8](repeating: 0, count: 256 * 1024)
            while true {
                let n = read(fd, &piece, piece.count)
                if n < 0 && errno == EINTR { continue }
                guard n >= 0 else { throw Failure(String(format: tr("Không đọc được %@."), entry)) }
                if n == 0 { break }
                guard moc_host_zip_put_data(handle, piece, Int32(n)) == 0 else { throw Failure(tr("Ghi ZIP thất bại (hết chỗ trống?).")) }
            }
            guard moc_host_zip_put_end(handle) == 0 else { throw Failure(tr("Ghi ZIP thất bại (hết chỗ trống?).")) }
        }
        for item in top {
            let (parent, leaf) = try AnchoredFS.parent(base, item, create: false)
            // Hai mục cùng tên từ hai thư mục khác nhau: đánh số để không đè nhau trong ZIP.
            var entry = leaf, n = 1
            while !names.insert(ScriptPackage.foldKey(entry)).inserted { n += 1; entry = FileOps.numbered(leaf, n) }
            try add(parent, leaf, as: entry, depth: 1)
        }
        guard count > 0 else { throw Failure(tr("Không có tệp nào để nén (liên kết không được nén).")) }
        open = false
        guard moc_host_zip_close(handle, 0) == 0 else { throw Failure(tr("Ghi ZIP thất bại (hết chỗ trống?).")) }
        let final = FileOps.freeName(root: root, in: dir, name + ".zip")
        guard tick(count) else { throw Failure(tr("Đã huỷ.")) }                        // lần hỏi cuối, sau khi ghi xong
        try AnchoredFS.move(root: base, from: dir + [temp], to: dir + [final])
        done = true
        return (final, skipped)
    }

    private static func modified(_ st: stat) -> Int {
        #if canImport(Darwin)
        return Int(st.st_mtimespec.tv_sec)
        #else
        return Int(st.st_mtim.tv_sec)
        #endif
    }
    private static func discard(_ base: AnchoredFS.Dir, _ comps: [String]) {
        if let (d, n) = try? AnchoredFS.parent(base, comps, create: false) { try? AnchoredFS.removeAt(d, n) }
    }
}
