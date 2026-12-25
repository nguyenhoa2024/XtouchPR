import Foundation

/// Shared copy of the journal: only events defined by the app (all three languages), file and package names replaced by "…". Unknown lines are not exported. Test: tests/journal.
enum JournalExport {
    static let keys = ["Đã nén ZIP", "Đã giải nén ZIP", "Đã tạo mục", "Đã đổi tên", "Đã nhân bản", "Đã di chuyển mục",
                       "Đã xóa mục", "Đã tạo liên kết", "Đã nhập script", "Đã nhập tệp", "Đã lưu script", "Bắt đầu Lua",
                       "Bắt đầu OCR", "Không tìm thấy chữ", "Đã đọc ảnh", "Lỗi OCR",
                       "Lỗi Lua", "Kết thúc Lua", "Đã sao chép %ld mục", "Đã di chuyển %ld mục", "Đã xóa %ld mục", "Đã lưu %@", "Đã cài gói %@", "Đã tải %@"]

    /// Template -> expression matching the filled sentence, and how to rewrite it.
    struct Event {
        let match: NSRegularExpression?, shown: String?           // shown = nil: keep the sentence (only a count)
        init(_ template: String) {
            let p = NSRegularExpression.escapedPattern(for: template).replacingOccurrences(of: "%ld", with: "[0-9]+").replacingOccurrences(of: "%@", with: ".+")
            match = try? NSRegularExpression(pattern: "^" + p + "$", options: [.dotMatchesLineSeparators])
            shown = template.contains("%@") ? template.replacingOccurrences(of: "%@", with: "…") : nil
        }
        func rewrite(_ s: String) -> String? {
            guard match?.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil else { return nil }
            return shown ?? s
        }
    }
    private static let events: [Event] = {
        var all = Set(keys)
        for language in AppLanguage.allCases.map(\.rawValue) where language != "system" {
            guard let path = Bundle.main.path(forResource: language, ofType: "lproj"), let bundle = Bundle(path: path) else { continue }
            all.formUnion(keys.map { tr($0, bundle: bundle) })
        }
        // Templates without names first, so "saved script" is not taken for "saved %@".
        return all.map(Event.init).sorted { ($0.shown == nil ? 0 : 1) < ($1.shown == nil ? 0 : 1) }
    }()

    static func text(_ lines: [String]) -> String { text(lines, events: events) }
    static func text(_ lines: [String], events: [Event]) -> String {
        lines.prefix(100).compactMap { line -> String? in
            guard let cut = line.range(of: " · ") else { return nil }
            let stamp = String(line[..<cut.lowerBound]), body = String(line[cut.upperBound...])
            guard let shown = events.lazy.compactMap({ $0.rewrite(body) }).first else { return nil }
            // Reformat the timestamp instead of forwarding arbitrary stored text.
            guard let date = try? Date(stamp, strategy: Date.FormatStyle(date: .numeric, time: .shortened)) else { return shown }
            return date.formatted() + " · " + shown
        }.joined(separator: "\n")
    }
}
