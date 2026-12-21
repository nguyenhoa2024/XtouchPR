import Foundation

/// Sinh mã Lua từ điểm/vùng chọn trong Công cụ ảnh — tương ứng bộ chọn + snippets gốc
/// ("touch.tap(x, y)", "screen.is_colors(poscolors, 90)", "x, y = screen.find_color(poscolors, 90[, rect])",
/// "results = screen.find_color(poscolors, 90[, rect])", "text = screen.ocr_text(rect)").
/// Toạ độ là pixel ảnh; mã sinh ra dùng đúng chữ ký engine XtouchPR đang hỗ trợ (xem AutoBridge.c).
/// Dạng nhiều kết quả `{find_all = true, ...}` là chữ ký engine XtouchPR — CHƯA XÁC MINH khớp máy gốc.
enum PickerCode {
    struct Point: Equatable { let x: Int; let y: Int; let rgb: UInt32 }
    struct Rect: Equatable { let left: Int; let top: Int; let right: Int; let bottom: Int }

    enum Kind: String, CaseIterable {
        case tap, getColor, isColors, ifIsColors, findColor, findTap, findAll, ocrRect, rect
    }

    /// Trần số điểm trong danh sách đa điểm (giữ mã sinh ra gọn, khớp giới hạn đọc điểm của engine).
    static let maxPoints = 64

    static func hex(_ rgb: UInt32) -> String { String(format: "0x%06x", rgb & 0xFF_FFFF) }

    static func poscolors(_ points: [Point], findAll: Bool = false) -> String {
        var lines = ["{"]
        if findAll { lines.append("\tfind_all = true, max_results = 100,") }
        lines += points.map { "\t{\($0.x), \($0.y), \(hex($0.rgb))}," }
        lines.append("}")
        return lines.joined(separator: "\n")
    }

    static func rectArgs(_ r: Rect) -> String { "\(r.left), \(r.top), \(r.right), \(r.bottom)" }

    /// Vùng chuẩn hoá từ hai góc bất kỳ (gồm cả biên).
    static func rect(_ a: (x: Int, y: Int), _ b: (x: Int, y: Int)) -> Rect {
        Rect(left: min(a.x, b.x), top: min(a.y, b.y), right: max(a.x, b.x), bottom: max(a.y, b.y))
    }

    /// Thêm điểm vào danh sách đa điểm: bỏ trùng toạ độ (thay màu mới), tối đa `maxPoints` — đầy thì trả nil.
    static func adding(_ p: Point, to list: [Point]) -> [Point]? {
        if let i = list.firstIndex(where: { $0.x == p.x && $0.y == p.y }) {
            var copy = list; copy[i] = p; return copy
        }
        guard list.count < maxPoints else { return nil }
        return list + [p]
    }

    /// Mã Lua cho `kind`; nil khi thiếu dữ liệu (chưa có điểm / chưa có vùng). `similarity` 1...100.
    static func code(_ kind: Kind, points: [Point], rect: Rect?, similarity: Int = 90) -> String? {
        let sim = min(100, max(1, similarity))
        let region = rect.map { ", " + rectArgs($0) } ?? ""
        switch kind {
        case .tap:
            guard let p = points.last else { return nil }
            return "touch.tap(\(p.x), \(p.y))"
        case .getColor:
            guard let p = points.last else { return nil }
            return "if screen.get_color(\(p.x), \(p.y)) == \(hex(p.rgb)) then\n\t\nend"
        case .isColors:
            guard !points.isEmpty else { return nil }
            return "screen.is_colors(\(poscolors(points)), \(sim))"
        case .ifIsColors:
            guard !points.isEmpty else { return nil }
            return "if screen.is_colors(\(poscolors(points)), \(sim)) then\n\t\nend"
        case .findColor:          // CHỈ tìm — không sinh thao tác chạm (R12-07)
            guard !points.isEmpty else { return nil }
            return "local x, y = screen.find_color(\(poscolors(points)), \(sim)\(region))\nif x ~= -1 then\n\t\nend"
        case .findTap:            // tìm rồi chạm — mục menu riêng, ghi rõ có touch.tap
            guard !points.isEmpty else { return nil }
            return "local x, y = screen.find_color(\(poscolors(points)), \(sim)\(region))\nif x ~= -1 then\n\ttouch.tap(x, y)\nend"
        case .findAll:
            guard !points.isEmpty else { return nil }
            return "local results = screen.find_color(\(poscolors(points, findAll: true)), \(sim)\(region))\nfor _, p in ipairs(results) do\n\tprint(p[1], p[2])\nend"
        case .ocrRect:
            guard let rect else { return nil }
            return "local text = screen.ocr_text(\(rectArgs(rect)))"
        case .rect:
            guard let rect else { return nil }
            return rectArgs(rect)
        }
    }
}
