import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Thao tác tệp NEO THEO FILE DESCRIPTOR cho REST Web Control (FA9 / FINAL-AUDIT 3a #14).
/// Mọi đường dẫn là danh sách thành phần TƯƠNG ĐỐI một thư mục gốc; mỗi thành phần được mở bằng
/// `openat(fd_cha, tên, O_DIRECTORY | O_NOFOLLOW)` từ fd của gốc — symlink ở BẤT KỲ thành phần nào (kể cả bị tráo
/// vào giữa lúc kiểm và lúc làm) làm thao tác thất bại thay vì đi ra ngoài gốc. Thành phần cuối không bao giờ bị đi
/// theo: xoá/chuyển/chép một symlink là thao tác trên CHÍNH liên kết. Chỉ Foundation + POSIX (test thật trên Linux).
enum AnchoredFS {
    struct Failure: LocalizedError, Equatable, CustomStringConvertible {
        let errno: Int32
        let what: String
        var description: String { errno == 0 ? what : "\(what): \(String(cString: strerror(errno)))" }
        var errorDescription: String? { description }
    }

    /// fd thư mục, tự đóng.
    final class Dir {
        let fd: Int32
        init(_ fd: Int32) { self.fd = fd }
        deinit { close(fd) }
    }

    static let maxDepth = 256

    /// CHỈ cho kiểm thử (R27-03): gọi trước mỗi `readdir` với (fd thư mục đang đọc, số mục đã đọc); trả errno ≠ nil
    /// -> giả lập `readdir` trả NULL kèm errno đó (lỗi I/O giữa chừng). nil trong sản phẩm.
    static var testReaddirFault: ((_ fd: Int32, _ read: Int) -> Int32?)? = nil
    static var testCloseFault: (() -> Int32?)? = nil                       // the same for the close of a file just written

    // MARK: - nền

    fileprivate static func fail(_ what: String, _ e: Int32 = errno) -> Failure { Failure(errno: e, what: what) }

    /// `call` works on `name` in the open folder `dir`. Refused because that belongs to root: `HomeAccess`, then once more.
    fileprivate static func again(_ dir: Int32, _ name: String, _ call: () -> Int32) -> Int32 {
        let r = call(), e = errno
        guard r < 0, HomeAccess.refused(e), let take = HomeAccess.take, let folder = path(dir), take(folder + "/" + name) else { errno = e; return r }
        return call()
    }
    private static func path(_ dir: Int32) -> String? {
        var b = [CChar](repeating: 0, count: Int(PATH_MAX) + 1)
        #if canImport(Darwin)
        return fcntl(dir, F_GETPATH, &b) == -1 ? nil : String(cString: b)
        #else
        return readlink("/proc/self/fd/\(dir)", &b, b.count - 1) <= 0 ? nil : String(cString: b)
        #endif
    }

    /// Thành phần hợp lệ: không rỗng, không ".", "..", không chứa byte "/" hay NUL. Kiểm theo BYTE (`PathBytes`, R39):
    /// "a/\u{301}b" là MỘT Character chứa "/" — `contains("/")` không thấy nhưng kernel vẫn tách tại đó.
    static func valid(_ name: String) -> Bool {
        !name.isEmpty && !PathBytes.isDotOrDotDot(name) && !name.utf8.contains(0) && !PathBytes.hasSlash(name)
    }

    /// "a/b/c" -> ["a","b","c"] (tách tại MỌI byte "/", như kernel); nil nếu có thành phần sai. "" / "/" -> [] (chính gốc).
    static func components(_ rel: String) -> [String]? {
        let parts = PathBytes.split(rel)
        return parts.allSatisfy(valid) ? parts : nil
    }

    /// Bytes that can still be written where `dir` is. iOS makes room by clearing caches, which statvfs does not count: the larger number counts. nil = not known.
    static func room(_ dir: Dir) -> Int64? {
        var v = statvfs()
        guard fstatvfs(dir.fd, &v) == 0 else { return nil }
        var free = Int64(clamping: UInt64(v.f_bavail).multipliedReportingOverflow(by: UInt64(v.f_frsize)).partialValue)
        #if canImport(Darwin)
        if let p = path(dir.fd), let more = try? URL(fileURLWithPath: p, isDirectory: true).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage { free = max(free, more) }
        #endif
        return free
    }

    /// Mở thư mục gốc (gốc là tin cậy: symlink trong đường dẫn GỐC được phân giải một lần).
    static func openRoot(_ root: URL) throws -> Dir {
        let path = root.standardizedFileURL.resolvingSymlinksInPath().path
        let fd = open(path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { throw fail("mở thư mục gốc") }
        return Dir(fd)
    }

    /// Mở thư mục con `name` của `dir` KHÔNG theo symlink.
    static func openDir(_ dir: Dir, _ name: String) throws -> Dir {
        guard valid(name) else { throw Failure(errno: EINVAL, what: "tên không hợp lệ") }        // ".." không bao giờ đi lên khỏi gốc
        let fd = again(dir.fd, name) { openat(dir.fd, name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC) }
        guard fd >= 0 else { throw fail("mở thư mục \(name)") }
        return Dir(fd)
    }

    /// Đi từ gốc qua `comps` (mọi thành phần là thư mục thật). create: tạo thành phần thiếu (mkdir -p).
    static func walk(_ root: Dir, _ comps: ArraySlice<String>, create: Bool) throws -> Dir {
        var cur = root
        for c in comps {
            guard valid(c) else { throw Failure(errno: EINVAL, what: "đường dẫn không hợp lệ") }
            if create && again(cur.fd, c, { mkdirat(cur.fd, c, 0o755) }) != 0 && errno != EEXIST { throw fail("tạo thư mục \(c)") }
            cur = try openDir(cur, c)
        }
        return cur
    }

    /// lstat một mục trong thư mục (không theo symlink). nil = không có.
    static func statAt(_ dir: Dir, _ name: String) throws -> stat? {
        guard valid(name) else { throw Failure(errno: EINVAL, what: "tên không hợp lệ") }
        var st = stat()
        if again(dir.fd, name, { fstatat(dir.fd, name, &st, AT_SYMLINK_NOFOLLOW) }) == 0 { return st }
        if errno == ENOENT { return nil }
        throw fail("đọc thông tin \(name)")
    }

    static func isDir(_ st: stat) -> Bool { (UInt32(st.st_mode) & UInt32(S_IFMT)) == UInt32(S_IFDIR) }
    static func isReg(_ st: stat) -> Bool { (UInt32(st.st_mode) & UInt32(S_IFMT)) == UInt32(S_IFREG) }
    static func isLink(_ st: stat) -> Bool { (UInt32(st.st_mode) & UInt32(S_IFMT)) == UInt32(S_IFLNK) }

    /// lstat của `comps` (không theo symlink ở mọi thành phần). nil = không có (kể cả thư mục trung gian thiếu).
    /// Thư mục trung gian là symlink / tệp -> lỗi.
    static func lstat(_ root: Dir, _ comps: [String]) throws -> stat? {
        guard !comps.isEmpty else { var st = stat(); guard fstat(root.fd, &st) == 0 else { throw fail("fstat gốc") }; return st }
        do {
            let (d, n) = try parent(root, comps, create: false)
            return try statAt(d, n)
        } catch let e as Failure where e.errno == ENOENT { return nil }
    }
    /// Có mục `comps`? (thư mục trung gian thiếu -> false; là symlink / không đi được -> lỗi)
    static func exists(_ root: Dir, _ comps: [String]) throws -> Bool { try lstat(root, comps) != nil }

    /// (thư mục cha đã mở, tên cuối) của `comps` (không rỗng).
    static func parent(_ root: Dir, _ comps: [String], create: Bool) throws -> (Dir, String) {
        guard let last = comps.last else { throw Failure(errno: EINVAL, what: "đường dẫn là chính gốc") }
        guard comps.allSatisfy(valid) else { throw Failure(errno: EINVAL, what: "đường dẫn không hợp lệ") }
        return (try walk(root, comps.dropLast(), create: create), last)
    }

    fileprivate static func writeAll(_ fd: Int32, _ data: Data) -> Bool {
        data.withUnsafeBytes { raw -> Bool in
            guard var p = raw.baseAddress else { return true }
            var left = raw.count
            while left > 0 {
                let n = write(fd, p, left)
                if n < 0 { if errno == EINTR { continue }; return false }
                if n == 0 { errno = EIO; return false }
                left -= n; p += n
            }
            return true
        }
    }

    /// The last error of a file may only be told here (a full or broken disk): not finished then, so the old content must stay. The descriptor is gone either way.
    fileprivate static func closed(_ fd: Int32) -> Bool {
        if close(fd) != 0, errno != EINTR { return false }
        if let e = testCloseFault?() { errno = e; return false }
        return true
    }

    fileprivate static func tempName() -> String { ".moc-part-" + UUID().uuidString + ".tmp" }

    // MARK: - ghi

    /// Ghi `data` vào tệp `comps` thay thế NGUYÊN TỬ (tệp tạm cùng thư mục + renameat). Đích là thư mục hoặc symlink
    /// -> lỗi (không ghi xuyên, không thay liên kết). createParents: mkdir -p cha. createOnly: đặt tên bằng linkat.
    static func writeFile(root: Dir, _ comps: [String], data: Data, createParents: Bool, createOnly: Bool = false) throws {
        let (dir, name) = try parent(root, comps, create: createParents)
        if let st = try statAt(dir, name) {
            if createOnly { throw Failure(errno: EEXIST, what: "file exists") }
            if isDir(st) { throw Failure(errno: EISDIR, what: "path is directory") }
            if isLink(st) { throw Failure(errno: ELOOP, what: "path is symlink") }
        }
        let tmp = tempName()
        let fd = again(dir.fd, tmp) { openat(dir.fd, tmp, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644) }
        guard fd >= 0 else { throw fail("tạo tệp tạm") }
        var ok = writeAll(fd, data), e = errno
        if !closed(fd), ok { ok = false; e = errno }
        guard ok else { unlinkat(dir.fd, tmp, 0); throw fail("ghi tệp", e) }
        if createOnly {
            // không ghi đè mục xuất hiện giữa chừng: link (thất bại nếu có) rồi bỏ tên tạm
            if linkat(dir.fd, tmp, dir.fd, name, 0) != 0 { let e2 = errno; unlinkat(dir.fd, tmp, 0)
                throw e2 == EEXIST ? Failure(errno: EEXIST, what: "file exists") : fail("đặt tên tệp", e2) }
            unlinkat(dir.fd, tmp, 0)
            return
        }
        if renameat(dir.fd, tmp, dir.fd, name) != 0 { let e2 = errno; unlinkat(dir.fd, tmp, 0); throw fail("đặt tên tệp", e2) }
    }

    /// Ghi tệp theo LUỒNG (tải lên lớn): dữ liệu vào tệp tạm cùng thư mục đích, `finish()` mới đặt tên thật (renameat — nguyên
    /// tử); huỷ/giải phóng khi chưa xong -> xoá tệp tạm, đích cũ còn nguyên.
    final class Upload {
        private let dir: Dir, name: String, tmp: String
        private var fd: Int32
        private(set) var written: Int64 = 0

        fileprivate init(dir: Dir, name: String) throws {
            self.dir = dir
            self.name = name
            tmp = AnchoredFS.tempName()
            let temp = tmp
            fd = AnchoredFS.again(dir.fd, temp) { openat(dir.fd, temp, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644) }
            guard fd >= 0 else { throw AnchoredFS.fail("tạo tệp tạm") }
        }

        func write(_ data: Data) throws {
            guard fd >= 0 else { throw Failure(errno: EBADF, what: "đã đóng") }
            guard AnchoredFS.writeAll(fd, data) else { let e = errno; cancel(); throw AnchoredFS.fail("ghi tệp", e) }
            written += Int64(data.count)
        }

        /// Đặt tên thật. createOnly: đích vừa xuất hiện -> EEXIST.
        func finish(createOnly: Bool = false) throws {
            guard fd >= 0 else { throw Failure(errno: EBADF, what: "đã đóng") }
            let whole = closed(fd), late = errno
            fd = -1
            guard whole else { unlinkat(dir.fd, tmp, 0); throw AnchoredFS.fail("ghi tệp", late) }
            if createOnly {
                if linkat(dir.fd, tmp, dir.fd, name, 0) != 0 {
                    let e = errno
                    unlinkat(dir.fd, tmp, 0)
                    throw e == EEXIST ? Failure(errno: EEXIST, what: "file exists") : AnchoredFS.fail("đặt tên tệp", e)
                }
                unlinkat(dir.fd, tmp, 0)
                return
            }
            if renameat(dir.fd, tmp, dir.fd, name) != 0 { let e = errno; unlinkat(dir.fd, tmp, 0); throw AnchoredFS.fail("đặt tên tệp", e) }
        }

        func cancel() {
            guard fd >= 0 else { return }
            close(fd)
            fd = -1
            unlinkat(dir.fd, tmp, 0)
        }

        deinit { cancel() }
    }

    /// Mở một lần tải lên vào `comps`. Đích là thư mục/symlink -> lỗi; thư mục cha phải có sẵn trừ khi createParents.
    static func upload(root: Dir, _ comps: [String], createParents: Bool = false) throws -> Upload {
        let (dir, name) = try parent(root, comps, create: createParents)
        if let st = try statAt(dir, name) {
            if isDir(st) { throw Failure(errno: EISDIR, what: "path is directory") }
            if isLink(st) { throw Failure(errno: ELOOP, what: "path is symlink") }
        }
        return try Upload(dir: dir, name: name)
    }

    /// Mở tệp thường để đọc (không theo symlink, không chặn ở FIFO). Trả (fd, thông tin); nơi gọi đóng fd.
    static func openRegular(root: Dir, _ comps: [String]) throws -> (fd: Int32, st: stat) {
        let (dir, name) = try parent(root, comps, create: false)
        let fd = again(dir.fd, name) { openat(dir.fd, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC) }
        guard fd >= 0 else { throw fail("mở \(name)") }
        var st = stat()
        guard fstat(fd, &st) == 0, isReg(st) else { close(fd); throw Failure(errno: EINVAL, what: "không phải tệp thường") }
        return (fd, st)
    }

    /// Tạo tệp MỚI (O_EXCL, không theo liên kết) để đọc/ghi; nơi gọi đóng fd.
    static func createNew(root: Dir, _ comps: [String]) throws -> Int32 {
        let (dir, name) = try parent(root, comps, create: false)
        let fd = again(dir.fd, name) { openat(dir.fd, name, O_RDWR | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644) }
        guard fd >= 0 else { throw fail("tạo \(name)") }
        return fd
    }

    /// mkdir -p `comps` (thành phần có sẵn phải là thư mục thật, không phải symlink).
    static func makeDirs(root: Dir, _ comps: [String]) throws {
        _ = try walk(root, comps[...], create: true)
    }

    // MARK: - xoá

    /// Xoá `name` trong `dir` (thư mục: đệ quy, mọi bước theo fd, không theo symlink).
    static func removeAt(_ dir: Dir, _ name: String, depth: Int = 0) throws {
        guard let st = try statAt(dir, name) else { throw Failure(errno: ENOENT, what: "không có \(name)") }
        if !isDir(st) {
            guard again(dir.fd, name, { unlinkat(dir.fd, name, 0) }) == 0 else { throw fail("xoá \(name)") }
            return
        }
        guard depth < maxDepth else { throw Failure(errno: ELOOP, what: "cây thư mục quá sâu") }
        let sub = try openDir(dir, name)
        for child in try entries(sub) { try removeAt(sub, child, depth: depth + 1) }
        guard again(dir.fd, name, { unlinkat(dir.fd, name, AT_REMOVEDIR) }) == 0 else { throw fail("xoá thư mục \(name)") }
    }

    /// Tên các mục trong thư mục (trừ "." ".."), đọc qua bản sao fd. `readdir` trả NULL: errno = 0 là hết thư mục,
    /// errno ≠ 0 là LỖI -> ném (R27-03: trước đây coi mọi NULL là hết -> chép/xoá thiếu mà vẫn báo thành công).
    static func entries(_ dir: Dir) throws -> [String] {
        let dfd = dup(dir.fd)
        guard dfd >= 0 else { throw fail("dup") }
        guard let dp = fdopendir(dfd) else { let e = errno; close(dfd); throw fail("đọc thư mục", e) }   // R27-08: giữ errno gốc
        defer { closedir(dp) }
        rewinddir(dp)
        var out: [String] = []
        while true {
            errno = 0
            var got = readdir(dp)
            if let f = testReaddirFault, let e = f(dfd, out.count) { got = nil; errno = e }
            guard let ent = got else {
                let e = errno
                if e != 0 { throw fail("đọc thư mục", e) }
                break
            }
            let name = withUnsafePointer(to: ent.pointee.d_name) {
                $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: ent.pointee.d_name)) { String(cString: $0) }
            }
            if name != "." && name != ".." { out.append(name) }
        }
        return out
    }

    // MARK: - chuyển (không ghi đè)

    /// Chuyển `from` -> `to` (cùng gốc), KHÔNG ghi đè đích có sẵn. Tệp/liên kết: linkat (thất bại nếu đích có — nguyên
    /// tử) rồi unlinkat nguồn. Thư mục: mkdirat giữ chỗ đích (thất bại nếu có) rồi renameat thay thư mục rỗng vừa tạo.
    static func move(root: Dir, from: [String], to: [String]) throws {
        let (sd, sn) = try parent(root, from, create: false)
        guard let st = try statAt(sd, sn) else { throw Failure(errno: ENOENT, what: "source not found") }
        let (dd, dn) = try parent(root, to, create: true)
        if isDir(st) {
            guard again(dd.fd, dn, { mkdirat(dd.fd, dn, 0o700) }) == 0 else {
                throw errno == EEXIST ? Failure(errno: EEXIST, what: "destination exists") : fail("giữ chỗ đích")
            }
            if again(sd.fd, sn, { renameat(sd.fd, sn, dd.fd, dn) }) != 0 { let e = errno; unlinkat(dd.fd, dn, AT_REMOVEDIR); throw fail("chuyển thư mục", e) }
            return
        }
        if again(dd.fd, dn, { again(sd.fd, sn) { linkat(sd.fd, sn, dd.fd, dn, 0) } }) == 0 {
            guard again(sd.fd, sn, { unlinkat(sd.fd, sn, 0) }) == 0 else { let e = errno; unlinkat(dd.fd, dn, 0); throw fail("bỏ tên nguồn", e) }
            return
        }
        if errno == EEXIST { throw Failure(errno: EEXIST, what: "destination exists") }
        // hệ tệp không hỗ trợ hard link: kiểm rồi đổi tên (khe nhỏ chỉ với bộ ghi KHÔNG qua FileWriteGate)
        guard try statAt(dd, dn) == nil else { throw Failure(errno: EEXIST, what: "destination exists") }
        guard again(dd.fd, dn, { again(sd.fd, sn) { renameat(sd.fd, sn, dd.fd, dn) } }) == 0 else { throw fail("chuyển tệp") }
    }

    // MARK: - chép (không ghi đè, không theo symlink)

    /// Chép `from` -> `to`: tệp thường (giữ quyền rwx), thư mục (đệ quy), symlink (chép CHÍNH liên kết). Loại khác
    /// (FIFO, thiết bị, socket) -> lỗi. Đích có sẵn -> "destination exists". Lỗi giữa chừng -> xoá phần đã chép.
    static func copy(root: Dir, from: [String], to: [String]) throws {
        let (sd, sn) = try parent(root, from, create: false)
        guard try statAt(sd, sn) != nil else { throw Failure(errno: ENOENT, what: "source not found") }
        let (dd, dn) = try parent(root, to, create: true)
        guard try statAt(dd, dn) == nil else { throw Failure(errno: EEXIST, what: "destination exists") }
        var later: [(path: [String], mode: mode_t)] = [], made = false
        do {
            try copyAt(sd, sn, dd, dn, depth: 0, path: [dn], later: &later, made: &made)
            // R27-04: thư mục nguồn thiếu quyền chủ (vd 0555) được tạo với chủ rwx để chép con; trả quyền đúng SAU KHI
            // chép xong CẢ CÂY, sâu trước — lỗi giữa chừng vẫn dọn được (mọi thư mục đích còn rwx cho chủ).
            for t in later.sorted(by: { $0.path.count > $1.path.count }) {
                let d = try walk(dd, t.path[...], create: false)
                guard fchmod(d.fd, t.mode) == 0 else { throw fail("đặt quyền thư mục \(t.path.joined(separator: "/"))") }
            }
        }
        // Only what this call made is taken away again: a name that appeared in between belongs to whoever put it there.
        catch { if made { try? removeAt(dd, dn) }; throw error }
    }

    private static func copyAt(_ sd: Dir, _ sn: String, _ dd: Dir, _ dn: String, depth: Int, path: [String],
                               later: inout [(path: [String], mode: mode_t)], made: inout Bool) throws {
        guard depth < maxDepth else { throw Failure(errno: ELOOP, what: "cây thư mục quá sâu") }
        if Task.isCancelled { throw Failure(errno: ECANCELED, what: dn) }                     // Cancel pressed: the partial copy is cleaned up like any other failure
        guard let st = try statAt(sd, sn) else { throw Failure(errno: ENOENT, what: "không có \(sn)") }
        let mode = mode_t(UInt32(st.st_mode) & 0o777)
        if isDir(st) {
            guard again(dd.fd, dn, { mkdirat(dd.fd, dn, mode | 0o700) }) == 0 else {
                throw errno == EEXIST ? Failure(errno: EEXIST, what: "destination exists") : fail("tạo thư mục \(dn)")
            }
            made = true
            let s = try openDir(sd, sn), d = try openDir(dd, dn)
            if mode & 0o700 != 0o700 {
                // quyền cuối = như mkdirat(mode) (umask vẫn áp cho nhóm/khác): bỏ các bit chủ mà nguồn không có
                var cur = stat()
                guard fstat(d.fd, &cur) == 0 else { throw fail("đọc quyền \(dn)") }
                later.append((path, mode_t(UInt32(cur.st_mode) & 0o777) & ~(0o700 & ~mode)))
            }
            for child in try entries(s) { try copyAt(s, child, d, child, depth: depth + 1, path: path + [child], later: &later, made: &made) }
            return
        }
        if isLink(st) {
            var buf = [CChar](repeating: 0, count: Int(PATH_MAX) + 1)
            let n = readlinkat(sd.fd, sn, &buf, buf.count - 1)
            guard n >= 0 else { throw fail("đọc liên kết \(sn)") }
            buf[n] = 0
            guard again(dd.fd, dn, { symlinkat(buf, dd.fd, dn) }) == 0 else {
                throw errno == EEXIST ? Failure(errno: EEXIST, what: "destination exists") : fail("tạo liên kết \(dn)")
            }
            made = true
            return
        }
        guard isReg(st) else { throw Failure(errno: EINVAL, what: "không chép được loại mục này: \(sn)") }
        let ifd = again(sd.fd, sn) { openat(sd.fd, sn, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC) }
        guard ifd >= 0 else { throw fail("mở \(sn)") }
        defer { close(ifd) }
        var ist = stat()
        guard fstat(ifd, &ist) == 0, isReg(ist) else { throw Failure(errno: EINVAL, what: "\(sn) không còn là tệp thường") }
        let ofd = again(dd.fd, dn) { openat(dd.fd, dn, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode) }
        guard ofd >= 0 else { throw errno == EEXIST ? Failure(errno: EEXIST, what: "destination exists") : fail("tạo \(dn)") }
        made = true
        var open = true
        defer { if open { close(ofd) } }
        var chunk = [UInt8](repeating: 0, count: 1 << 16)
        while true {
            if Task.isCancelled { throw Failure(errno: ECANCELED, what: dn) }
            let n = chunk.withUnsafeMutableBytes { read(ifd, $0.baseAddress, $0.count) }
            if n < 0 { if errno == EINTR { continue }; throw fail("đọc \(sn)") }
            if n == 0 { break }
            guard writeAll(ofd, Data(chunk[0..<n])) else { throw fail("ghi \(dn)") }
        }
        open = false
        guard closed(ofd) else { throw fail("ghi \(dn)") }
    }
}
