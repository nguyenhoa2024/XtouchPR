import Foundation

/// Giao diện cấu hình XUI (`.xui`) — phần KHÔNG dính UIKit: đọc tài liệu đã kiểm (JSON từ `moc_xui_document`), kho cấu hình
/// `uicfg/<phân vùng>.plist`, quy tắc giá trị của từng ô. Tự viết theo tài liệu công khai https://xxtouch.app/docs/XUI/ (đọc 2026-12-22);
/// bảng đối chiếu + chỗ tài liệu không nói rõ (UNVERIFIED): docs/XPP-XUI-SPEC.md. Test thật trên Linux: tests/xui/main.swift.

/// Giá trị cấu hình. Giữ phân biệt đúng/sai với số (NSNumber gộp hai loại).
enum XuiValue: Codable, Equatable {
    case bool(Bool), int(Int), double(Double), string(String), date(Date), data(Data), array([XuiValue]), dict([String: XuiValue])

    private struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    init(from decoder: Decoder) throws {
        if let map = try? decoder.container(keyedBy: Key.self) {
            var out: [String: XuiValue] = [:]
            for k in map.allKeys where !((try? map.decodeNil(forKey: k)) ?? false) { out[k.stringValue] = try map.decode(XuiValue.self, forKey: k) }
            self = .dict(out); return
        }
        if var list = try? decoder.unkeyedContainer() {
            var out: [XuiValue] = []
            while !list.isAtEnd { if (try? list.decodeNil()) == true { continue }; out.append(try list.decode(XuiValue.self)) }
            self = .array(out); return
        }
        let one = try decoder.singleValueContainer()
        if let v = try? one.decode(Bool.self) { self = .bool(v) }
        else if let v = try? one.decode(Int.self) { self = .int(v) }
        else if let v = try? one.decode(Double.self) { self = .double(v) }
        else if let v = try? one.decode(String.self) { self = .string(v) }
        else if let v = try? one.decode(Date.self) { self = .date(v) }
        else { self = .data(try one.decode(Data.self)) }
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case .array(let a): var c = encoder.unkeyedContainer(); for v in a { try c.encode(v) }
        case .dict(let d): var c = encoder.container(keyedBy: Key.self); for (k, v) in d { try c.encode(v, forKey: Key(stringValue: k)) }
        case .bool(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        case .int(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        case .double(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        case .string(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        case .date(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        case .data(let v): var c = encoder.singleValueContainer(); try c.encode(v)
        }
    }

    /// Bằng nhau như Lua: 3 == 3.0; đúng/sai KHÔNG bằng số.
    static func == (a: XuiValue, b: XuiValue) -> Bool {
        switch (a, b) {
        case (.bool(let x), .bool(let y)): return x == y
        case (.int(let x), .int(let y)): return x == y
        case (.double(let x), .double(let y)): return x == y
        case (.int(let x), .double(let y)), (.double(let y), .int(let x)): return Double(x) == y
        case (.string(let x), .string(let y)): return x.utf8.elementsEqual(y.utf8)
        case (.date(let x), .date(let y)): return x == y
        case (.data(let x), .data(let y)): return x == y
        case (.array(let x), .array(let y)): return x == y
        case (.dict(let x), .dict(let y)): return x == y
        default: return false
        }
    }

    var string: String? { if case .string(let s) = self { return s }; return nil }
    var bool: Bool? { if case .bool(let b) = self { return b }; return nil }
    /// Số, hoặc chuỗi đọc được thành số (như `tonumber` cho dạng thập phân).
    var number: Double? {
        switch self {
        case .int(let i): return Double(i)
        case .double(let d): return d.isNaN ? nil : d
        case .string(let s): return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isFinite ? $0 : nil }
        default: return nil
        }
    }
    var int: Int? {
        switch self {
        case .int(let i): return i
        case .double(let d): return Int(exactly: d)
        default: return nil
        }
    }
    var array: [XuiValue]? {
        if case .array(let a) = self { return a }
        if case .dict(let d) = self, d.isEmpty { return [] }        // bảng Lua rỗng: JSON/plist không biết là mảng hay từ điển
        return nil
    }
    var dict: [String: XuiValue]? {
        if case .dict(let d) = self { return d }
        if case .array(let a) = self, a.isEmpty { return [:] }
        return nil
    }
    /// Chữ của một giá trị đơn — khớp `to_text` trong Lua/xui/xui.lua (số nguyên không có ".0", số thực %.14g). nil = không phải giá trị đơn.
    var plainText: String? {
        switch self {
        case .string(let s): return s
        case .bool(let b): return b ? "true" : "false"
        case .int(let i): return String(i)
        case .double(let d): return Int(exactly: d).map(String.init) ?? String(format: "%.14g", d)
        default: return nil
        }
    }
    /// Text to WRITE to a file or insert into code: enough digits to read back, tables as JSON. (`text` is for display.)
    var output: String {
        switch self {
        case .double(let d): return Int(exactly: d).map(String.init) ?? "\(d)"
        case .array, .dict:
            let enc = JSONEncoder()
            enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            return (try? enc.encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? text
        default: return text
        }
    }
    /// Dạng chữ để hiển thị.
    var text: String {
        switch self {
        case .bool(let b): return b ? "true" : "false"
        case .int(let i): return String(i)
        case .double(let d): return XuiValue.format(d)
        case .string(let s): return s
        case .date(let d): return ISO8601DateFormatter().string(from: d)
        case .data(let d): return String(format: tr("%d byte"), d.count)
        case .array(let a): return a.map(\.text).joined(separator: ", ")
        case .dict(let d): return d.keys.sorted().joined(separator: ", ")
        }
    }
    static func format(_ d: Double) -> String { Int(exactly: d).map(String.init) ?? String(format: "%.10g", d) }
}

/// Màu và kiểu của tài liệu; ô/tài liệu con đè lên cha.
struct XuiTheme: Equatable {
    private(set) var values: [String: String] = [:]
    init(_ v: XuiValue? = nil) { for (k, x) in v?.dict ?? [:] { if let s = x.string { values[k] = s } } }
    var plain: Bool { values["style"]?.caseInsensitiveCompare("Plain") == .orderedSame }
    var backgroundImage: String? { values["backgroundImageFull"] }        // đường dẫn đầy đủ do bộ dựng tìm trong gói
    func merged(_ over: XuiTheme) -> XuiTheme { var t = self; t.values.merge(over.values) { $1 }; return t }

    /// "#RGB", "#RRGGBB", "#RRGGBBAA" (có/không "#") -> thành phần 0…1. Khoá đầu tiên có màu hợp lệ thắng.
    func color(_ keys: String...) -> (r: Double, g: Double, b: Double, a: Double)? { color(keys) }
    func color(_ keys: [String]) -> (r: Double, g: Double, b: Double, a: Double)? {
        for k in keys { if let v = values[k], let c = XuiTheme.parse(v) { return c } }
        return nil
    }
    static func parse(_ s: String) -> (r: Double, g: Double, b: Double, a: Double)? {
        var h = Array(s.trimmingCharacters(in: .whitespaces).utf8)
        if h.first == 0x23 { h.removeFirst() }
        if h.count == 3 || h.count == 4 { h = h.flatMap { [$0, $0] } }
        guard h.count == 6 || h.count == 8 else { return nil }
        var c: [Double] = []
        for i in stride(from: 0, to: h.count, by: 2) {
            guard let hi = XuiTheme.hex(h[i]), let lo = XuiTheme.hex(h[i + 1]) else { return nil }
            c.append(Double(hi * 16 + lo) / 255)
        }
        return (c[0], c[1], c[2], c.count == 4 ? c[3] : 1)
    }
    private static func hex(_ b: UInt8) -> Int? {
        switch b { case 0x30...0x39: return Int(b) - 0x30; case 0x41...0x46: return Int(b) - 0x37; case 0x61...0x66: return Int(b) - 0x57; default: return nil }
    }
}

struct XuiOption: Equatable, Identifiable {
    let id: Int
    let title: String
    let short: String?
    let value: XuiValue
    let icon: String?
}

struct XuiCell: Identifiable {
    enum Kind: String, CaseIterable {
        case Group, Link, Switch, Button, TextField, Radio, Checkbox, Segment, Option, MultipleOption, OrderedOption, EditableList, Slider, Stepper,
             DateTime, TitleValue, StaticText, Textarea, Image, AnimatedImage, File, About
    }
    let id: Int
    let name: String
    let raw: [String: XuiValue]
    let options: [XuiOption]
    var kind: Kind? { Kind(rawValue: name) }                         // nil = loại ô không có trong tài liệu -> hiện dòng báo, không bỏ im lặng

    init?(id: Int, _ v: XuiValue) {
        guard let d = v.dict, let name = d["cell"]?.string else { return nil }
        self.id = id; self.name = name; raw = d
        options = (d["options"]?.array ?? []).enumerated().compactMap { i, o in
            guard let o = o.dict, let value = o["value"] else { return nil }
            return XuiOption(id: i, title: o["title"]?.text ?? value.text, short: o["shortTitle"]?.string, value: value, icon: o["iconFull"]?.string)
        }
    }
    subscript(_ k: String) -> XuiValue? { raw[k] }
    func text(_ k: String) -> String { raw[k]?.text ?? "" }
    func flag(_ k: String, _ fallback: Bool = false) -> Bool { raw[k]?.bool ?? fallback }
    func number(_ k: String, _ fallback: Double) -> Double { raw[k]?.number ?? fallback }
    /// Non-negative integer; numeric strings too, as `count` in xui.lua.
    func count(_ k: String) -> Int? { (raw[k]?.int ?? raw[k]?.string.flatMap { _ in raw[k]?.number }.flatMap { Int(exactly: $0) }).flatMap { $0 >= 0 ? $0 : nil } }
    var label: String { text("label") }
    var readonly: Bool { flag("readonly") }
    var icon: String? { raw["iconFull"]?.string }
    var theme: XuiTheme { XuiTheme(raw["theme"]) }
    var height: Double? { raw["height"]?.number.flatMap { $0 > 0 ? min($0, 2000) : nil } }
    /// Nơi lưu; nil = ô không gắn cấu hình.
    var slot: (defaults: String, key: String)? {
        guard let d = raw["defaults"]?.string, let k = raw["key"]?.string, !k.isEmpty else { return nil }
        return (d, k)
    }
}

struct XuiSection: Identifiable { let id: Int; let head: XuiCell; let cells: [XuiCell] }

struct XuiDocument {
    struct Failure: LocalizedError { let message: String; var errorDescription: String? { message } }
    let file: String
    let title, header, subheader: String
    let theme: XuiTheme
    let sections: [XuiSection]

    init(json: Data) throws {
        guard let d = try JSONDecoder().decode(XuiValue.self, from: json).dict else { throw Failure(message: tr("Giao diện cấu hình hỏng")) }
        file = d["file"]?.string ?? ""
        title = d["title"]?.text ?? ""; header = d["header"]?.text ?? ""; subheader = d["subheader"]?.text ?? ""
        theme = XuiTheme(d["theme"])
        var list: [XuiSection] = [], head: XuiCell?, cells: [XuiCell] = []
        for (i, v) in (d["items"]?.array ?? []).enumerated() {
            guard let c = XuiCell(id: i, v) else { continue }
            if c.kind == .Group { if let h = head { list.append(XuiSection(id: h.id, head: h, cells: cells)) }; head = c; cells = [] } else { cells.append(c) }
        }
        if let h = head { list.append(XuiSection(id: h.id, head: h, cells: cells)) }
        sections = list
    }
}

// MARK: - quy tắc giá trị (khớp `coerce` trong Lua/xui/xui.lua — tests/xui kiểm hai bên cho cùng kết quả)

enum XuiRules {
    /// Giá trị hợp lệ cho ô, hoặc nil nếu không dùng được.
    static func coerce(_ c: XuiCell, _ v: XuiValue) -> XuiValue? {
        func option(_ v: XuiValue) -> XuiValue? { c.options.first { $0.value == v }?.value }
        switch c.kind {
        case .Switch?:
            let yes = c["trueValue"] ?? .bool(true), no = c["falseValue"] ?? .bool(false)
            return v == yes ? yes : v == no ? no : nil
        case .TextField?, .Textarea?:
            guard let s = v.plainText else { return nil }
            if let max = c.count("maxLength"), s.unicodeScalars.count > max { return nil }
            return v.string != nil ? v : .string(s)
        case .File?: return v.string != nil ? v : nil
        case .Slider?, .Stepper?:
            guard let n = v.number else { return nil }
            let r = range(c), x = min(max(n, r.lowerBound), r.upperBound)
            if case .string = v { return Int(exactly: x).map { .int($0) } ?? .double(x) }
            return x == n ? v : (Int(exactly: x).map { .int($0) } ?? .double(x))
        case .DateTime?:
            if !c.text("format").isEmpty, mode(c) != .interval { return v.string != nil ? v : nil }
            return v.number.flatMap { Int(exactly: $0.rounded(.down)) }.map { .int($0) }
        case .Segment?, .Option?: return option(v)
        case .Radio?: return option(v) ?? v.array?.first.flatMap(option)              // the value itself may be a table
        case .Checkbox?, .MultipleOption?, .OrderedOption?:
            var out: [XuiValue] = []
            let max = c.count("maxCount") ?? .max
            for x in v.array ?? [v] { if let o = option(x), !out.contains(o), out.count < max { out.append(o) } }
            return out.count < (c.count("minCount") ?? 0) ? nil : .array(out)
        case .EditableList?:
            guard let a = v.array else { return nil }
            return .array(a.compactMap(\.plainText).prefix(c.count("maxCount") ?? .max).map { .string($0) })
        default: return v
        }
    }

    /// Giá trị đang hiệu lực của ô: đã lưu (nếu hợp lệ) → `default` (nếu hợp lệ) → nil. `value` cố định của ô (TitleValue…) không bị kho đè khi chưa lưu.
    static func current(_ c: XuiCell, stored: XuiValue?) -> XuiValue? {
        if let s = stored, let v = coerce(c, s) { return v }
        if let v = c["value"].flatMap({ coerce(c, $0) }) { return v }
        return c["default"].flatMap { coerce(c, $0) }
    }

    static func range(_ c: XuiCell) -> ClosedRange<Double> {
        let slider = c.kind == .Slider
        let lo = c.number("min", slider ? 0 : 1), hi = c.number("max", slider ? 1 : 100)
        return lo...max(lo, hi)
    }

    // Công tắc: `negate` đảo trạng thái hiển thị so với giá trị lưu.
    static func isOn(_ c: XuiCell, _ v: XuiValue?) -> Bool { (v == (c["trueValue"] ?? .bool(true))) != c.flag("negate") }
    static func switched(_ c: XuiCell, on: Bool) -> XuiValue { on != c.flag("negate") ? c["trueValue"] ?? .bool(true) : c["falseValue"] ?? .bool(false) }

    /// Thanh trượt: bám bội số `step` gần nhất tính từ `min`; step 0 = liên tục.
    static func snap(_ c: XuiCell, _ x: Double) -> XuiValue {
        let r = range(c), step = c.number("step", 0)
        var v = min(max(x, r.lowerBound), r.upperBound)
        if step > 0 { v = min(r.lowerBound + ((v - r.lowerBound) / step).rounded() * step, r.upperBound) }
        v = (v * 1e9).rounded() / 1e9                                 // bỏ đuôi nhị phân 0.30000000000000004
        return Int(exactly: v).map { .int($0) } ?? .double(v)
    }
    static func stepped(_ c: XuiCell, _ v: XuiValue?, up: Bool) -> XuiValue {
        let r = range(c), s = c.number("step", 1), step = s > 0 ? s : 1
        let base = v?.number ?? r.lowerBound
        let x = (min(max(base + (up ? step : -step), r.lowerBound), r.upperBound) * 1e9).rounded() / 1e9
        return Int(exactly: x).map { .int($0) } ?? .double(x)
    }

    enum Toggle: Equatable { case set([XuiValue]), tooMany(Int), tooFew(Int) }
    /// Bật/tắt một lựa chọn. Checkbox/MultipleOption lưu theo thứ tự trong `options`; OrderedOption theo thứ tự chọn (tài liệu không nói rõ — UNVERIFIED).
    static func toggle(_ c: XuiCell, _ now: [XuiValue], _ o: XuiOption) -> Toggle {
        var v = now
        if let i = v.firstIndex(of: o.value) {
            let low = c.count("minCount") ?? 0
            if v.count <= low { return .tooFew(low) }
            v.remove(at: i)
        } else {
            let top = c.count("maxCount") ?? .max
            if v.count >= top { return .tooMany(top) }
            v.append(o.value)
        }
        if c.kind != .OrderedOption { v = c.options.map(\.value).filter { v.contains($0) } }
        return .set(v)
    }
    /// Lưu hộp sửa của EditableList. `before`: danh sách lúc mở hộp; đã khác `now` -> nil (không ghi đè nhầm mục). at -1 = thêm mới (vẫn kiểm trần).
    static func replaced(_ c: XuiCell, now: [String], before: [String], at i: Int, with s: String) -> [String]? {
        if i < 0 { return now.count < (c.count("maxCount") ?? .max) ? now + [s] : nil }
        guard now.indices.contains(i), before.indices.contains(i), now[i].utf8.elementsEqual(before[i].utf8) else { return nil }
        var v = now; v[i] = s
        return v
    }
    /// Số ô Radio/Checkbox trên một dòng: 2 trên iPhone, 4 trên iPad, tối đa 12.
    static func perLine(_ c: XuiCell, pad: Bool) -> Int { min(max(c.count("numPerLine") ?? (pad ? 4 : 2), 1), 12) }

    /// Kiểm chữ nhập (TextField/TextArea/EditableList): nil = được. `validationRegex` khớp TOÀN chuỗi hay một phần không nêu rõ — dùng tìm thấy ở bất kỳ đâu
    /// (mẫu tự neo ^…$ khi cần). Mẫu có thể chạy rất lâu: gọi ngoài main (XuiCheck), quá `budget` giây thì dừng và báo.
    static func problem(_ c: XuiCell, _ s: String, budget: TimeInterval = 1) -> String? {
        if c.kind != .EditableList, let max = c.count("maxLength"), s.unicodeScalars.count > max { return String(format: tr("Tối đa %d ký tự"), max) }
        guard let p = c["validationRegex"]?.string, !p.isEmpty, let re = regex(p) else { return nil }
        guard s.utf16.count <= checkLimit else { return String(format: tr("Tối đa %d ký tự"), checkLimit) }
        let deadline = Date().addingTimeInterval(budget)
        var hit = false, late = false
        re.enumerateMatches(in: s, options: [.reportProgress], range: NSRange(s.startIndex..., in: s)) { m, _, stop in
            if m != nil { hit = true; stop.pointee = true } else if Date() > deadline { late = true; stop.pointee = true }
        }
        return hit ? nil : late ? tr("Biểu thức chạy quá lâu — đã dừng, không lưu.") : tr("Giá trị không đúng định dạng yêu cầu")
    }
    static let checkLimit = 65_536
    /// Mẫu của người viết cấu hình bị hỏng: không khoá người dùng, nhưng nói rõ là không kiểm được.
    static func warning(_ c: XuiCell) -> String? {
        guard let p = c["validationRegex"]?.string, !p.isEmpty, regex(p) == nil else { return nil }
        return tr("Cấu hình ghi mẫu kiểm tra (validationRegex) không hợp lệ nên không kiểm được nội dung.")
    }
    private static let compiled = NSCache<NSString, NSRegularExpression>()
    private static func regex(_ p: String) -> NSRegularExpression? {
        if let r = compiled.object(forKey: p as NSString) { return r }
        guard let r = try? NSRegularExpression(pattern: p) else { return nil }
        compiled.setObject(r, forKey: p as NSString)
        return r
    }

    // Ngày giờ
    enum DateMode: String { case datetime, date, time, interval }
    static func mode(_ c: XuiCell) -> DateMode { DateMode(rawValue: c.text("mode").lowercased()) ?? .datetime }
    static func formatter(_ c: XuiCell) -> DateFormatter? {
        let f = c.text("format")
        guard !f.isEmpty, mode(c) != .interval else { return nil }          // intervals are always stored in seconds
        let d = DateFormatter()
        d.locale = Locale(identifier: "en_US_POSIX"); d.dateFormat = f
        return d
    }
    static func date(_ c: XuiCell, _ v: XuiValue?) -> Date? {
        if let f = formatter(c) { return v?.string.flatMap { f.date(from: $0) } }
        return v?.number.map { Date(timeIntervalSince1970: $0) }
    }
    static func stored(_ c: XuiCell, _ d: Date) -> XuiValue {
        formatter(c).map { .string($0.string(from: d)) } ?? .int(Int(d.timeIntervalSince1970.rounded(.down)))
    }
    static func dateRange(_ c: XuiCell) -> ClosedRange<Date> {
        let far = 253_402_300_799.0                                    // 9999-12-31: FLOAT_MAX của tài liệu vượt sức DatePicker
        let lo = min(max(c.number("min", 0), -far), far), hi = min(c.number("max", far), far)
        return Date(timeIntervalSince1970: lo)...Date(timeIntervalSince1970: max(lo, hi))
    }

    // Liên kết & hành động
    enum Target: Equatable { case interface(String), file(String), web(URL), bad }
    /// `URL(string:)` before iOS 17 returns nil for unescaped text ("https://…/文档"): escape and retry.
    static func web(_ s: String) -> URL? {
        if let u = URL(string: s), u.scheme != nil { return u }
        guard s.range(of: "^[A-Za-z][A-Za-z0-9+.-]*:", options: .regularExpression) != nil else { return nil }
        var keep = CharacterSet.urlQueryAllowed
        keep.insert(charactersIn: "#%")
        return s.addingPercentEncoding(withAllowedCharacters: keep).flatMap { URL(string: $0) }
    }
    static func target(_ url: String) -> Target {
        if let u = web(url), let s = u.scheme?.lowercased(), s == "http" || s == "https" { return u.host?.isEmpty == false ? .web(u) : .bad }
        guard !url.isEmpty, !url.utf8.contains(0), !PathBytes.hasPrefix(url, "/"), !PathBytes.split(url).contains(where: { PathBytes.equal($0, "..") }) else { return .bad }
        return PathBytes.hasExtension(url, "xui") || PathBytes.hasExtension(url, "xuic") ? .interface(url) : .file(url)
    }

    struct Mail: Equatable { var subject = ""; var to: [String] = [], cc: [String] = [], bcc: [String] = [], attachments: [String] = [] }
    enum Action: Equatable {
        case reload, null, scan
        case command(String), script(String), open(String), mail(Mail)
        case unknown(String), missing(String)                          // tên lạ / thiếu tham số bắt buộc
    }
    /// RunCommand: what the engine runs. The command goes to os.execute (with its own small shell where the system has none) and the exit status is kept under the key of the button.
    static func commandScript(_ command: String, _ c: XuiCell) -> String {
        let run = "local _, how, code = os.execute(\(ScriptPackage.luaQuote(command)))"
        guard let s = c.slot, !c.readonly else { return run }
        return run + "\nif not xui.set(\(ScriptPackage.luaQuote(s.defaults)), \(ScriptPackage.luaQuote(s.key)), code) then error(\(ScriptPackage.luaQuote(String(format: tr("Không lưu được cấu hình “%@”."), s.defaults))), 0) end"
    }
    /// `action` của Button. Dấu ":" cuối là tuỳ chọn khi đọc (tài liệu viết "Reload:").
    static func action(_ c: XuiCell) -> Action {
        let a = c["args"]?.dict ?? [:]
        func need(_ k: String, _ make: (String) -> Action) -> Action { a[k]?.string.flatMap { $0.isEmpty ? nil : make($0) } ?? .missing(k) }
        func list(_ k: String) -> [String] { a[k]?.array?.compactMap(\.string) ?? [] }
        let name = c.text("action")
        switch PathBytes.dropSuffix(name, ":") ?? name {
        case "Reload": return .reload
        case "Null": return .null
        case "ScanQRCode": return .scan
        case "RunCommand": return need("command") { .command($0) }
        case "LaunchScript": return need("path") { .script($0) }
        case "OpenURL": return need("url") { .open($0) }
        case "SendMail": return .mail(Mail(subject: a["subject"]?.text ?? "", to: list("toRecipients"), cc: list("ccRecipients"), bcc: list("bccRecipients"), attachments: list("attachments")))
        default: return .unknown(name)
        }
    }
}

// MARK: - kho cấu hình

/// Đọc/ghi `uicfg/<phân vùng>.plist` cùng khoá với `xui.*` của script (`moc_xui_lock`). Dùng được từ mọi luồng.
struct XuiStore {
    let root: URL                                                     // Documents
    static let maxFile = 4 << 20

    static func valid(_ d: String) -> Bool {
        !d.isEmpty && d.utf8.count <= 200 && !PathBytes.hidden(d) && !d.utf8.contains { $0 == PathBytes.slash || $0 < 32 }
    }
    private func file(_ d: String) -> URL? { XuiStore.valid(d) ? root.appendingPathComponent("uicfg/" + d + ".plist", isDirectory: false) : nil }
    /// XML 1.0 cannot hold control characters (GS1 codes, odd pasted text): store binary then, scripts and UI read both.
    static func xmlSafe(_ s: String) -> Bool { s.unicodeScalars.allSatisfy { ($0.value >= 32 && $0.value & 0xFFFE != 0xFFFE) || $0.value == 9 || $0.value == 10 || $0.value == 13 } }
    static func xmlSafe(_ v: XuiValue) -> Bool {
        switch v {
        case .string(let s): return xmlSafe(s)
        case .array(let a): return a.allSatisfy(xmlSafe)
        case .dict(let d): return d.allSatisfy { xmlSafe($0.key) && xmlSafe($0.value) }
        default: return true
        }
    }
    private func locked<T>(_ work: () -> T) -> T { moc_xui_lock(); defer { moc_xui_unlock() }; return work() }

    /// nil = tệp có mà không mở được / quá lớn / không giải mã được (không được ghi đè); [:] = chưa có.
    private func load(_ d: String) -> [String: XuiValue]? {
        guard let f = file(d) else { return nil }
        guard let s = try? FileManager.default.attributesOfItem(atPath: f.path) else { return [:] }
        guard (s[.size] as? NSNumber)?.intValue ?? .max <= XuiStore.maxFile, let data = try? Data(contentsOf: f) else { return nil }
        return (try? PropertyListDecoder().decode(XuiValue.self, from: data))?.dict
    }
    func read(_ d: String) -> [String: XuiValue] { locked { load(d) ?? [:] } }

    /// Đổi các khoá (nil = bỏ khoá). Tệp có mà không mở/giải mã được -> false, không ghi đè (như xui.set).
    @discardableResult
    func update(_ d: String, _ change: [String: XuiValue?]) -> Bool {
        guard let f = file(d) else { return false }
        return locked {
            guard var all = load(d) else { return false }
            for (k, v) in change { all[k] = v }
            let enc = PropertyListEncoder()
            enc.outputFormat = all.values.allSatisfy(XuiStore.xmlSafe) && all.keys.allSatisfy(XuiStore.xmlSafe) ? .xml : .binary       // as `pack` in xui.lua
            guard let data = try? enc.encode(XuiValue.dict(all)), data.count <= XuiStore.maxFile,
                  (try? FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)) != nil else { return false }
            return (try? data.write(to: f, options: .atomic)) != nil
        }
    }
}
