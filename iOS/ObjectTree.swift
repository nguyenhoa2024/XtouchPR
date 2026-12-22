import Foundation

/// Cây giá trị của plist (XML/nhị phân) hoặc JSON cho trình xem đối tượng (tương ứng Array/Dictionary Object Viewer của bản gốc). Chỉ đọc.
/// Thuần Foundation, test: tests/objecttree.
struct ObjectTree: Identifiable, Equatable {
    enum Kind: String { case dictionary, array, string, number, bool, date, data, null }
    let id: Int
    /// Khoá (trong từ điển) hoặc "[i]" (trong mảng, từ 0).
    let key: String
    let kind: Kind
    /// Nội dung đầy đủ để hiện/sao chép; rỗng với từ điển và mảng.
    let text: String
    let children: [ObjectTree]
    var isContainer: Bool { kind == .dictionary || kind == .array }

    static let maxBytes = 32 << 20, maxNodes = 200_000, maxDepth = 256, maxHex = 4096

    enum Failure: LocalizedError, Equatable {
        case notObject, tooLarge
        var errorDescription: String? {
            switch self {
            case .notObject: return tr("Tệp không phải plist hoặc JSON hợp lệ.")
            case .tooLarge: return tr("Tệp quá lớn để hiện dạng cây (tối đa 32 MiB, 200 000 mục, 256 tầng).")
            }
        }
    }

    static func parse(_ data: Data) throws -> ObjectTree {
        guard data.count <= maxBytes, bounded(data) else { throw Failure.tooLarge }
        // JSON trước: PropertyListSerialization còn nhận kiểu OpenStep cũ, có thể đọc nhầm JSON hoặc văn bản thường thành plist.
        let root: Any
        if let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) { root = json }
        else {
            var format = PropertyListSerialization.PropertyListFormat.xml
            guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: &format), format != .openStep else { throw Failure.notObject }
            root = plist
        }
        var count = 0
        return try build(root, "", &count, 0)
    }

    /// Đếm thô số mục và độ sâu TRƯỚC khi Foundation dựng cả cây trong bộ nhớ. Ước lượng dư: chỉ từ chối tệp chắc chắn vượt trần.
    static func bounded(_ data: Data) -> Bool {
        if data.starts(with: Data("bplist00".utf8)) {
            // Phần cuối 32 byte: số đối tượng ở byte 8…15 (số nguyên 64 bit, byte cao trước).
            guard data.count >= 40 else { return true }
            let n = data.suffix(24).prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
            return n <= UInt64(2 * maxNodes + 1)                               // dictionary keys are objects too but not nodes of the tree
        }
        // UTF-16 (có BOM, hoặc byte 0 xen giữa): đổi sang UTF-8 rồi mới đếm, cùng nội dung mà Foundation sẽ đọc.
        let head = Array(data.prefix(2))
        if head.count == 2, head == [0xFF, 0xFE] || head == [0xFE, 0xFF] || head[0] == 0 || head[1] == 0 {
            let enc: String.Encoding = head == [0xFF, 0xFE] || head == [0xFE, 0xFF] ? .utf16 : (head[0] == 0 ? .utf16BigEndian : .utf16LittleEndian)
            guard let text = String(data: data, encoding: enc) else { return true }          // không đọc được: để Foundation báo lỗi định dạng
            return bounded(Data(text.utf8))
        }
        // Byte đầu tiên có nghĩa (bỏ BOM, khoảng trắng) là "<" -> XML; còn lại coi như JSON.
        let first = data.first { ![0xEF, 0xBB, 0xBF, 0x20, 0x09, 0x0A, 0x0D].contains($0) }
        return data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Bool in
            if first == 0x3C { return boundedXML(raw) }
            var count = 0, depth = 0, inString = false, skip = false
            for b in raw {
                if skip { skip = false; continue }
                if inString { if b == 0x5C { skip = true } else if b == 0x22 { inString = false }; continue }
                switch b {
                case 0x22: inString = true
                case 0x5B, 0x7B: depth += 1; count += 1; if depth > maxDepth { return false }
                case 0x5D, 0x7D: depth -= 1
                case 0x2C: count += 1
                default: break
                }
                if count > maxNodes { return false }
            }
            return true
        }
    }

    /// XML: đếm phần tử và độ sâu; bỏ qua chú thích, CDATA, khai báo.
    private static func boundedXML(_ raw: UnsafeRawBufferPointer) -> Bool {
        var i = 0, count = 0, depth = 0
        let n = raw.count
        func at(_ text: StaticString, _ p: Int) -> Bool { p + text.utf8CodeUnitCount <= n && memcmp(raw.baseAddress! + p, text.utf8Start, text.utf8CodeUnitCount) == 0 }
        func skip(_ end: StaticString, from p: Int) -> Int { var k = p; while k < n && !at(end, k) { k += 1 }; return k + end.utf8CodeUnitCount }
        func named(_ tag: StaticString, _ p: Int) -> Bool { at(tag, p) && p + tag.utf8CodeUnitCount < n && [0x3E, 0x20, 0x09, 0x0A, 0x0D, 0x2F].contains(raw[p + tag.utf8CodeUnitCount]) }
        while i < n {
            guard raw[i] == 0x3C else { i += 1; continue }
            if at("<!--", i) { i = skip("-->", from: i + 4); continue }
            if at("<![CDATA[", i) { i = skip("]]>", from: i + 9); continue }
            var j = i + 1
            while j < n && raw[j] != 0x3E { j += 1 }
            let kind = i + 1 < n ? raw[i + 1] : 0
            if kind == 0x2F { depth -= 1 }
            else if kind != 0x21 && kind != 0x3F {
                // Chỉ đếm GIÁ TRỊ (dict, array, string, integer…): <key> và <plist> không phải mục của cây.
                if !named("key", i + 1) && !named("plist", i + 1) { count += 1 }
                if j > 0, raw[min(j, n) - 1] != 0x2F { depth += 1 }                       // "<x/>" không mở tầng mới
                if count > maxNodes || depth > maxDepth + 8 { return false }
            }
            i = j + 1
        }
        return true
    }

    private static func build(_ v: Any, _ key: String, _ count: inout Int, _ depth: Int) throws -> ObjectTree {
        count += 1
        guard count <= maxNodes, depth <= maxDepth else { throw Failure.tooLarge }
        let id = count
        func leaf(_ k: Kind, _ t: String) -> ObjectTree { ObjectTree(id: id, key: key, kind: k, text: t, children: []) }
        switch v {
        case let d as [String: Any]:
            var out: [ObjectTree] = []
            for k in d.keys.sorted(by: { $0.localizedStandardCompare($1) == .orderedAscending }) { out.append(try build(d[k]!, k, &count, depth + 1)) }
            return ObjectTree(id: id, key: key, kind: .dictionary, text: "", children: out)
        case let a as [Any]:
            var out: [ObjectTree] = []
            for (i, x) in a.enumerated() { out.append(try build(x, "[\(i)]", &count, depth + 1)) }
            return ObjectTree(id: id, key: key, kind: .array, text: "", children: out)
        case let s as String: return leaf(.string, s)
        case let d as Data: return leaf(.data, hex(d))
        case let d as Date:
            let f = ISO8601DateFormatter()
            return leaf(.date, f.string(from: d))
        case is NSNull: return leaf(.null, "null")
        case let n as NSNumber:
            return isBool(n) ? leaf(.bool, n.boolValue ? "true" : "false") : leaf(.number, n.stringValue)
        default: return leaf(.string, String(describing: v))
        }
    }

    /// Kiểu của NSNumber: `true` khác `1`.
    private static func isBool(_ n: NSNumber) -> Bool {
        #if canImport(Darwin)
        return CFGetTypeID(n) == CFBooleanGetTypeID()
        #else
        return String(cString: n.objCType) == "c"
        #endif
    }

    private static func hex(_ d: Data) -> String {
        let shown = d.prefix(maxHex).enumerated().map { i, b in (i > 0 && i % 4 == 0 ? " " : "") + String(format: "%02x", b) }.joined()
        return d.count > maxHex ? shown + " …" : shown
    }

    /// Dòng phụ: kiểu + số phần tử.
    var summary: String {
        switch kind {
        case .dictionary: return String(format: tr("Từ điển · %ld khoá"), children.count)
        case .array: return String(format: tr("Mảng · %ld phần tử"), children.count)
        case .string: return tr("Chuỗi")
        case .number: return tr("Số")
        case .bool: return tr("Đúng/Sai")
        case .date: return tr("Ngày giờ")
        case .data: return tr("Dữ liệu nhị phân")
        case .null: return tr("Rỗng (null)")
        }
    }

    /// Mọi mục (kể cả sâu bên trong) có khoá hoặc giá trị chứa `query`, kèm đường dẫn; tối đa `limit`.
    /// `path` chỉ để hiện (khoá dài bị rút gọn); đường dẫn đầy đủ lấy bằng `fullPath(to:)`.
    struct Hit: Identifiable { let path: String, node: ObjectTree; var id: Int { node.id } }
    /// `truncated`: còn mục khớp ngoài `limit`.
    struct Found { var hits: [Hit] = [], truncated = false }
    func search(_ query: String, limit: Int = 500, cancelled: () -> Bool = { false }) -> Found {
        var out = Found(), steps = 0, stop = false
        // Chỉ dựng đường dẫn cho mục khớp, mỗi khoá tối đa 80 ký tự và cả đường dẫn tối đa 400: khoá tổ tiên rất dài không nhân lên theo số kết quả.
        var trail: [String] = []
        func label() -> String {
            var s = ""
            for k in trail.reversed() {
                let next = (k.count > 80 ? String(k.prefix(80)) + "…" : k) + (s.isEmpty || s.hasPrefix("[") ? s : "." + s)
                if next.count > 399 { return "…" + s }
                s = next
            }
            return s
        }
        func walk(_ n: ObjectTree) {
            for c in n.children {
                steps += 1
                if steps & 255 == 0, cancelled() { stop = true }
                if stop { return }
                trail.append(c.key)
                if c.key.localizedCaseInsensitiveContains(query) || c.text.localizedCaseInsensitiveContains(query) {
                    guard out.hits.count < limit else { out.truncated = true; stop = true; return }
                    out.hits.append(Hit(path: label(), node: c))
                }
                walk(c)
                trail.removeLast()
            }
        }
        walk(self)
        return out
    }

    /// Đường dẫn đầy đủ (không rút gọn) từ mục này tới mục có `id` bên trong nó, đọc lại được: `a[3].sâu`, khoá có ký tự khác chữ/số/_/- viết `["a.b"]` với các ký tự
    /// đặc biệt thoát như JSON. nil = không có mục đó. (id cấp theo thứ tự duyệt trước nên đi thẳng xuống nhánh chứa nó.)
    func fullPath(to id: Int) -> String? {
        var at = self, out = ""
        while at.id != id {
            guard id > at.id, let next = at.children.last(where: { $0.id <= id }) else { return nil }
            out += at.kind == .array ? next.key : Self.step(next.key, first: out.isEmpty)
            at = next
        }
        return out
    }
    private static func step(_ key: String, first: Bool) -> String {
        let plain = !key.isEmpty && key.unicodeScalars.allSatisfy { $0 == "_" || $0 == "-" || $0.properties.isAlphabetic || $0.properties.numericType != nil || $0.properties.generalCategory == .nonspacingMark }
        if plain { return (first ? "" : ".") + key }
        var s = "[\""
        for u in key.unicodeScalars {
            switch u {
            case "\"": s += "\\\""
            case "\\": s += "\\\\"
            case "\n": s += "\\n"
            case "\r": s += "\\r"
            case "\t": s += "\\t"
            default: if u.value < 0x20 || u.value == 0x7F { s += String(format: "\\u%04x", u.value) } else { s.unicodeScalars.append(u) }
            }
        }
        return s + "\"]"
    }
}
