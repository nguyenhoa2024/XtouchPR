import Foundation

/// Tệp `.snippet`: hàng đợi bộ chọn (ứng dụng, phím, vị trí bản đồ, điểm/màu/vùng trên ảnh) rồi hàm `generator` sinh kết quả. Tự viết theo tài liệu công khai
/// https://xxtouch.app/docs/XUI/Snippet/ (đọc 2026-12-22). Dùng ở ba nơi: ô TitleValue của XUI (lưu vào cấu hình), trình soạn mã (chèn vào con trỏ), và chạy riêng
/// khi có `output` (ghi tệp cạnh nó). Phần thuần, test Linux: tests/xui; màn hình: iOS/SnippetView.swift.
struct SnippetPicker: Equatable {
    enum Kind: String, CaseIterable { case app, apps, loc, key, pos, color, poscolor, poscolors, rect }
    let kind: Kind
    let title, subtitle, hint: String
    let fallback: XuiValue?
    var onImage: Bool { switch kind { case .pos, .color, .poscolor, .poscolors, .rect: return true; default: return false } }

    /// Giá trị truyền cho generator từ điểm/vùng đã chọn trên ảnh; nil = chưa đủ. `points`: các điểm đã thêm; `last`: điểm chạm gần nhất.
    func value(points: [PickerCode.Point], last: PickerCode.Point?, rect: PickerCode.Rect?) -> XuiValue? {
        func three(_ p: PickerCode.Point) -> XuiValue { .array([.int(p.x), .int(p.y), .int(Int(p.rgb & 0xFF_FFFF))]) }
        switch kind {
        case .pos: return last.map { .array([.int($0.x), .int($0.y)]) }
        case .color: return last.map { .int(Int($0.rgb & 0xFF_FFFF)) }
        case .poscolor: return last.map(three)
        case .poscolors:
            let all = points.isEmpty ? last.map { [$0] } ?? [] : points
            return all.isEmpty ? nil : .array(all.map(three))
        case .rect: return rect.map { .array([.int($0.left), .int($0.top), .int($0.right), .int($0.bottom)]) }
        default: return nil
        }
    }
}

struct SnippetSpec {
    let name, about, output: String
    let pickers: [SnippetPicker]

    static func isSnippet(_ url: URL) -> Bool { PathBytes.hasExtension(url.lastPathComponent, "snippet") }

    init(json: Data) throws {
        guard let d = try JSONDecoder().decode(XuiValue.self, from: json).dict else { throw XppPackage.Failure(message: tr("Tệp .snippet hỏng")) }
        name = d["name"]?.text ?? ""; about = d["description"]?.text ?? ""; output = d["output"]?.string ?? ""
        pickers = (d["arguments"]?.array ?? []).compactMap { v in
            guard let a = v.dict, let k = a["type"]?.string.flatMap(SnippetPicker.Kind.init(rawValue:)) else { return nil }
            return SnippetPicker(kind: k, title: a["title"]?.text ?? "", subtitle: a["subtitle"]?.text ?? "", hint: a["hint"]?.text ?? "", fallback: a["default"])
        }
    }

    /// Nguồn: tệp trong gói XPP (`file` tương đối gói) hoặc tệp rời (`bundle` nil, `file` là đường dẫn đầy đủ).
    struct Source: Equatable { var bundle: URL?; var file: String }

    static func load(_ s: Source, home: URL, languages: [String]) throws -> SnippetSpec {
        var err = [CChar](repeating: 0, count: 1024)
        guard let p = moc_snippet_info(s.bundle?.path, s.file, home.path, languages.joined(separator: ","), &err, err.count) else { throw XppPackage.Failure(message: String(cString: err)) }
        defer { free(p) }
        return try SnippetSpec(json: Data(bytes: p, count: strlen(p)))
    }

    /// Chạy generator với kết quả từng bộ chọn, theo thứ tự.
    static func run(_ s: Source, values: [XuiValue], home: URL, languages: [String]) throws -> XuiValue? {
        var err = [CChar](repeating: 0, count: 1024)
        let args = String(decoding: try JSONEncoder().encode(values), as: UTF8.self)
        guard let p = moc_snippet_run(s.bundle?.path, s.file, args, home.path, languages.joined(separator: ","), &err, err.count) else { throw XppPackage.Failure(message: String(cString: err)) }
        defer { free(p) }
        return try JSONDecoder().decode(XuiValue.self, from: Data(bytes: p, count: strlen(p))).dict?["value"]
    }

    /// Chế độ chạy riêng: ghi kết quả vào `output` CÙNG thư mục với tệp .snippet (tên tệp đơn, không đường dẫn). Trả URL đã ghi.
    static func save(_ v: XuiValue?, output: String, beside file: URL) throws -> URL {
        guard AnchoredFS.valid(output), !PathBytes.hidden(output), output.utf8.count <= 255, !isSnippet(URL(fileURLWithPath: "/" + output)) else {
            throw XppPackage.Failure(message: String(format: tr("Tên tệp output không hợp lệ: %@"), output))
        }
        let dir = try AnchoredFS.openRoot(file.deletingLastPathComponent())
        try AnchoredFS.writeFile(root: dir, [output], data: Data((v?.output ?? "").utf8), createParents: false)
        return file.deletingLastPathComponent().appendingPathComponent(output)
    }

    /// Các snippet của trình soạn mã: `snippets/*.snippet` trong thư mục chính.
    /// Chưa có thư mục = danh sách rỗng; có mà không đọc được = lỗi.
    static func library(_ home: URL) throws -> [URL] {
        let dir = home.appendingPathComponent("snippets", isDirectory: true)
        guard FileManager.default.fileExists(atPath: dir.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]).filter(isSnippet)
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
}
