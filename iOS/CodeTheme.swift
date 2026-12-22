import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Giao diện màu đầy đủ của trình soạn mã (nền, chữ, từ khoá…): bộ có sẵn do XtouchPR tự đặt màu, và tệp `.tmTheme` (định dạng TextMate, plist) người dùng để trong
/// thư mục `themes/`. Bản gốc cũng dùng `.tmTheme`; không chép tệp nào của nó. Thuần Foundation, test: tests/codetheme.
struct CodeTheme: Equatable, Identifiable {
    struct RGBA: Equatable {
        var r, g, b: Double, a = 1.0
        /// "#RGB", "#RRGGBB", "#RRGGBBAA".
        init?(_ text: String) {
            var h = text.trimmingCharacters(in: .whitespaces)
            guard h.hasPrefix("#") else { return nil }
            h.removeFirst()
            if h.count == 3 { h = h.map { "\($0)\($0)" }.joined() }
            guard h.count == 6 || h.count == 8, h.allSatisfy({ $0.isASCII && $0.isHexDigit }), let v = UInt64(h, radix: 16) else { return nil }
            let n = h.count == 8 ? v : v << 8 | 0xFF
            r = Double(n >> 24 & 255) / 255; g = Double(n >> 16 & 255) / 255; b = Double(n >> 8 & 255) / 255; a = Double(n & 255) / 255
        }
        init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
        /// Màu thật khi vẽ trên nền `back`.
        func over(_ back: RGBA) -> RGBA { RGBA(r * a + back.r * (1 - a), g * a + back.g * (1 - a), b * a + back.b * (1 - a)) }
        /// Độ sáng tương đối và độ tương phản theo WCAG 2.
        var luminance: Double {
            func f(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
        }
        func contrast(_ o: RGBA) -> Double { let a = luminance, b = o.luminance; return (max(a, b) + 0.05) / (min(a, b) + 0.05) }
    }

    /// Mã lưu trong cài đặt: tên bộ có sẵn, hoặc "file:<tên tệp>".
    let id: String
    let name: String
    let background, text: RGBA
    let caret, gutter, number, currentNumber, invisible: RGBA
    let keyword, literal, comment, numeric: RGBA
    var dark: Bool { background.luminance < 0.2 }

    init(id: String, name: String, background: RGBA, text: RGBA, caret: RGBA? = nil, invisible: RGBA? = nil, keyword: RGBA? = nil, literal: RGBA? = nil, comment: RGBA? = nil, numeric: RGBA? = nil) {
        func mix(_ t: Double) -> RGBA { RGBA(background.r + (text.r - background.r) * t, background.g + (text.g - background.g) * t, background.b + (text.b - background.b) * t) }
        self.id = id; self.name = name; self.background = background; self.text = text.over(background)
        self.caret = (caret ?? text).over(background); gutter = mix(0.06); number = mix(0.45); currentNumber = self.text
        self.invisible = (invisible ?? mix(0.3)).over(background)
        self.keyword = (keyword ?? text).over(background); self.literal = (literal ?? text).over(background)
        self.comment = (comment ?? mix(0.6)).over(background); self.numeric = (numeric ?? literal ?? text).over(background)
    }

    private static func make(_ id: String, _ name: String, _ c: [String]) -> CodeTheme {
        let v = c.map { RGBA($0)! }
        return CodeTheme(id: id, name: name, background: v[0], text: v[1], caret: v[2], keyword: v[3], literal: v[4], comment: v[5], numeric: v[6])
    }
    /// Nền, chữ, con trỏ, từ khoá, chuỗi, chú thích, số.
    static let builtin: [CodeTheme] = [
        make("dem", "Đêm", ["#10172A", "#DCE4F5", "#7FB4FF", "#8FB8FF", "#8FD9A8", "#8794B5", "#F2B880"]),
        make("than", "Than", ["#1E1E1F", "#E6E6E3", "#FFCC66", "#E59BC9", "#D9C27A", "#98988F", "#86C7D9"]),
        make("rung", "Rừng", ["#12211A", "#D9E8DD", "#9BE3A5", "#85D3B5", "#E2CD86", "#86A392", "#F0A48A"]),
        make("dam", "Tương phản cao", ["#000000", "#FFFFFF", "#FFFF00", "#66CCFF", "#66FF99", "#BDBDBD", "#FFB84D"]),
        make("giay", "Giấy", ["#F7F1E3", "#38302A", "#9A4B1F", "#8A2F5B", "#2F6B3A", "#76695A", "#9A4B1F"]),
        make("sang", "Sáng dịu", ["#FBFCFE", "#263040", "#1B5FC1", "#1B4FB0", "#8A4600", "#61708A", "#96307F"]),
    ]

    // MARK: - .tmTheme

    enum Failure: LocalizedError, Equatable {
        case notTheme
        var errorDescription: String? { tr("Tệp không phải giao diện màu .tmTheme hợp lệ (cần có màu nền và màu chữ).") }
    }

    static let maxBytes = 512 << 10
    /// Phạm vi (scope) của TextMate ứng với từng loại từ, dạng cụ thể nhất trước.
    private static let scopes: [(WritableKeyPath<Found, RGBA?>, [String])] = [
        (\.keyword, ["keyword.control.lua", "storage.type.function"]), (\.literal, ["string.quoted.double.lua"]),
        (\.comment, ["comment.line.double-dash.lua"]), (\.numeric, ["constant.numeric.integer.lua"]),
    ]
    private struct Found { var keyword, literal, comment, numeric: RGBA? }

    static func parse(_ data: Data, id: String, fallback: String) throws -> CodeTheme {
        guard data.count <= maxBytes, let top = (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any],
              let rules = top["settings"] as? [[String: Any]] else { throw Failure.notTheme }
        func color(_ d: [String: Any], _ k: String) -> RGBA? { (d[k] as? String).flatMap { RGBA($0) } }
        // Mục không có `scope` = màu chung.
        guard let base = rules.first(where: { $0["scope"] == nil })?["settings"] as? [String: Any], let back = color(base, "background"), let text = color(base, "foreground") else { throw Failure.notTheme }
        var found = Found()
        for (path, wants) in scopes {
            for want in wants where found[keyPath: path] == nil {
                var best = -1
                for r in rules {
                    guard let scope = r["scope"] as? String, let s = r["settings"] as? [String: Any], let c = color(s, "foreground") else { continue }
                    let score = match(scope, want)
                    if score >= 0, score >= best { best = score; found[keyPath: path] = c }           // cùng độ khớp: mục sau thắng, như TextMate
                }
            }
        }
        let name = (top["name"] as? String).map { String($0.prefix(60)) } ?? ""
        return CodeTheme(id: id, name: name.isEmpty ? fallback : name, background: back.over(RGBA(1, 1, 1)), text: text, caret: color(base, "caret"), invisible: color(base, "invisibles"),
                         keyword: found.keyword, literal: found.literal, comment: found.comment, numeric: found.numeric)
    }

    /// Bộ chọn "a.b, c d.e - f" khớp phạm vi `want`: số đoạn khớp (nhiều = cụ thể hơn), -1 = không. Bộ chọn có tổ tiên ("text.html string") chỉ nhận khi tổ tiên là mã Lua
    /// ("source.lua …", "source …"): tệp đang tô luôn là Lua.
    static func match(_ selector: String, _ want: String) -> Int {
        let target = want.split(separator: ".")
        var best = -1
        for one in selector.split(separator: ",") {
            let include = one.components(separatedBy: " -")[0].split(separator: " ")
            guard let last = include.last, include.dropLast().allSatisfy({ $0 == "source" || $0 == "source.lua" }) else { continue }
            let parts = last.split(separator: ".")
            if parts.count <= target.count, zip(parts, target).allSatisfy(==) { best = max(best, parts.count) }
        }
        return best
    }

    // MARK: - danh sách

    static let folder = "themes"
    /// Các tệp `.tmTheme` đọc được trong `themes/`, theo tên.
    static func files(home: URL) -> [CodeTheme] {
        let dir = home.appendingPathComponent(folder, isDirectory: true)
        return ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).filter { PathBytes.hasExtension($0, "tmTheme") && !PathBytes.hidden($0) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }.prefix(100).compactMap { load("file:" + $0, home: home) }
    }

    /// nil = không có / không đọc được (trình soạn dùng bảng màu cơ bản).
    static func load(_ id: String, home: URL) -> CodeTheme? {
        if let b = builtin.first(where: { $0.id == id }) { return b }
        guard id.hasPrefix("file:") else { return nil }
        let name = String(id.dropFirst(5))
        guard AnchoredFS.valid(name), let root = try? AnchoredFS.openRoot(home), let f = try? AnchoredFS.openRegular(root: root, [folder, name]) else { return nil }
        let h = FileHandle(fileDescriptor: f.fd, closeOnDealloc: true)
        guard let data = try? h.read(upToCount: maxBytes + 1) else { return nil }
        return try? parse(data, id: id, fallback: (name as NSString).deletingPathExtension)
    }

    private static let lock = NSLock()
    private static var cache: [String: (stamp: String, theme: CodeTheme?)] = [:]
    /// Như `load`, có nhớ theo thời điểm sửa + dung lượng + inode của tệp — gọi được trong `body`; thay/sửa/xoá tệp thì đọc lại.
    static func named(_ id: String, home: URL) -> CodeTheme? {
        if id.isEmpty { return nil }
        if let b = builtin.first(where: { $0.id == id }) { return b }
        var stamp = "-", st = stat()
        if lstat(home.appendingPathComponent(folder + "/" + id.dropFirst(5)).path, &st) == 0 {
            #if canImport(Darwin)
            stamp = "\(st.st_ino) \(st.st_size) \(st.st_mtimespec.tv_sec).\(st.st_mtimespec.tv_nsec)"
            #else
            stamp = "\(st.st_ino) \(st.st_size) \(st.st_mtim.tv_sec).\(st.st_mtim.tv_nsec)"
            #endif
        }
        lock.lock(); defer { lock.unlock() }
        if let c = cache[id], c.stamp == stamp { return c.theme }
        let t = load(id, home: home)
        if cache.count > 200 { cache.removeAll() }
        cache[id] = (stamp, t)
        return t
    }
}
