import Foundation

/// "Mở bằng…" (Open With của XXTExplorer gốc): người dùng tự chọn trình xem cho một tệp thay cho trình mặc định
/// theo đuôi. Mọi trình đều tự báo lỗi khi nội dung không hợp (văn bản không phải UTF-8, ảnh không giải mã được,
/// ZIP hỏng) — chọn sai trình không ghi gì vào tệp. Logic thuần Foundation (test Linux: tests/openwith).
enum OpenWith {
    enum Viewer: String, CaseIterable, Identifiable {
        case studio, text, image, archive, sqlite, object, log, web, install, quickLook
        var id: String { rawValue }

        /// Khoá bản địa hoá (tr) của tên trình.
        var titleKey: String {
            switch self {
            case .studio: return "Studio (script Lua)"
            case .text: return "Trình soạn thảo"
            case .image: return "Công cụ ảnh"
            case .archive: return "Trình xem ZIP"
            case .sqlite: return "Trình xem SQLite"
            case .object: return "Trình xem plist/JSON"
            case .log: return "Trình xem nhật ký"
            case .web: return "Trình xem trang web"
            case .install: return "Cài đặt gói"
            case .quickLook: return "Xem nhanh"
            }
        }
    }

    /// Trình mặc định theo đuôi — PHẢI khớp thứ tự rẽ nhánh cũ của Explorer.editor (lua → Studio, png → Công cụ ảnh,
    /// zip → ZIP, đuôi văn bản → Trình soạn thảo, còn lại → Xem nhanh); thêm db/sqlite/sqlite3 → Trình xem SQLite
    /// (đúng bộ đuôi "Database Viewer" của XXTExplorer gốc), plist → cây giá trị, log → nhật ký, mã/cấu hình thông dụng → Trình soạn thảo.
    static func defaultViewer(_ url: URL) -> Viewer {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "lua": return .studio
        case "png": return .image
        case "zip": return .archive
        case "db", "sqlite", "sqlite3": return .sqlite
        case "plist": return .object
        case "log": return .log
        case "html", "htm": return .web
        case "ipa", "tipa", "deb", "mobileconfig": return .install
        default: return TextDocument.accepts(url) || textual.contains(ext) ? .text : .quickLook
        }
    }
    /// Văn bản mở bằng Trình soạn thảo ngoài bộ `TextDocument.types`. (csv/svg/rtf vẫn Xem nhanh: ở đó hiện đúng dạng bảng/ảnh.)
    static let textual: Set<String> = ["md", "markdown", "ini", "conf", "cfg", "yml", "yaml", "toml", "js", "css", "py", "sh", "c", "h", "m", "mm", "cpp", "swift", "tmtheme"]

    /// Trình người dùng chọn làm mặc định cho từng đuôi ("Luôn mở .xyz bằng…"): đuôi thường -> rawValue. Khoá UserDefaults.
    static let savedKey = "openWithDefaults"
    /// Bumped on every change: visible screens read it (@AppStorage) and redraw with the new viewer.
    static let revisionKey = "openWithRevision"
    static func viewer(for url: URL, saved: [String: String]) -> Viewer {
        saved[url.pathExtension.lowercased()].flatMap(Viewer.init(rawValue:)) ?? defaultViewer(url)
    }
    static func viewer(for url: URL) -> Viewer { viewer(for: url, saved: saved) }
    static var saved: [String: String] { UserDefaults.standard.dictionary(forKey: savedKey) as? [String: String] ?? [:] }
    /// nil = về mặc định của ứng dụng.
    static func remember(_ viewer: Viewer?, for ext: String) {
        var all = saved
        all[ext.lowercased()] = viewer?.rawValue
        if all.isEmpty { UserDefaults.standard.removeObject(forKey: savedKey) } else { UserDefaults.standard.set(all, forKey: savedKey) }
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: revisionKey) &+ 1, forKey: revisionKey)
    }

    /// Danh sách cho menu "Mở bằng…": trình mặc định đứng đầu, sau đó các trình còn lại theo thứ tự cố định, không trùng.
    static func choices(for url: URL, saved: [String: String] = saved) -> [Viewer] {
        let first = viewer(for: url, saved: saved)
        return [first] + Viewer.allCases.filter { $0 != first }
    }
}

/// Mục đang mở qua "Mở bằng…" (sheet). id gồm đường dẫn + trình: chọn trình khác cho cùng tệp = mục mới.
struct OpenWithTarget: Identifiable {
    let url: URL
    let viewer: OpenWith.Viewer
    var id: String { url.path + "\u{0}" + viewer.rawValue }
}
