import Foundation

/// Gói script XPP: thư mục `<tên>.xpp` + `Info.lua`; `.xpa` = ZIP chứa `Payload/<tên>.xpp`. Tự viết theo tài liệu công khai
/// https://xxtouch.app/docs/XPP/ (đọc 2026-12-22); đối chiếu + chỗ tài liệu không nói rõ: docs/XPP-XUI-SPEC.md. Foundation thuần, test: tests/xui.
struct XppInfo: Equatable {
    struct Size: Equatable { let width: Int, height: Int }
    let raw: [String: XuiValue]
    let sizes: [Size]
    let types: [String]

    init(json: Data) throws {
        guard let d = try JSONDecoder().decode(XuiValue.self, from: json).dict else { throw XppPackage.Failure(message: tr("Info.lua của gói hỏng")) }
        raw = d
        sizes = (d["SupportedResolutions"]?.array ?? []).compactMap { v in
            guard let w = v.dict?["width"]?.int, let h = v.dict?["height"]?.int else { return nil }
            return Size(width: w, height: h)
        }
        types = (d["SupportedDeviceTypes"]?.array ?? []).compactMap(\.string)
    }
    func text(_ k: String) -> String { raw[k]?.text ?? "" }
    var identifier: String { text("BundleIdentifier") }
    var version: String { text("BundleVersion") }
    var name: String { let d = text("BundleDisplayName"); return d.isEmpty ? text("BundleName") : d }
    var executable: String { text("Executable") }
    var interface: String { text("MainInterfaceFile") }
    /// Thông tin tác giả (PackageControl) để hiện trong chi tiết gói, theo thứ tự tài liệu.
    var about: [(key: String, value: String)] {
        let d = raw["PackageControl"]?.dict ?? [:]
        return ["AuthorName", "AuthorEmail", "Homepage", "Description", "Category", "Tags", "Copyright"].compactMap { k in
            guard let v = d[k]?.text, !v.isEmpty else { return nil }
            return (k, v)
        }
    }
}

enum XppPackage {
    struct Failure: LocalizedError, Equatable { let message: String; var errorDescription: String? { message } }

    /// Môi trường máy để so yêu cầu của gói.
    struct Host {
        var system: String, type: String, size: XppInfo.Size
        /// Đúng các giá trị script đọc bằng sys.version()/device.type()/screen.size().
        static var current: Host {
            func text(_ k: String) -> String {
                var b = [CChar](repeating: 0, count: 128)
                return moc_host_device_str(k, &b, b.count) == 0 ? String(cString: b) : ""
            }
            var w = 0.0, h = 0.0
            _ = moc_host_screen_size(&w, &h)
            return Host(system: text("system_version"), type: text("type"), size: .init(width: Int(w), height: Int(h)))
        }
    }

    static func isBundle(_ url: URL) -> Bool {
        var dir: ObjCBool = false
        return PathBytes.hasExtension(url.lastPathComponent, "xpp") && FileManager.default.fileExists(atPath: url.path, isDirectory: &dir) && dir.boolValue
    }

    /// Gói `.xpp` gần nhất chứa tệp `url` (trong `root`): script chạy riêng lẻ từ bên trong gói vẫn có `xpp.bundle_path()` và thư mục làm việc là gói. nil = không nằm trong gói.
    static func owner(of url: URL, root: URL) -> URL? {
        guard let rel = PathBytes.inside(url.standardizedFileURL.path, root.standardizedFileURL.path) else { return nil }
        var parts = PathBytes.split(rel)
        while parts.count > 1 {
            parts.removeLast()
            guard let last = parts.last, PathBytes.hasExtension(last, "xpp") else { continue }
            let dir = root.appendingPathComponent(parts.joined(separator: "/"), isDirectory: true)
            if isBundle(dir), FileManager.default.fileExists(atPath: dir.appendingPathComponent("Info.lua").path) { return dir }
        }
        return nil
    }

    static func info(_ bundle: URL) throws -> XppInfo {
        var err = [CChar](repeating: 0, count: 1024)
        guard let p = moc_xpp_info(bundle.path, &err, err.count) else { throw Failure(message: String(cString: err)) }
        defer { free(p) }
        return try XppInfo(json: Data(bytes: p, count: strlen(p)))
    }

    static func document(_ bundle: URL, _ file: String, home: URL, languages: [String]) throws -> XuiDocument {
        var err = [CChar](repeating: 0, count: 1024)
        guard let p = moc_xui_document(bundle.path, file, home.path, languages.joined(separator: ","), &err, err.count) else { throw Failure(message: String(cString: err)) }
        defer { free(p) }
        return try XuiDocument(json: Data(bytes: p, count: strlen(p)))
    }

    /// Đường dẫn trong gói -> URL tệp thường nằm trong gói (sau khi theo liên kết); nil = không có / ra ngoài gói.
    /// Same lookup as `resource` in xui.lua: the shared copy first, then `<language>.lproj/` in the device's order.
    static func file(_ bundle: URL, _ rel: String, languages: [String] = Array(Locale.preferredLanguages.prefix(8))) -> URL? {
        if let u = plain(bundle, rel) { return u }
        var tried = Set<String>()
        for l in languages {
            var parts = l.split(separator: "-").map(String.init), forms = [l, l.replacingOccurrences(of: "-", with: "_")]
            while parts.count > 1 { parts.removeLast(); forms.append(parts.joined(separator: "-")) }
            for f in forms where tried.insert(f).inserted { if let u = plain(bundle, f + ".lproj/" + rel) { return u } }
        }
        for f in ["en", "Base"] where tried.insert(f).inserted { if let u = plain(bundle, f + ".lproj/" + rel) { return u } }
        return nil
    }
    private static func plain(_ bundle: URL, _ rel: String) -> URL? {
        let comps = PathBytes.split(rel).filter { !PathBytes.equal($0, ".") }
        guard !comps.isEmpty, !PathBytes.hasPrefix(rel, "/"), !rel.utf8.contains(0), !comps.contains(where: { PathBytes.equal($0, "..") }) else { return nil }
        let base = bundle.resolvingSymlinksInPath().path
        let url = URL(fileURLWithPath: base + "/" + comps.joined(separator: "/")).resolvingSymlinksInPath()
        var dir: ObjCBool = false
        guard PathBytes.inside(url.path, base) != nil, FileManager.default.fileExists(atPath: url.path, isDirectory: &dir), !dir.boolValue else { return nil }
        return url
    }

    /// Tệp chạy của gói. `.xxt` là mã đã mã hoá -> báo rõ không hỗ trợ.
    static func executable(_ bundle: URL, _ info: XppInfo) throws -> URL {
        guard !info.executable.isEmpty else { throw Failure(message: tr("Gói không có script để chạy (thiếu Executable).")) }
        guard PathBytes.hasExtension(info.executable, "lua") else {
            throw Failure(message: String(format: tr("Không chạy được %@: chỉ hỗ trợ mã nguồn .lua, không hỗ trợ .xxt đã mã hoá."), info.executable))
        }
        guard let url = file(bundle, info.executable) else { throw Failure(message: String(format: tr("Gói thiếu tệp %@."), info.executable)) }
        return url
    }

    /// So phiên bản như `string.compare_version`: đoạn số, thiếu = 0.
    static func compare(_ a: String, _ b: String) -> Int { UpdatePackage.compare(a, b) }

    /// Yêu cầu không đạt; rỗng = chạy được. Kích thước so cả hai chiều (máy có thể đang xoay).
    static func unmet(_ i: XppInfo, _ h: Host) -> [String] {
        var out: [String] = []
        let lo = i.text("MinimumSystemVersion"), hi = i.text("MaximumSystemVersion"), app = i.text("MinimumXXTVersion")
        if (!lo.isEmpty && compare(h.system, lo) < 0) || (!hi.isEmpty && compare(h.system, hi) > 0) {
            out.append(String(format: tr("Gói cần iOS %@, máy này là iOS %@."), (lo.isEmpty ? "" : lo) + "–" + hi, h.system))
        }
        if !app.isEmpty, compare(compatVersion, app) < 0 { out.append(String(format: tr("Gói cần XXTouch %@ trở lên; XtouchPR tương thích mức %@."), app, compatVersion)) }
        if !i.types.isEmpty, !i.types.contains(where: { matches($0, h.type) }) { out.append(String(format: tr("Gói không hỗ trợ loại máy %@."), h.type)) }
        if !i.sizes.isEmpty, !i.sizes.contains(where: { $0 == h.size || ($0.width == h.size.height && $0.height == h.size.width) }) {
            out.append(String(format: tr("Gói không hỗ trợ kích thước màn hình %d × %d."), h.size.width, h.size.height))
        }
        return out
    }
    /// Mức API XXTouch mà XtouchPR nhắm tới — `MinimumXXTVersion` nói về phiên bản XXTouch, không phải phiên bản của ứng dụng này.
    static let compatVersion = "1.3.8"
    /// "iPhone14,2" khớp chính nó; "iPhone"/"iPad" (họ máy) khớp mọi máy cùng họ — tài liệu chỉ nói so với `device.type()` (dạng họ máy: UNVERIFIED).
    private static func matches(_ want: String, _ have: String) -> Bool {
        let w = want.lowercased(), h = have.lowercased()
        guard h.hasPrefix(w) else { return false }
        return h.count == w.count || (!w.isEmpty && !w.contains(",") && w.last?.isNumber == false && h.dropFirst(w.count).first?.isNumber == true)
    }

    // MARK: - .xpa

    static let maxEntry = 128 << 20, maxTotal = 1 << 30

    /// Tên các gói `Payload/<tên>.xpp` trong ZIP.
    static func packages(_ zip: UpdatePackage.Zip) -> [String] {
        var out: [String] = [], seen = Set<[UInt8]>()             // by bytes, as PathBytes.equal; an archive can hold tens of thousands
        for e in zip.entries {
            let p = PathBytes.split(e.name)
            if p.count >= 2, PathBytes.equal(p[0], "Payload"), PathBytes.hasExtension(p[1], "xpp"), !PathBytes.hidden(p[1]), seen.insert(Array(p[1].utf8)).inserted { out.append(p[1]) }
        }
        return out
    }

    /// Trùng tên gói đang có: báo lỗi, thay hết, hoặc chỉ thay các gói người dùng đã đồng ý.
    enum Clash: Equatable { case fail, replace, only([Existing]) }
    /// Gói đang có ở đích, kèm danh tính trên đĩa: đồng ý thay gói A không phải là đồng ý thay thứ khác vừa được đặt vào tên A.
    struct Existing: Equatable { let name: String, file: FileOps.FileID }
    /// Cài các gói trong `.xpa` vào thư mục `dir` (thành phần tương đối `root`). Dựng trong thư mục tạm cạnh đích, kiểm `Info.lua`, rồi đổi tên — hỏng giữa
    /// chừng không để lại gói dở và không mất gói cũ; nhiều gói thì được cả hoặc không gói nào. `fault`: chèn lỗi trong test. Trùng tên ngoài phạm vi `clash` cho phép -> lỗi `Exists` nêu MỌI gói trùng. Trả tên các gói đã cài.
    static func install(_ zip: UpdatePackage.Zip, root: URL, into dir: [String], clash: Clash, room: Int64? = nil, fault: ((String) throws -> Void)? = nil) throws -> [String] {
        guard !zip.entries.contains(where: { $0.name.isEmpty }) else { throw Failure(message: tr("Gói chứa tên tệp không đọc được.")) }
        let names = packages(zip), known = Set(names.map { Array($0.utf8) })
        guard !names.isEmpty else { throw Failure(message: tr("Không thấy gói .xpp trong tệp .xpa.")) }
        let base = try AnchoredFS.openRoot(root)
        if clash != .replace {
            var agreed: [Existing] = []
            if case .only(let list) = clash { agreed = list }
            let hits = try names.compactMap { n in try AnchoredFS.lstat(base, dir + [n]).map { Existing(name: n, file: .init($0)) } }
            if hits.contains(where: { h in !agreed.contains { PathBytes.equal($0.name, h.name) && $0.file == h.file } }) { throw Exists(found: hits) }
        }
        let stage = ".xpa-" + UUID().uuidString
        // Ba ngăn riêng: tên gói trong tệp .xpa (vd. "new-A.xpp") không bao giờ trùng chỗ cất bản cũ / bản phải rút lại.
        let incoming = dir + [stage, "in"], backup = dir + [stage, "old"], undone = dir + [stage, "undo"]
        for d in [incoming, backup, undone] { try AnchoredFS.makeDirs(root: base, d) }
        var keep = false                      // không trả lại được bản cũ -> giữ thư mục tạm để người dùng lấy lại
        defer { if !keep, let (pd, pn) = try? AnchoredFS.parent(base, dir + [stage], create: false) { try? AnchoredFS.removeAt(pd, pn) } }
        // Kiểm toàn bộ tên trước khi ghi (đường dẫn xấu, trùng khác hoa/thường, tệp đè thư mục).
        var layout: [ScriptPackage.Entry] = [], indexes: [Int] = [], total = 0
        for (i, e) in zip.entries.enumerated() {
            let head = PathBytes.split(e.name)
            guard head.count >= 2, PathBytes.equal(head[0], "Payload"), known.contains(Array(head[1].utf8)) else { continue }
            let p: [String]
            do { p = Array(try ScriptPackage.components(e.name).dropFirst()) } catch { throw Failure(message: "\(error)") }
            if let last = p.last, PathBytes.equal(last, ".DS_Store") || PathBytes.hasPrefix(last, "._") { continue }
            guard e.size >= 0, e.size <= maxEntry, total <= maxTotal - e.size else { throw Failure(message: tr("Gói quá lớn")) }
            total += e.size
            layout.append(ScriptPackage.Entry(path: p, isDir: PathBytes.hasSuffix(e.name, "/"), data: Data())); indexes.append(i)
        }
        do { try ScriptPackage.validateLayout(layout.map { ScriptPackage.Entry(path: ["x"] + $0.path, isDir: $0.isDir, data: $0.data) }) } catch { throw Failure(message: "\(error)") }
        if let free = room ?? AnchoredFS.room(base), Int64(total) > free { throw Failure(message: tr("Không đủ chỗ trống để giải nén.")) }
        for (e, i) in zip2(layout, indexes) {
            if e.isDir { try AnchoredFS.makeDirs(root: base, incoming + e.path); continue }
            guard let data = zip.read(i), data.count <= maxEntry else { throw Failure(message: String(format: tr("Không đọc được %@ trong gói."), e.path.joined(separator: "/"))) }
            try AnchoredFS.writeFile(root: base, incoming + e.path, data: data, createParents: true)
        }
        let folder = root.appendingPathComponent(incoming.joined(separator: "/"), isDirectory: true)
        for n in names { _ = try info(folder.appendingPathComponent(n, isDirectory: true)) }        // Info.lua phải đọc được
        // Tất cả hoặc không gì cả: lỗi ở gói nào cũng trả lại mọi gói đã đổi, theo thứ tự ngược.
        var done: [(name: String, old: Bool)] = []
        do {
            for n in names {
                let old = try AnchoredFS.exists(base, dir + [n])
                if old { try AnchoredFS.move(root: base, from: dir + [n], to: backup + [n]) }
                done.append((n, old))
                try fault?(n)
                try AnchoredFS.move(root: base, from: incoming + [n], to: dir + [n])
            }
        } catch {
            for d in done.reversed() {
                do {
                    if try AnchoredFS.exists(base, dir + [d.name]) { try AnchoredFS.move(root: base, from: dir + [d.name], to: undone + [d.name]) }
                    if d.old { try AnchoredFS.move(root: base, from: backup + [d.name], to: dir + [d.name]) }
                } catch { keep = true }
            }
            if keep {
                var saved = "XPA " + stage.suffix(8)                  // tên nhìn thấy được; không đổi tên được thì báo đúng tên đang có
                if (try? AnchoredFS.move(root: base, from: dir + [stage], to: dir + [saved])) == nil { saved = stage }
                throw Failure(message: String(format: tr("Cài gói thất bại và không trả lại được bản cũ; bản cũ nằm trong thư mục “%@”."), saved))
            }
            throw error
        }
        return names
    }
    struct Exists: LocalizedError { let found: [Existing]; var names: [String] { found.map(\.name) }; var errorDescription: String? { String(format: tr("Đã có gói %@."), names.joined(separator: ", ")) } }
    private static func zip2<A, B>(_ a: [A], _ b: [B]) -> Zip2Sequence<[A], [B]> { Swift.zip(a, b) }
}
