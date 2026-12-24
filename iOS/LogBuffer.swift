import Foundation

/// Các dòng nhật ký giữ trong bộ nhớ: có trần số dòng VÀ trần dung lượng (script ghi vài nghìn dòng dài vài MiB sẽ làm máy 2 GB hết bộ nhớ). Test: tests/logbuffer.
struct LogBuffer {
    static let maxLine = 256 << 10
    let maxLines: Int, maxBytes: Int
    private(set) var lines: [String] = []
    private var bytes = 0

    init(maxLines: Int, maxBytes: Int = 8 << 20) { self.maxLines = maxLines; self.maxBytes = maxBytes }

    mutating func append(_ more: [String]) {
        lines.append(contentsOf: more)
        for l in more { bytes += l.utf8.count }
        var drop = max(0, lines.count - maxLines), cut = 0
        for i in 0 ..< drop { cut += lines[i].utf8.count }
        while bytes - cut > maxBytes, drop < lines.count - 1 { cut += lines[drop].utf8.count; drop += 1 }        // dòng mới nhất luôn còn
        if drop > 0 { lines.removeFirst(drop); bytes -= cut }
    }
    mutating func removeAll() { lines = []; bytes = 0 }

    /// A line as a row of a list shows it: laying out a picture that a script logged as 200 KB of base64 would stop the interface, and nobody reads it there. The log itself keeps the line.
    static func row(_ s: String, limit: Int = 4000) -> String {
        let n = s.utf8.count
        return n <= limit ? s : String(s.prefix(limit / 2)) + String(format: tr("… (đã cắt, dài %ld byte)"), n)
    }

    /// Chuỗi C của engine -> một dòng, tối đa `maxLine` byte: phần thừa được bỏ TRƯỚC khi tạo String, cắt đúng ranh giới ký tự và ghi rõ.
    static func line(_ c: UnsafePointer<CChar>, limit: Int = maxLine) -> String {
        let n = strlen(c)
        guard n > limit else { return String(cString: c) }
        var end = limit
        while end > 0, UInt8(bitPattern: c[end]) & 0xC0 == 0x80 { end -= 1 }
        let head = c.withMemoryRebound(to: UInt8.self, capacity: end) { String(decoding: UnsafeBufferPointer(start: $0, count: end), as: UTF8.self) }
        return head + String(format: tr("… (đã cắt, dài %ld byte)"), n)
    }
}
