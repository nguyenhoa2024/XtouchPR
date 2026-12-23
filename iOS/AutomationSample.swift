import Foundation

/// Mã Lua có sẵn của màn hình Tự động hóa: ví dụ ban đầu, nút Chụp màn hình, chạm nhanh. Chú thích và chuỗi in ra theo ngôn ngữ giao diện.
/// Foundation thuần — tests/autosample chạy ví dụ của cả ba ngôn ngữ trong engine thật.
enum AutomationSample {
    struct Words {
        var title, screen, found, missing, shot: String
        /// Bản gốc tiếng Việt: máy đã lưu nguyên ví dụ này (chưa sửa) thì được đổi sang ngôn ngữ hiện tại.
        static let original = Words(title: "Ví dụ đầy đủ API:", screen: "Màn hình: ", found: "Thấy trắng tại ", missing: "Không thấy", shot: "Ảnh: ")
        static var local: Words {
            Words(title: tr("Ví dụ đầy đủ API:"), screen: tr("Màn hình: "), found: tr("Thấy trắng tại "), missing: tr("Không thấy"), shot: tr("Ảnh: "))
        }
    }

    /// Chuỗi Lua một dòng trong nháy đơn; bản dịch chứa ký tự gì cũng không làm hỏng mã.
    static func quote(_ s: String) -> String {
        var out = "'"
        for c in s.unicodeScalars {
            switch c {
            case "'", "\\": out += "\\" + String(c)
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\0": out += "\\0"
            default: out.unicodeScalars.append(c)
            }
        }
        return out + "'"
    }

    static func example(_ w: Words) -> String {
        """
        -- \(w.title.split(whereSeparator: \.isNewline).joined(separator: " "))
        -- touch.tap(100, 200)            touch.swipe(100, 800, 100, 200, 400)
        -- key.press('HOME')              key.press('VOLUME_UP')
        local w, h = screen.snapshot()
        sys.log(\(quote(w.screen))..w..'x'..h)
        local x, y = screen.find_color(0xffffff, 90)
        if x ~= -1 then sys.log(\(quote(w.found))..x..','..y) else sys.log(\(quote(w.missing))) end
        sys.log('OCR: '..screen.ocr())
        sys.toast('XtouchPR automation')
        """
    }
    static func snapshot(_ w: Words) -> String { "local w,h=screen.snapshot() sys.log(\(quote(w.shot))..w..'x'..h)" }
    static let ocr = "sys.log('OCR: '..screen.ocr())"

    /// Toạ độ chạm nhanh: Double() nhận cả "nan", "inf" và số tràn (thành vô cực) nên phải kiểm hữu hạn.
    static func coordinate(_ text: String) -> Double? {
        guard let v = Double(text.trimmingCharacters(in: .whitespaces)), v.isFinite else { return nil }
        return v
    }
    static func tap(_ x: String, _ y: String) -> String? {
        guard let x = coordinate(x), let y = coordinate(y) else { return nil }
        return "touch.tap(\(x), \(y))"
    }
    /// Có ô đã gõ mà không phải toạ độ hợp lệ (ô còn trống chưa tính là sai).
    static func invalid(_ fields: String...) -> Bool {
        fields.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty && coordinate($0) == nil }
    }
}
