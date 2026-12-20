import Foundation

enum JournalExport {
    // Only export app-defined events, including history from the other app language.
    private static let events: Set<String> = {
        let keys = ["Đã nén ZIP", "Đã giải nén ZIP", "Đã tạo mục", "Đã đổi tên", "Đã nhân bản", "Đã di chuyển mục",
                    "Đã xóa mục", "Đã nhập script", "Đã nhập tệp", "Đã lưu script", "Bắt đầu Lua",
                    "Bắt đầu OCR", "Không tìm thấy chữ", "Đã đọc ảnh", "Lỗi OCR",
                    "Lỗi Lua", "Kết thúc Lua"]
        var allowed = Set(keys)
        for language in ["vi", "en", "zh-Hans"] {
            guard let path = Bundle.main.path(forResource: language, ofType: "lproj"),
                  let bundle = Bundle(path: path) else { continue }
            allowed.formUnion(keys.map { tr($0, bundle: bundle) })
        }
        return allowed
    }()

    static func text(_ lines: [String]) -> String {
        lines.prefix(100).compactMap { line -> String? in
            let fields = line.components(separatedBy: " · ")
            guard fields.count == 2, events.contains(fields[1]) else { return nil }
            // Reformat the timestamp instead of forwarding arbitrary stored text.
            guard let date = try? Date(fields[0], strategy: Date.FormatStyle(date: .numeric, time: .shortened)) else {
                return fields[1]
            }
            return date.formatted() + " · " + fields[1]
        }.joined(separator: "\n")
    }
}
