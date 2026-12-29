import Foundation

/// Trang cập nhật (`/upgrade`, `/update` — như upgrade.html/update.html gốc): nhận gói vào Documents/updates, đọc thông tin bên trong, so với
/// bản đang chạy. iOS không cho ứng dụng (kể cả cài qua TrollStore) TỰ cài gói -> bước cài do người dùng làm trong TrollStore/công cụ ký;
/// phản hồi luôn nói rõ điều đó, không báo "đã cập nhật". Thuần Foundation — test trên Linux với backend ZIP thật (tests/updatepackage).
enum UpdatePackage {
    static let folder = "updates"
    static let routes: Set<String> = ["/api/update", "/api/update/package", "/update_deb", "/install_deb"]
    static let extensions: Set<String> = ["tipa", "ipa"]

    /// Mở một tệp ZIP để đọc. App: backend minizip-ng (`moc_host_zip_*`).
    struct Zip {
        var entries: [(name: String, size: Int)]
        var read: (Int) -> Data?
        /// Writes an entry of any size to a file that is open, piece by piece, and gives it the date from the archive. false: damaged, wrong password or no room.
        var save: ((Int, Int32) -> Bool)?
    }

    enum Kind: String { case tipa, ipa, deb, xpa, unknown }

    struct Info: Equatable {
        var kind = Kind.unknown
        var name = "", identifier = "", version = "", build = "", minimumOS = ""
        var size: Int64 = 0
        /// Lý do gói không dùng được cho ứng dụng này; nil = dùng được.
        var problem: String?
        /// -1 cũ hơn, 0 cùng bản, 1 mới hơn bản đang chạy (chỉ khi cùng ứng dụng).
        var order: Int?
    }

    /// Đường dẫn cất gói từ tên tệp người dùng gửi; nil = tên/đuôi không hợp lệ.
    static func storedPath(_ name: String?) -> String? {
        guard let name, !name.utf8.contains(0), let last = PathBytes.split(name.replacingOccurrences(of: "\\", with: "/")).last,
              !PathBytes.hidden(last), last.utf8.count <= 200, AnchoredFS.valid(last),
              extensions.contains(where: { PathBytes.hasExtension(last, $0) }) else { return nil }
        return folder + "/" + last
    }

    /// Tên các gói nhận được, mới nhất trước (cùng giờ: theo tên).
    static func newestFirst(_ urls: [URL]) -> [String] {
        var found: [(name: String, date: Date)] = []
        for u in urls where storedPath(u.lastPathComponent) != nil {
            let date = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
            found.append((u.lastPathComponent, date ?? .distantPast))
        }
        found.sort { a, b in a.date != b.date ? a.date > b.date : a.name < b.name }
        return found.map { $0.name }
    }

    /// An address updates may come from: encrypted, with a name, and without a user name that could be taken for one. nil = none of those.
    static func trusted(_ address: String) -> URL? {
        guard let u = URLComponents(string: address), u.scheme?.lowercased() == "https", u.host?.isEmpty == false, u.user == nil, u.password == nil else { return nil }
        return u.url
    }

    /// So hai chuỗi phiên bản theo nhóm số ("0.3" < "0.3.1" < "0.10").
    static func compare(_ a: String, _ b: String) -> Int {
        func parts(_ s: String) -> [Int] { s.split(whereSeparator: { !$0.isASCII || !$0.isNumber }).map { Int($0) ?? Int.max } }
        let x = parts(a), y = parts(b)
        for i in 0 ..< max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p < q ? -1 : 1 }
        }
        return 0
    }

    /// Số byte cuối tệp cần đọc để kiểm bản ghi kết thúc ZIP (22 byte + chú thích tối đa 65535).
    static let tailLength = 65_557

    /// Tệp ZIP trọn vẹn: có bản ghi kết thúc (PK 05 06) mà phần chú thích của nó kết thúc ĐÚNG cuối tệp. Cần kiểm riêng vì minizip-ng tự
    /// dựng lại mục lục cho tệp bị cắt cụt và vẫn mở được.
    static func isComplete(tail: Data) -> Bool {
        let b = [UInt8](tail.suffix(tailLength))
        guard b.count >= 22 else { return false }
        for i in stride(from: b.count - 22, through: 0, by: -1) where b[i] == 0x50 && b[i + 1] == 0x4B && b[i + 2] == 5 && b[i + 3] == 6 {
            if i + 22 + Int(b[i + 20]) + Int(b[i + 21]) << 8 == b.count { return true }
        }
        return false
    }

    /// `head`/`tail`: vài byte đầu và `tailLength` byte cuối tệp. `open`: mở ZIP; nil = không phải ZIP đọc được.
    static func inspect(name: String, size: Int64, head: Data, tail: Data, currentIdentifier: String, currentVersion: String, currentBuild: String,
                        system: String = "", open: () -> Zip?) -> Info {
        var info = Info()
        info.size = size
        if head.starts(with: Data("!<arch>\n".utf8)) {
            info.kind = .deb
            info.problem = tr("Gói .deb chỉ cài được trên máy jailbreak; XtouchPR dùng .tipa/.ipa.")
            return info
        }
        guard head.starts(with: Data([0x50, 0x4B])), isComplete(tail: tail), let zip = open() else { info.problem = tr("Không phải gói ứng dụng hợp lệ (tệp hỏng hoặc tải thiếu)."); return info }
        // Payload/<tên>.app/Info.plist — đúng một ứng dụng
        let plists = zip.entries.enumerated().filter { _, e in
            let p = PathBytes.split(e.name)
            return p.count == 3 && p[0] == "Payload" && PathBytes.hasExtension(p[1], "app") && p[2] == "Info.plist"
        }
        if plists.isEmpty {
            info.kind = zip.entries.contains { let p = PathBytes.split($0.name); return p.count >= 2 && p[0] == "Payload" && PathBytes.hasExtension(p[1], "xpp") } ? .xpa : .unknown
            info.problem = info.kind == .xpa ? tr("Đây là gói script XPA, không phải bản cập nhật ứng dụng.") : tr("Không thấy ứng dụng trong gói.")
            return info
        }
        info.kind = PathBytes.hasExtension(name, "tipa") ? .tipa : .ipa
        guard plists.count == 1, let first = plists.first else { info.problem = tr("Gói chứa nhiều ứng dụng."); return info }
        guard first.element.size <= 1024 * 1024, let data = zip.read(first.offset),
              let plist = (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any] else {
            info.problem = tr("Không đọc được Info.plist trong gói."); return info
        }
        func text(_ k: String) -> String { String(((plist[k] as? String) ?? "").prefix(200)) }
        info.name = text("CFBundleDisplayName").isEmpty ? text("CFBundleName") : text("CFBundleDisplayName")
        info.identifier = text("CFBundleIdentifier")
        info.version = text("CFBundleShortVersionString")
        info.build = text("CFBundleVersion")
        info.minimumOS = text("MinimumOSVersion")
        let app = PathBytes.split(first.element.name)[1], exe = text("CFBundleExecutable")
        guard !exe.isEmpty, zip.entries.contains(where: { PathBytes.equal($0.name, "Payload/\(app)/\(exe)") }) else {
            info.problem = tr("Gói thiếu tệp chạy của ứng dụng."); return info
        }
        guard info.identifier == currentIdentifier else {
            info.problem = String(format: tr("Gói là ứng dụng khác (%@)."), info.identifier); return info
        }
        if !info.minimumOS.isEmpty, !system.isEmpty, compare(info.minimumOS, system) > 0 {
            info.problem = String(format: tr("Gói cần iOS %@ trở lên, máy đang chạy iOS %@."), info.minimumOS, system); return info
        }
        let v = compare(info.version, currentVersion)
        info.order = v != 0 ? v : compare(info.build, currentBuild)
        return info
    }

    static func json(_ i: Info, file: String) -> [String: Any] {
        ["file": file, "kind": i.kind.rawValue, "name": i.name, "identifier": i.identifier, "version": i.version, "build": i.build, "minimumOS": i.minimumOS,
         "size": i.size, "problem": i.problem ?? "", "order": i.order.map { $0 as Any } ?? NSNull()]
    }

    /// Hướng dẫn cài sau khi gói đã nằm trên máy (hiện trong trang và trong phản hồi).
    static var guide: String { tr("Trên thiết bị: mở Tệp → updates → giữ vào gói → Chia sẻ → TrollStore (hoặc cài lại bằng công cụ ký đã dùng). iOS không cho XtouchPR tự cài gói.") }
}

#if os(iOS)
extension UpdatePackage {
    /// Mở ZIP bằng backend minizip-ng của ứng dụng.
    static func openZip(_ path: String) -> Zip? { ZipReader.open(path) }
}
#endif

/// Đọc ZIP qua `moc_host_zip_*` (iOS/ZipBackend.c). Dùng chung app và test Linux.
enum ZipReader {
    private final class Box {
        let h: UnsafeMutableRawPointer
        init(_ h: UnsafeMutableRawPointer) { self.h = h }
        deinit { moc_host_zip_close(h, 1) }
    }

    static func open(_ path: String, password: String? = nil) -> UpdatePackage.Zip? {
        var raw: UnsafeMutableRawPointer?
        guard moc_host_zip_open2(path, 8 /* RDONLY */, password, 0, &raw) == 0, let raw else { return nil }
        return wrap(raw)
    }
    /// Đọc từ fd đã mở; fd được đóng khi Zip bị bỏ (kể cả khi lỗi).
    /// legacyNames: tên không phải UTF-8 (ZIP tạo trên Windows cũ) đọc theo GB18030 rồi CP437; mặc định coi là không đọc được.
    static func open(fd: Int32, password: String? = nil, legacyNames: Bool = false) -> UpdatePackage.Zip? {
        var raw: UnsafeMutableRawPointer?
        guard moc_host_zip_open_fd(fd, 0, password, 0, &raw) == 0, let raw else { return nil }
        return wrap(raw, legacyNames)
    }

    static func name(_ bytes: [UInt8], legacy: Bool) -> String? {
        if let s = String(validatingUTF8: bytes.map { CChar(bitPattern: $0) } + [0]) { return s }
        guard legacy else { return nil }
        for cf: UInt in [0x0632 /* GB18030 */, 0x0400 /* DOS Latin US (CP437) */] {
            if let s = String(data: Data(bytes), encoding: String.Encoding(rawValue: 0x8000_0000 | cf)), !s.isEmpty, !s.contains("\u{FFFD}") { return s }
        }
        return nil
    }

    private static func wrap(_ raw: UnsafeMutableRawPointer, _ legacy: Bool = false) -> UpdatePackage.Zip? {
        let box = Box(raw)
        var n: Int32 = 0
        guard moc_host_zip_count(raw, &n) == 0, n >= 0 else { return nil }
        var list: [(name: String, size: Int)] = []
        var buf = [CChar](repeating: 0, count: 4096)
        for i in 0 ..< n {
            var size = 0
            // Tên quá dài hoặc có NUL: giữ chỗ bằng chuỗi rỗng (chỉ số phải khớp). Nơi giải nén coi tên rỗng là lỗi, không bỏ qua.
            let ok = moc_host_zip_entry_name(raw, i, &buf, buf.count) == 0 && moc_host_zip_entry_size(raw, i, &size) == 0
            let text = ok ? name(buf.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, legacy: legacy) : nil
            list.append(text.map { ($0, size) } ?? ("", 0))
        }
        return UpdatePackage.Zip(entries: list, read: { i in
            var out: UnsafeMutablePointer<UInt8>?, len = 0
            guard moc_host_zip_read(box.h, Int32(i), &out, &len) == 0, let out else { return nil }
            defer { free(out) }
            return Data(bytes: out, count: len)
        }, save: { i, fd in
            var item = MocZipItem()
            guard moc_host_zip_item(box.h, Int32(i), &item) == 0, moc_host_zip_item_open(box.h) == 0 else { return false }
            var piece = [UInt8](repeating: 0, count: 256 * 1024), good = true, left = item.size      // an entry never gives more than the archive says
            while good {
                let n = moc_host_zip_item_read(box.h, &piece, Int32(piece.count))
                if n <= 0 { good = n == 0; break }
                left -= numericCast(n)
                if left < 0 { good = false; break }
                var done = 0
                while done < Int(n) {
                    let w = piece.withUnsafeBytes { Foundation.write(fd, $0.baseAddress! + done, Int(n) - done) }
                    if w < 0 && errno == EINTR { continue }
                    if w <= 0 { good = false; break }
                    done += w
                }
            }
            if moc_host_zip_item_close(box.h) != 0 { good = false }
            if good && item.mtime > 0 { let t = timeval(tv_sec: numericCast(item.mtime), tv_usec: 0); _ = futimes(fd, [t, t]) }
            return good
        })
    }
}
