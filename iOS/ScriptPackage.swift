import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Gói script `.tep` / `.tar` cho `POST /api/script/<p>/run` và `/api/script/<p>/debug` — GIAO DIỆN như bản gốc
/// (open-http-router.lua, đọc tĩnh `tar_extract`, `read_project_config`, nhánh `.tep/.tar` của hai route; mã tự viết):
/// - giải nén vào `<thư mục chứa gói>/<tên gói bỏ đuôi>/`; mục cũ cùng tên bị XOÁ trước (như gốc); bỏ mục có tên cuối
///   `.DS_Store` hoặc bắt đầu `._`; gói `.tar` bị xoá sau khi giải nén, `.tep` giữ lại;
/// - `.config` (JSON object) có `type == "xpp"` -> gói XPP: giải nén thành `<tên>.xpp` (thay bản cũ), `Info.lua`/`.xui` được thêm `_config`/`_DEBUG` và
///   tên gói thêm "-debug" như gốc (`debugging`); người gọi chạy Executable hoặc mở giao diện cấu hình (`Prepared.bundle`);
/// - có `main.lua` ở gốc gói -> chạy nó, `package.path` thêm `<thư mục gói>/?.lua` ở ĐẦU (gốc còn thêm `?.xxt` mã hoá và
///   `package.cpath` `?.so` — XtouchPR không nạp hai loại đó);
/// - không có `main.lua` -> "định dạng xxt cổ điển": chép mọi tệp không ẩn của gói vào thư mục chính (XXT_HOME_PATH =
///   Documents) theo CÙNG đường dẫn tương đối (ghi đè), xoá thư mục đã giải nén, chạy `lua/scripts/main.lua` (không đổi
///   `package.path`). Như gốc, gói cổ điển KHÔNG bắt buộc chứa `lua/scripts/main.lua` (gói chỉ cập nhật vài tệp rồi chạy
///   `main.lua` đã cài trước đó — R34-01 ghi nhận, giữ đúng gốc; người gọi đã xác thực vẫn chạy được mọi script qua `/run`);
/// - gỡ lỗi: cổng ở `.vscode/launch.json` `configurations[1].connectionPort or .port` thay mặc định 8818 (query/tiêu đề/
///   `spawn_args` của yêu cầu vẫn đè lên — `WebApiCompat.debugPort(fallback:)`). JSON chặt như gốc (có chú thích -> bỏ qua).
/// Khác gốc CÓ CHỦ Ý (an toàn): chỉ tạo thư mục + tệp thường — symlink/hardlink/thiết bị/FIFO trong gói bị BỎ (gốc ghi
/// thành tệp rỗng); đường dẫn có `..`, NUL, tên > 255 byte hoặc không phải UTF-8 -> từ chối CẢ gói (gốc nối thẳng); mọi
/// ghi/xoá theo fd (AnchoredFS, O_NOFOLLOW) nên symlink trong thư mục đích không đưa thao tác ra ngoài; trần kích thước;
/// `.tar` chỉ bị xoá khi giải nén THÀNH CÔNG (gốc xoá cả khi lỗi); gói KHÔNG có tệp nào -> từ chối (gốc chạy `main.lua` cũ —
/// R34-01); gói cổ điển có tệp nằm trong chính thư mục giải nén (sẽ bị xoá ngay sau khi chép) -> từ chối TRƯỚC khi đụng tệp
/// (R34-03); `.config`/`launch.json` đọc từ nội dung gói đã kiểm (không đọc lại đĩa), gói XPP bị từ chối TRƯỚC khi xoá thư
/// mục cũ (R34-04); tệp chạy đọc theo fd ngay trong khoá ghi (R34-02); siêu dữ liệu GNU/pax treo ở cuối gói -> hỏng (R34-09).
/// Foundation + POSIX thuần — test thật trên Linux: tests/scriptpackage/main.swift.
enum ScriptPackage {
    struct Failure: Error, Equatable, CustomStringConvertible {
        let message: String
        var code: Int32 = 0            // errno khi có; -1 = tồn tại nhưng không phải tệp thường
        var description: String { message }
    }

    /// Tệp chạy đọc theo fd (R34-02/R35-05): `notFile` = không có / không phải tệp thường / symlink (404 như trước);
    /// `unreadable` = có nhưng đọc lỗi (hết fd, quyền, I/O — 400 như ScriptSource.load trước đây).
    enum MainFile: Equatable {
        case data(Data)
        case notFile
        case unreadable(String)
    }

    struct Entry: Equatable {
        let path: [String]
        let isDir: Bool
        let data: Data
    }

    /// Gói đã sẵn sàng chạy. `main`/`packageDir` là thành phần TƯƠNG ĐỐI thư mục chính (Documents).
    struct Prepared: Equatable {
        let main: [String]
        let packageDir: [String]?      // nil = định dạng cổ điển (không thêm package.path)
        let launchPort: Int?           // .vscode/launch.json
        /// Nội dung tệp chạy, đọc theo fd (O_NOFOLLOW, tệp thường) NGAY trong prepare — cùng khoá ghi, không tra lại đường
        /// dẫn (R34-02). Tối đa `mainLimit + 1` byte (để ScriptSource.decode báo "quá dài").
        let source: MainFile
        /// Gói XPP đã giải nén (thành phần tương đối Documents); khi có, `main`/`source` không dùng.
        var bundle: [String]? = nil
    }

    static let maxArchiveBytes = 32 << 20
    static let maxEntries = 10_000
    static let maxDepth = 64
    static let maxSideFile = 1 << 20     // .config, launch.json

    static func isPackage(ext: String) -> Bool { let e = ext.lowercased(); return e == "tep" || e == "tar" }

    // MARK: - đọc tar (POSIX ustar / GNU / pax)

    /// Danh sách mục (thư mục + tệp thường) theo thứ tự trong gói. Lỗi = gói hỏng/không an toàn (không giải nén gì).
    /// KHÔNG chép (R37): đọc thẳng trên `Data` của gói, dữ liệu mục là lát `Data` dùng chung bộ nhớ gói — trước đây chép gói
    /// sang [UInt8] rồi chép từng mục (đỉnh ~3 × kích thước gói khi parse).
    static func parse(_ archive: Data) throws -> [Entry] {
        guard archive.count <= maxArchiveBytes else { throw Failure(message: "package too large") }
        let b = archive.startIndex == 0 ? archive : Data(archive)      // chỉ số từ 0
        var out: [Entry] = []
        var off = 0
        var longName: String? = nil, paxPath: String? = nil, paxSize: Int? = nil
        var pendingMeta = false        // R34-09: đã gặp header L/K/x (áp cho mục KẾ TIẾP) mà chưa có mục đó
        var ended = false
        while off + 512 <= b.count {
            if b[off ..< off + 512].allSatisfy({ $0 == 0 }) { ended = true; break }
            guard checksumOK(b, off) else { throw Failure(message: "package corrupt: header checksum") }
            let type = b[off + 156]
            let isMeta = type == ascii("L") || type == ascii("K") || type == ascii("x") || type == ascii("g")
            guard var size = number(b, off + 124, 12) else { throw Failure(message: "package corrupt: size") }
            if !isMeta, let ps = paxSize { size = ps }
            let start = off + 512
            guard size <= b.count - start else { throw Failure(message: "package truncated") }
            let end = start + size
            switch type {
            case ascii("L"):
                guard let n = cString(b[start ..< end]) else { throw Failure(message: "package corrupt: name is not UTF-8") }
                longName = n; pendingMeta = true
            case ascii("x"):
                try pax(b[start ..< end], path: &paxPath, size: &paxSize); pendingMeta = true
            case ascii("K"):
                pendingMeta = true
            case ascii("g"):
                break
            case ascii("0"), 0, ascii("7"), ascii("5"):
                let raw = paxPath ?? longName ?? headerName(b, off)
                paxPath = nil; longName = nil; paxSize = nil; pendingMeta = false
                guard let name = raw else { throw Failure(message: "package corrupt: name is not UTF-8") }
                let comps = try components(name)
                let isDir = type == ascii("5") || (name.utf8.last == PathBytes.slash && size == 0)
                guard let last = comps.last, !PathBytes.equal(last, ".DS_Store"), !PathBytes.hasPrefix(last, "._") else { break }
                guard out.count < maxEntries else { throw Failure(message: "package has too many entries") }
                out.append(Entry(path: comps, isDir: isDir, data: isDir ? Data() : b[start ..< end]))   // lát, không chép
            default:
                // hardlink '1', symlink '2', thiết bị '3'/'4', FIFO '6', loại lạ: BỎ (không tạo) — xem chú thích kiểu.
                paxPath = nil; longName = nil; paxSize = nil; pendingMeta = false
            }
            let padded = (size + 511) / 512 * 512
            guard padded <= b.count - start else { off = b.count; break }   // khối cuối thiếu đệm: chấp nhận như tar
            off = start + padded
        }
        if !ended && off != b.count { throw Failure(message: "package truncated") }
        if pendingMeta { throw Failure(message: "package truncated: metadata without entry") }
        return out
    }

    private static func ascii(_ c: Unicode.Scalar) -> UInt8 { UInt8(c.value) }

    /// Tổng kiểm tra: trường chksum coi là 8 dấu cách; chấp nhận cả tổng có dấu (một số tar cũ).
    static func checksumOK<C: RandomAccessCollection>(_ b: C, _ off: Int) -> Bool where C.Element == UInt8, C.Index == Int {
        guard let stored = number(b, off + 148, 8) else { return false }
        var u = 0, s = 0
        for i in 0 ..< 512 {
            let v = (148 ..< 156).contains(i) ? UInt8(0x20) : b[off + i]
            u += Int(v); s += Int(Int8(bitPattern: v))
        }
        return stored == u || stored == s
    }

    /// Số trong trường header: bát phân (khoảng trắng đầu, kết thúc NUL/khoảng trắng) hoặc base-256 GNU (bit cao).
    /// Tính bằng Int64 (Int 32 bit cũng đúng — R34-08), trần 2^40, đổi sang Int bằng `Int(exactly:)`.
    static let fieldLimit: Int64 = 1 << 40
    static func number<C: RandomAccessCollection>(_ b: C, _ off: Int, _ len: Int) -> Int? where C.Element == UInt8, C.Index == Int {
        let f = b[off ..< off + len]
        if let first = f.first, first & 0x80 != 0 {
            guard first != 0xFF else { return nil }                 // số âm
            var v = Int64(first & 0x7F)
            for x in f.dropFirst() { guard v < fieldLimit else { return nil }; v = (v << 8) | Int64(x) }
            guard v < fieldLimit else { return nil }
            return Int(exactly: v)
        }
        var i = f.startIndex
        var v: Int64 = 0
        while i < f.endIndex, f[i] == 0x20 { i += 1 }
        while i < f.endIndex, (0x30 ... 0x37).contains(f[i]) {
            v = v * 8 + Int64(f[i] - 0x30)
            guard v < fieldLimit else { return nil }
            i += 1
        }
        while i < f.endIndex { guard f[i] == 0 || f[i] == 0x20 else { return nil }; i += 1 }
        return Int(exactly: v)
    }

    /// Chuỗi tới NUL đầu tiên, UTF-8 CHẶT (nil nếu hỏng).
    static func cString<S: Collection>(_ s: S) -> String? where S.Element == UInt8 {
        let bytes = s.prefix(while: { $0 != 0 })
        return String(bytes: bytes, encoding: .utf8)
    }

    /// Tên trong header: `name`; POSIX ustar ("ustar\0") ghép `prefix/name`. GNU ("ustar ") dùng vùng prefix cho việc khác.
    static func headerName<C: RandomAccessCollection>(_ b: C, _ off: Int) -> String? where C.Element == UInt8, C.Index == Int {
        guard let name = cString(b[off ..< off + 100]) else { return nil }
        let magic = Array(b[off + 257 ..< off + 263])
        if magic == Array("ustar".utf8) + [0] {
            guard let prefix = cString(b[off + 345 ..< off + 500]) else { return nil }
            if !prefix.isEmpty { return prefix + "/" + name }
        }
        return name
    }

    /// Bản ghi pax "<độ dài> <khoá>=<giá trị>\n": dùng `path` và `size` cho mục KẾ TIẾP.
    static func pax<C: RandomAccessCollection>(_ s: C, path: inout String?, size: inout Int?) throws
        where C.Element == UInt8, C.Index == Int {
        var i = s.startIndex
        while i < s.endIndex {
            var len = 0, j = i
            while j < s.endIndex, (0x30 ... 0x39).contains(s[j]) {
                len = len * 10 + Int(s[j] - 0x30); j += 1
                guard len <= s.count else { throw Failure(message: "package corrupt: pax record") }
            }
            guard j < s.endIndex, s[j] == 0x20, len > j - i + 1, i + len <= s.endIndex, s[i + len - 1] == 0x0A else {
                throw Failure(message: "package corrupt: pax record")
            }
            let body = s[(j + 1) ..< (i + len - 1)]
            guard let eq = body.firstIndex(of: UInt8(ascii: "=")) else { throw Failure(message: "package corrupt: pax record") }
            let key = String(decoding: body[body.startIndex ..< eq], as: UTF8.self)
            let value = body[(eq + 1)...]
            switch key {
            case "path":
                guard !value.contains(0), let p = String(bytes: value, encoding: .utf8) else {
                    throw Failure(message: "package corrupt: name is not UTF-8")
                }
                path = p
            case "size":
                guard let t = String(bytes: value, encoding: .utf8), let n = Int64(t), n >= 0, n < fieldLimit,
                      let v = Int(exactly: n) else {
                    throw Failure(message: "package corrupt: pax size")
                }
                size = v
            default:
                break
            }
            i += len
        }
    }

    /// "a/./b/" -> ["a","b"]; `..`, NUL, tên > 255 byte, quá sâu -> từ chối. Tên tuyệt đối "/x" -> ["x"] (như gốc nối vào
    /// thư mục gói).
    static func components(_ name: String) throws -> [String] {
        var out: [String] = []
        for p in PathBytes.split(name) {                  // theo byte như kernel (R39)
            if PathBytes.equal(p, ".") { continue }
            guard AnchoredFS.valid(p), p.utf8.count <= 255 else { throw Failure(message: "unsafe path in package: \(name)") }
            out.append(p)
        }
        guard out.count <= maxDepth else { throw Failure(message: "package path too deep") }
        return out
    }

    // MARK: - giải nén + chuẩn bị chạy

    /// Đọc tệp THƯỜNG `name` trong `dir` (không theo symlink, open + fstat cùng fd), tối đa `limit` byte.
    static func readRegular(_ dir: AnchoredFS.Dir, _ name: String, limit: Int, truncate: Bool = false) throws -> Data {
        let fd = openat(dir.fd, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else { throw Failure(message: "cannot open \(name)", code: errno) }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0 else { throw Failure(message: "cannot stat \(name)", code: errno) }
        guard AnchoredFS.isReg(st) else { throw Failure(message: "\(name) is not a file", code: -1) }
        guard truncate || Int64(st.st_size) <= Int64(limit) else { throw Failure(message: "\(name) too large") }
        var out = Data()
        out.reserveCapacity(Int(min(max(Int64(st.st_size), 0), Int64(limit))))   // không nhân đôi khi lớn dần
        var buf = [UInt8](repeating: 0, count: 65536)
        while true {
            let want = truncate ? min(buf.count, limit - out.count) : buf.count
            if want == 0 { break }
            let n = read(fd, &buf, want)
            if n < 0 { if errno == EINTR { continue }; throw Failure(message: "read \(name) failed", code: errno) }
            if n == 0 { break }
            out.append(buf, count: n)
            guard out.count <= limit else { throw Failure(message: "\(name) too large") }
        }
        return out
    }

    /// Tệp `path` trong gói SAU khi giải nén, tính từ danh sách mục (mục sau đè mục trước như tar): nội dung tệp thường,
    /// hoặc nil (không có / là thư mục / thư mục cha bị thay bằng tệp; mục thư mục tạo lại cha không xoá gì — như giải nén). Đọc từ bộ nhớ — không đọc lại đĩa (R34-04).
    static func member(_ entries: [Entry], _ path: [String]) -> Data? {
        var found: Data? = nil
        for e in entries {
            if e.path == path { found = e.isDir ? nil : e.data }
            else if !e.isDir, e.path.count < path.count, Array(path.prefix(e.path.count)) == e.path { found = nil }   // cha thành tệp
        }
        return found
    }

    /// Cổng trong `.vscode/launch.json`: `configurations[1].connectionPort or configurations[1].port` (Lua `or`: chỉ
    /// vắng/false mới xét `port`), chuẩn hoá như gốc. nil = không có/không hợp lệ.
    static func launchPort(_ data: Data) -> Int? {
        guard let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let confs = obj["configurations"] as? [Any], let first = confs.first as? [String: Any] else { return nil }
        return WebApiCompat.normalizeDebugPort(luaOr(first["connectionPort"], first["port"]))
    }

    /// `a or b` của Lua trên giá trị JSON: a vắng (nil) hoặc `false` -> b.
    static func luaOr(_ a: Any?, _ b: Any?) -> Any? {
        guard let a else { return b }
        if let n = a as? NSNumber, String(cString: n.objCType) == "c", !n.boolValue { return b }
        return a
    }

    /// Trần số nút cây đường dẫn khi kiểm bố cục (R36-03): mỗi thành phần thư mục/tệp KHÁC NHAU là một nút; gói thật có vài
    /// trăm. Chặn gói hợp lệ nhưng phình bộ nhớ (10 000 mục × 64 tầng riêng biệt) TRƯỚC khi giữ khoá ghi lâu.
    static let maxLayoutNodes = 50_000

    /// Khoá so sánh tên "như ổ không phân biệt hoa/thường" (R36-01/R37-01/R38-01): NFD → case folding → hoa → thường → NFD
    /// (σ/ς, ß/ẞ/SS, ǅ/ǆ trùng nhau) — gộp NHIỀU hơn ổ thật là hướng an toàn (chỉ từ chối thêm). String của Swift so sánh tương
    /// đương chính tắc; tên tương đương mà khác byte bị bắt riêng (xem validateLayout). Dùng chung cho mọi phép so tên trong gói.
    /// R37-01: tách chính tắc (NFD) TRƯỚC khi đổi hoa/thường rồi tách lại — đổi hoa/thường trước có thể tách hai dạng tương
    /// đương (vd. α + U+0345 + U+0301 / α + U+0301 + U+0345: U+0345 hoa thành Ι rời dấu) thành hai khoá.
    /// R38-01: gập chữ (case folding của Foundation, `.caseInsensitive`) TRƯỚC vòng hoa→thường — riêng hoa/thường không gộp
    /// ẞ (U+1E9E) với ß/SS (ẞ hoa vẫn là ẞ). Vẫn là XẤP XỈ thận trọng của ổ không phân biệt hoa/thường (chỉ gộp thêm).
    static func foldKey(_ s: String) -> String {
        s.decomposedStringWithCanonicalMapping.folding(options: [.caseInsensitive], locale: nil)
            .uppercased().lowercased().decomposedStringWithCanonicalMapping
    }
    static func foldPath(_ p: [String]) -> [String] { p.map(foldKey) }

    /// Kiểm bố cục TRƯỚC khi đụng đĩa (R35-01/R35-03/R36): dựng CÂY thành phần (mỗi nút giữ tên gốc + loại một lần — R36-03)
    /// mô phỏng giải nén: thư mục tường minh + thư mục cha ngầm; tệp thường thay tệp thường cùng chỗ được phép (mục sau đè);
    /// tệp/thư mục chồng nhau (giải nén sẽ hỏng GIỮA chừng, sau khi bản cũ đã bị xoá) -> lỗi. Hai tên trùng khoá `foldKey`
    /// mà khác BYTE (khác hoa/thường, hoặc cùng chữ khác dạng chuẩn hoá Unicode) -> lỗi: ổ không phân biệt hoa/thường hay
    /// không phân biệt chuẩn hoá (APFS) gộp làm một — KHÁC gốc có chủ ý, thận trọng trên mọi ổ. Tên dành riêng (`main.lua`,
    /// `.config`, `.vscode/launch.json`) viết khác byte -> lỗi.
    static func validateLayout(_ entries: [Entry]) throws {
        final class Node {
            let name: String
            let isDir: Bool
            var children: [String: Node] = [:]
            init(_ name: String, _ isDir: Bool) { self.name = name; self.isDir = isDir }
        }
        let top = Node("", true)
        var nodes = 0
        for e in entries {
            var cur = top
            for (i, c) in e.path.enumerated() {
                let wantDir = i < e.path.count - 1 || e.isDir
                let k = foldKey(c)
                if let n = cur.children[k] {
                    guard n.name.utf8.elementsEqual(c.utf8) else {
                        let at = e.path.prefix(i).joined(separator: "/")
                        throw Failure(message: "package has names differing only by case or Unicode form: "
                                      + (at.isEmpty ? "" : at + "/") + n.name + " / " + c)
                    }
                    guard n.isDir == wantDir else {
                        throw Failure(message: "package has a file and a directory at " + e.path.prefix(i + 1).joined(separator: "/"))
                    }
                    cur = n
                } else {
                    nodes += 1
                    guard nodes <= maxLayoutNodes else { throw Failure(message: "package has too many paths") }
                    let n = Node(c, wantDir)
                    cur.children[k] = n
                    cur = n
                }
            }
        }
        for reserved in [["main.lua"], [".config"], [".vscode"], [".vscode", "launch.json"]] {
            var cur: Node? = top
            for (i, c) in reserved.enumerated() {
                guard let n = cur?.children[foldKey(c)] else { cur = nil; break }
                guard n.name.utf8.elementsEqual(c.utf8) else {
                    throw Failure(message: "package name is ambiguous (case): " + (reserved.prefix(i) + [n.name]).joined(separator: "/"))
                }
                cur = n
            }
        }
    }

    /// `.config` (JSON object) có `type == "xpp"`?
    static func isXPP(_ data: Data?) -> Bool {
        guard let data, let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        return (obj["type"] as? String) == "xpp"
    }

    /// Giải nén gói `archive` (thành phần tương đối `home`, nằm trong thư mục script) và trả tệp cần chạy + NỘI DUNG của nó
    /// (đọc tối đa `mainLimit + 1` byte). Gọi trong FileWriteGate.exclusive, ngoài hàng đợi mạng.
    static func prepare(archive: [String], home: URL, mainLimit: Int = 262_144) throws -> Prepared {
        guard let fileName = archive.last else { throw Failure(message: "invalid path") }
        let ext = (fileName as NSString).pathExtension.lowercased()
        guard isPackage(ext: ext) else { throw Failure(message: "not a package") }
        let baseName = (fileName as NSString).deletingPathExtension
        guard AnchoredFS.valid(baseName) else { throw Failure(message: "invalid package name") }
        let root: AnchoredFS.Dir
        do { root = try AnchoredFS.openRoot(home) } catch { throw Failure(message: "\(error)") }
        let (adir, aname) = try wrap { try AnchoredFS.parent(root, archive, create: false) }
        var entries = try parse(try readRegular(adir, aname, limit: maxArchiveBytes))
        guard entries.contains(where: { !$0.isDir }) else { throw Failure(message: "package is empty") }   // R34-01
        try validateLayout(entries)                                                                            // R35-01/03

        var dest = Array(archive.dropLast()) + [baseName], isBundle = false
        // Mọi kiểm tra TRƯỚC khi xoá/ghi bất cứ gì (R34-03/R34-04):
        if let cfg = member(entries, [".config"]) {
            guard cfg.count <= maxSideFile else { throw Failure(message: ".config too large") }
            if isXPP(cfg) {
                guard member(entries, ["Info.lua"]) != nil else { throw Failure(message: "XPP package has no Info.lua") }
                isBundle = true
                dest = Array(archive.dropLast()) + [baseName + ".xpp"]
                guard AnchoredFS.valid(baseName + ".xpp"), (baseName + ".xpp").utf8.count <= 255 else { throw Failure(message: "invalid package name") }
                entries = try debugging(entries, config: cfg)
            }
        }
        let port = member(entries, [".vscode", "launch.json"]).flatMap { $0.count <= maxSideFile ? launchPort($0) : nil }
        let packaged = member(entries, ["main.lua"]) != nil
        let classic = entries.filter { !$0.isDir && !$0.path.contains(where: PathBytes.hidden) }   // byte "." (R39-01)
        if !packaged && !isBundle {
            // gói cổ điển: tệp chép vào thư mục chính rồi thư mục giải nén bị xoá -> tệp nằm TRONG thư mục giải nén (hoặc
            // trùng chính nó) sẽ mất ngay. Gốc vẫn làm vậy; XtouchPR từ chối trước khi đụng tệp nào.
            // So sánh theo foldKey (R35-03/R36-01). Tệp trùng CHÍNH gói (R35-02) -> gói tự ghi đè lên mình (.tep) / tạo lại .tar.
            let fold = foldPath
            let fdest = fold(dest), farchive = fold(archive)
            if let bad = classic.first(where: { $0.path.count >= dest.count && Array(fold($0.path).prefix(dest.count)) == fdest }) {
                throw Failure(message: "package layout conflicts with extraction directory: " + bad.path.joined(separator: "/"))
            }
            if let bad = classic.first(where: { fold($0.path) == farchive }) {
                throw Failure(message: "package would overwrite itself: " + bad.path.joined(separator: "/"))
            }
        }
        try wrap {
            let (pd, pn) = try AnchoredFS.parent(root, dest, create: false)
            // như gốc: xoá thư mục cũ trước khi giải nén. Symlink: xoá CHÍNH liên kết (gốc `rm -rf "<tên>/"` đi theo liên kết
            // và xoá nội dung đích). Tệp thường cùng tên: gốc thất bại (ENOTDIR) — giữ tệp, báo lỗi.
            if let st = try AnchoredFS.statAt(pd, pn) {
                guard AnchoredFS.isDir(st) || AnchoredFS.isLink(st) else {
                    throw Failure(message: "\(pn) exists and is not a directory")
                }
                try AnchoredFS.removeAt(pd, pn)
            }
            try AnchoredFS.makeDirs(root: root, dest)
        }
        let base = try wrap { try AnchoredFS.walk(root, dest[...], create: false) }
        for e in entries {
            try wrap {
                if e.isDir { try AnchoredFS.makeDirs(root: base, e.path) }
                else { try AnchoredFS.writeFile(root: base, e.path, data: e.data, createParents: true) }
            }
        }
        if ext == "tar" { _ = unlinkat(adir.fd, aname, 0) }                     // như gốc: bỏ .tar sau khi giải nén

        if isBundle { return Prepared(main: dest, packageDir: dest, launchPort: port, source: .notFile, bundle: dest) }
        if packaged {
            return Prepared(main: dest + ["main.lua"], packageDir: dest, launchPort: port,
                            source: readMain(base, ["main.lua"], limit: mainLimit))
        }
        // Định dạng cổ điển: chép tệp không ẩn vào thư mục chính (ghi đè), xoá thư mục gói, chạy lua/scripts/main.lua.
        for e in classic {
            try wrap { try AnchoredFS.writeFile(root: root, e.path, data: e.data, createParents: true) }
        }
        try wrap { let (pd, pn) = try AnchoredFS.parent(root, dest, create: false); try AnchoredFS.removeAt(pd, pn) }
        let main = ["lua", "scripts", "main.lua"]
        return Prepared(main: main, packageDir: nil, launchPort: port, source: readMain(root, main, limit: mainLimit))
    }

    /// Tệp chạy theo fd từ `base` (mỗi thành phần O_NOFOLLOW), đọc tối đa `limit + 1` byte. Không có / thư mục cha không
    /// phải thư mục / symlink / không phải tệp thường -> `notFile`; lỗi khác (hết fd, quyền, I/O) -> `unreadable` (R35-05).
    static func readMain(_ base: AnchoredFS.Dir, _ comps: [String], limit: Int) -> MainFile {
        let missing: Set<Int32> = [ENOENT, ENOTDIR, ELOOP, -1]
        do {
            let (d, n) = try AnchoredFS.parent(base, comps, create: false)
            return .data(try readRegular(d, n, limit: limit + 1, truncate: true))
        } catch let e as AnchoredFS.Failure {
            return missing.contains(e.errno) ? .notFile : .unreadable(e.description)
        } catch let e as Failure {
            return missing.contains(e.code) ? .notFile : .unreadable(e.description)
        } catch {
            return .unreadable("\(error)")
        }
    }

    private static func wrap<T>(_ body: () throws -> T) throws -> T {
        do { return try body() } catch let f as Failure { throw f } catch { throw Failure(message: "\(error)") }
    }

    // MARK: - mã chạy

    /// Chuỗi Lua trong ngoặc kép (như `%q`): `\` `"` xuống dòng CR, ký tự điều khiển -> `\ddd`; byte UTF-8 giữ nguyên.
    static func luaQuote(_ s: String) -> String {
        var o: [UInt8] = [0x22]
        for u in s.utf8 {
            switch u {
            case 0x22: o += [0x5C, 0x22]
            case 0x5C: o += [0x5C, 0x5C]
            case 0x0A: o += [0x5C, 0x6E]
            case 0x0D: o += [0x5C, 0x72]
            case 0 ..< 0x20, 0x7F: o += [0x5C, 0x30 + u / 100, 0x30 + (u / 10) % 10, 0x30 + u % 10]
            default: o.append(u)
            }
        }
        o.append(0x22)
        return String(decoding: o, as: UTF8.self)
    }

    /// Mã chạy gói: tiền tố `package.path` (CÙNG dòng 1 — số dòng lỗi/điểm dừng khớp `main.lua`) + mã `main.lua`.
    /// nil = đường dẫn gói chứa `;` hoặc `?` (vỡ mẫu package.path).
    static func code(main source: String, packageDir: String?) -> String? {
        guard let dir = packageDir else { return source }
        guard !dir.contains(";"), !dir.contains("?") else { return nil }
        return "package.path=" + luaQuote(dir + "/?.lua") + "..\";\"..package.path;" + source
    }

    // MARK: - gói gỡ lỗi (.tep/.tar có .config type "xpp")

    /// Như gốc (open-http-router.lua): `_config` = nội dung `.config`, `_DEBUG` = true có sẵn trong Info.lua và mọi `.xui`; tên gói thêm "-debug".
    /// Giữ nguyên số dòng của tệp gốc (phần thêm nằm trên dòng đầu).
    /// `.config` được chép vào từng tệp .xui: kiểm TỔNG dung lượng sau khi chép trước khi dựng (gói 32 MiB có thể phình thành hàng GiB).
    static func debugging(_ entries: [Entry], config: Data, limit: Int = 2 * maxArchiveBytes) throws -> [Entry] {
        let head = Data(("_config=" + lua((try? JSONSerialization.jsonObject(with: config, options: [.fragmentsAllowed])) ?? [String: Any]()) + ";_DEBUG=true;").utf8)
        let copies = entries.reduce(1) { $0 + (!$1.isDir && $1.path.last.map { PathBytes.hasExtension($0, "xui") } == true ? 1 : 0) }
        let open = "local i=(function() ", tail = "\nend)();if type(i)=='table' then if type(i.BundleDisplayName)=='string' then i.BundleDisplayName=i.BundleDisplayName..'-debug' end "
            + "if type(i.BundleName)=='string' then i.BundleName=i.BundleName..'-debug' end end return i\n"
        let size = entries.reduce(open.utf8.count + tail.utf8.count) { $0 + $1.data.count }
        guard size <= limit, copies <= (limit - size) / head.count else { throw Failure(message: "package is too large after adding .config") }
        return entries.map { e in
            guard !e.isDir, let last = e.path.last, e.data.first != 0x1B else { return e }
            let body = e.data.starts(with: [0xEF, 0xBB, 0xBF]) ? e.data.dropFirst(3) : e.data[...]
            if e.path.count == 1, PathBytes.equal(last, "Info.lua") {
                return Entry(path: e.path, isDir: false, data: head + Data(open.utf8) + body + Data(tail.utf8))
            }
            guard PathBytes.hasExtension(last, "xui") else { return e }
            return Entry(path: e.path, isDir: false, data: head + body)
        }
    }

    /// Giá trị JSON -> biểu thức Lua trên MỘT dòng.
    static func lua(_ v: Any, depth: Int = 0) -> String {
        if depth > 64 { return "nil" }
        switch v {
        case let s as String: return luaQuote(s)
        case let a as [Any]: return "{" + a.map { lua($0, depth: depth + 1) }.joined(separator: ",") + "}"
        case let d as [String: Any]: return "{" + d.keys.sorted().map { "[" + lua($0) + "]=" + lua(d[$0]!, depth: depth + 1) }.joined(separator: ",") + "}"
        case let n as NSNumber:
            if String(cString: n.objCType) == "c" { return n.boolValue ? "true" : "false" }
            if let i = Int(exactly: n.doubleValue), i.magnitude < 1 << 53 { return String(i) }
            return n.doubleValue.isFinite ? String(format: "%.17g", n.doubleValue) : "nil"
        default: return "nil"
        }
    }
}
