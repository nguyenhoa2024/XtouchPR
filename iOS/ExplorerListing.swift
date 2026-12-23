import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Một mục trong thư mục đang xem. Mọi thứ cần để vẽ hàng được tính sẵn lúc đọc thư mục (ngoài main): hàng không chạm hệ tệp khi cuộn.
struct Entry: Identifiable, Equatable {
    let id: URL
    let name: String
    /// Mục nào trên đĩa (không theo liên kết): thao tác xoá/đổi tên/chuyển kiểm lại trước khi làm.
    let file: FileOps.FileID
    /// Trạng thái đích nếu mục là liên kết tượng trưng; nil = tệp/thư mục thường.
    let link: FileOps.LinkState?
    let folder: Bool
    let size: Int?
    let created: Date?
    let modified: Date?
    /// Mục thật để mở: liên kết -> đích trong Documents; nil = liên kết hỏng hoặc trỏ ra ngoài (không mở).
    let target: URL?
    /// Thành phần tương đối Documents của `target`; nil khi không mở được hoặc nằm ngoài.
    let place: [String]?

    /// `place` dạng chữ — cùng dạng với script đã chọn (AutomationHost.selectScript lưu đường dẫn đã phân giải liên kết).
    var path: String? { place.map { $0.joined(separator: "/") } }
    /// Gói script XPP: thư mục `.xpp`, hiện như một mục (chạm = cấu hình/chạy).
    var package: Bool { folder && target != nil && PathBytes.hasExtension(name, "xpp") }
    /// Là script (hoặc gói) đang được chọn để chạy — kể cả khi chọn qua liên kết.
    func isSelected(_ script: String) -> Bool { !script.isEmpty && (!folder || package) && path == script }
}

/// Đọc, sắp xếp và lọc nội dung thư mục cho trình quản lý tệp. Thuần Foundation, gọi NGOÀI main; mọi bước dừng sớm khi tác vụ bị huỷ. Test: tests/explorerlisting.
enum ExplorerListing {
    struct Snapshot: Equatable {
        /// Thành phần tương đối Documents của thư mục; [".."] khi nó không còn nằm trong Documents.
        let dir: [String]
        let entries: [Entry]
        /// Số mục có tên nhưng không đọc được thông tin (danh sách thiếu chúng).
        let unreadable: Int
    }

    /// Thành phần tương đối `root` của một thư mục; nil = ngoài `root`.
    static func comps(_ url: URL, root: URL) -> [String]? {
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return path == base ? [] : PathBytes.inside(path, base).map { PathBytes.split($0) }
    }

    /// Duyệt từng mục bằng một lần fstatat mỗi mục (URLResourceValues chậm gấp nhiều lần với thư mục hàng nghìn mục). Trả số mục không đọc được thông tin;
    /// mục vừa bị xoá giữa lúc liệt kê và lúc đọc thì bỏ qua, không phải lỗi.
    private static func each(_ directory: URL, _ body: (String, stat) -> Void) throws -> Int {
        var unreadable = 0
        do {
            let d = try AnchoredFS.openRoot(directory)
            for (i, name) in try AnchoredFS.entries(d).enumerated() {
                if i & 63 == 0 { try Task.checkCancellation() }
                do { if let st = try AnchoredFS.statAt(d, name) { body(name, st) } } catch { unreadable += 1 }
            }
        } catch let e as AnchoredFS.Failure { throw FileOps.Failure.system(tr("Không đọc được thư mục") + ": " + String(cString: strerror(e.errno))) }
        try Task.checkCancellation()
        return unreadable
    }

    private static func date(_ t: timespec) -> Date { Date(timeIntervalSince1970: Double(t.tv_sec) + Double(t.tv_nsec) / 1e9) }
    private static func dates(_ st: stat) -> (created: Date?, modified: Date?) {
        #if canImport(Darwin)
        return (date(st.st_birthtimespec), date(st.st_mtimespec))
        #else
        return (nil, date(st.st_mtim))
        #endif
    }

    /// Như bản gốc: hiện MỌI thư mục + tệp thường + liên kết tượng trưng. Liên kết chỉ MỞ được khi đích có thật và nằm trong Documents (FileOps.resolve).
    static func load(root: URL, directory: URL) throws -> Snapshot {
        let dir = comps(directory, root: root) ?? [".."]
        var out: [Entry] = []
        let unreadable = try each(directory) { name, st in
            guard AnchoredFS.isDir(st) || AnchoredFS.isReg(st) || AnchoredFS.isLink(st) else { return }
            var folder = AnchoredFS.isDir(st), link: FileOps.LinkState?
            let url = directory.appendingPathComponent(name, isDirectory: folder), when = dates(st)
            var target: URL? = url, place: [String]? = dir == [".."] ? nil : dir + [name]
            if AnchoredFS.isLink(st) {
                link = FileOps.resolve(root: root, dir + [name])
                folder = false; target = nil; place = nil
                if case .inside(let rel, let isDir)? = link {
                    folder = isDir; place = rel
                    target = rel.isEmpty ? root : root.appendingPathComponent(rel.joined(separator: "/"), isDirectory: isDir)
                }
            }
            out.append(Entry(id: url, name: name, file: .init(st), link: link, folder: folder, size: folder ? nil : Int(st.st_size), created: when.created,
                             modified: when.modified, target: target, place: place))
        }
        return Snapshot(dir: dir, entries: out, unreadable: unreadable)
    }

    /// `field`: chỉ số của Sample.fields (0 ngày tạo, 1 ngày thay đổi, 2 tên, 3 loại, 4 kích thước).
    struct Order: Equatable { var field: Int, descending: Bool }

    /// Cùng ngày/kích thước/loại thì xếp theo tên: thứ tự luôn xác định, các hàng không nhảy chỗ mỗi lần tải lại.
    static func sorted(_ list: [Entry], _ order: Order) throws -> [Entry] {
        var steps = 0
        func byName(_ a: Entry, _ b: Entry) -> Bool {
            let r = a.name.localizedStandardCompare(b.name)
            return r == .orderedSame ? a.name.utf8.lexicographicallyPrecedes(b.name.utf8) : r == .orderedAscending
        }
        func before(_ x: Entry, _ y: Entry) -> Bool {
            let a = order.descending ? y : x, b = order.descending ? x : y
            switch order.field {
            case 0: let p = a.created ?? .distantPast, q = b.created ?? .distantPast; if p != q { return p < q }
            case 1: let p = a.modified ?? .distantPast, q = b.modified ?? .distantPast; if p != q { return p < q }
            case 3:                                             // folders, then files by extension
                if a.folder != b.folder { return a.folder }
                if !a.folder { let r = (a.name as NSString).pathExtension.caseInsensitiveCompare((b.name as NSString).pathExtension); if r != .orderedSame { return r == .orderedAscending } }
            case 4: let p = a.size ?? 0, q = b.size ?? 0; if p != q { return p < q }
            default: return byName(a, b)
            }
            return byName(x, y)
        }
        // Xếp chỉ số thay vì xếp cả mục: mỗi lần đổi chỗ không phải giữ/nhả nhiều chuỗi và URL.
        let places = try list.indices.sorted {
            steps += 1
            if steps & 1023 == 0 { try Task.checkCancellation() }
            return before(list[$0], list[$1])
        }
        return places.map { list[$0] }
    }

    struct Shown: Equatable {
        var entries: [Entry] = []
        var ids = Set<URL>()
        var files: [URL: FileOps.FileID] = [:]
        /// Các thư mục mở được, tối đa `maxFolders` — nơi thả ở thanh đường dẫn khi chọn nhiều.
        var folders: [Entry] = []
        var moreFolders = 0
    }
    static let maxFolders = 40

    /// Lọc danh sách ĐÃ sắp xếp (giữ thứ tự) — gõ chữ tìm không phải sắp xếp lại.
    static func shown(_ sorted: [Entry], hideDots: Bool, query: String) throws -> Shown {
        var out = Shown()
        for (i, e) in sorted.enumerated() {
            if i & 255 == 0 { try Task.checkCancellation() }
            guard !hideDots || !PathBytes.hidden(e.name), query.isEmpty || e.name.localizedCaseInsensitiveContains(query) else { continue }
            out.entries.append(e)
            out.ids.insert(e.id); out.files[e.id] = e.file
            if e.folder && e.target != nil { if out.folders.count < maxFolders { out.folders.append(e) } else { out.moreFolders += 1 } }
        }
        return out
    }

    /// What the screen asks for.
    struct Display: Equatable { var order: Order, hideDots: Bool, query: String }
    /// A folder read, sorted and filtered: everything a screen needs for one single update.
    struct Arranged { let snapshot: Snapshot, display: Display, sorted: [Entry], shown: Shown }
    static func arranged(_ s: Snapshot, _ d: Display) throws -> Arranged {
        let list = try sorted(s.entries, d.order)
        return Arranged(snapshot: s, display: d, sorted: list, shown: try shown(list, hideDots: d.hideDots, query: d.query))
    }

    struct Folders: Equatable { let urls: [URL], unreadable: Int }

    /// Thư mục con thật (không phải liên kết) để chọn làm đích.
    static func folders(in directory: URL) throws -> Folders {
        var names: [String] = [], steps = 0
        let unreadable = try each(directory) { name, st in if AnchoredFS.isDir(st) { names.append(name) } }
        try names.sort {
            steps += 1
            if steps & 1023 == 0 { try Task.checkCancellation() }
            return $0.localizedStandardCompare($1) == .orderedAscending
        }
        return Folders(urls: names.map { directory.appendingPathComponent($0, isDirectory: true) }, unreadable: unreadable)
    }

    /// `path` là một trong các thư mục `folders` hoặc nằm trong nó (so theo từng thành phần).
    static func within(_ path: String, _ folders: Set<String>) -> Bool {
        guard !folders.isEmpty else { return false }
        var at = ""
        for c in PathBytes.split(path) { at += "/" + c; if folders.contains(at) { return true } }
        return false
    }
}
