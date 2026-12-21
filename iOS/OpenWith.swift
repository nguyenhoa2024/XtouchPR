import Foundation

/// "Mở bằng…" (Open With của XXTExplorer gốc): người dùng tự chọn trình xem cho một tệp thay cho trình mặc định
/// theo đuôi. Mọi trình đều tự báo lỗi khi nội dung không hợp (văn bản không phải UTF-8, ảnh không giải mã được,
/// ZIP hỏng) — chọn sai trình không ghi gì vào tệp. Logic thuần Foundation (test Linux: tests/openwith).
enum OpenWith {
    enum Viewer: String, CaseIterable, Identifiable {
        case studio, text, image, archive, sqlite, quickLook
        var id: String { rawValue }

        /// Khoá bản địa hoá (tr) của tên trình.
        var titleKey: String {
            switch self {
            case .studio: return "Studio (script Lua)"
            case .text: return "Trình soạn thảo"
            case .image: return "Công cụ ảnh"
            case .archive: return "Trình xem ZIP"
            case .sqlite: return "Trình xem SQLite"
            case .quickLook: return "Xem nhanh"
            }
        }
    }

    /// Trình mặc định theo đuôi — PHẢI khớp thứ tự rẽ nhánh cũ của Explorer.editor (lua → Studio, png → Công cụ ảnh,
    /// zip → ZIP, đuôi văn bản → Trình soạn thảo, còn lại → Xem nhanh); thêm db/sqlite/sqlite3 → Trình xem SQLite
    /// (đúng bộ đuôi "Database Viewer" của XXTExplorer gốc).
    static func defaultViewer(_ url: URL) -> Viewer {
        switch url.pathExtension.lowercased() {
        case "lua": return .studio
        case "png": return .image
        case "zip": return .archive
        case "db", "sqlite", "sqlite3": return .sqlite
        default: return TextDocument.accepts(url) ? .text : .quickLook
        }
    }

    /// Danh sách cho menu "Mở bằng…": trình mặc định đứng đầu, sau đó các trình còn lại theo thứ tự cố định, không trùng.
    static func choices(for url: URL) -> [Viewer] {
        let first = defaultViewer(url)
        return [first] + Viewer.allCases.filter { $0 != first }
    }
}

/// Mục đang mở qua "Mở bằng…" (sheet). id gồm đường dẫn + trình: chọn trình khác cho cùng tệp = mục mới.
struct OpenWithTarget: Identifiable {
    let url: URL
    let viewer: OpenWith.Viewer
    var id: String { url.path + "\u{0}" + viewer.rawValue }
}
