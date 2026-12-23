import Foundation

/// Luồng nhật ký engine qua Server-Sent Events — `GET /api/log/stream`.
///
/// Bản gốc: `web/log.js` mở `new EventSource("/api/log/stream")`, mỗi sự kiện `message` là một dòng nhật ký
/// (trang tự thêm "\n" nếu thiếu). XtouchPR giữ đúng dạng đó (mỗi dòng một sự kiện `message`), thêm sự kiện có tên
/// mà trình nhận chỉ dùng `onmessage` sẽ bỏ qua:
///   - `clear`   : nhật ký đã bị xoá kể từ lần gửi trước (trang xoá vùng hiển thị);
///   - `dropped` : số dòng đã bị đẩy khỏi bộ đệm trước khi kịp gửi (data = số dòng).
/// Khác bản gốc (ghi rõ, không giả tương thích): luồng BẮT BUỘC `Authorization: Bearer` như mọi route /api/*, nên
/// `EventSource` thuần (không gửi được header) nhận 401 — trang nhúng của XtouchPR đọc luồng bằng `fetch`.
///
/// Phần này thuần Foundation (test Linux: `tests/logstream`); phần mạng nằm ở `WebControl.swift`.
enum LogStream {
    /// Con trỏ đọc: `era` tăng mỗi lần nhật ký bị xoá; `total` = số dòng đã thêm trong era đó.
    struct Cursor: Equatable {
        var era: Int
        var total: Int
    }

    struct Delta: Equatable {
        var lines: [String]
        var dropped: Int
        var cleared: Bool
        var cursor: Cursor
    }

    /// Con trỏ khởi đầu cho một luồng mới: lần đọc đầu trả `backlog` dòng cuối hiện có (0 = chỉ dòng mới).
    static func start(lines: [String], total: Int, era: Int, backlog: Int) -> Cursor {
        let keep = min(max(0, backlog), lines.count, max(0, total))
        return Cursor(era: era, total: max(0, total - keep))
    }

    /// Phần mới kể từ con trỏ `c`. `lines` = bộ đệm hiện tại (cũ → mới, có trần); `total` = số dòng đã thêm trong
    /// `era` hiện tại (đếm cả dòng đã bị đẩy khỏi bộ đệm).
    static func delta(from c: Cursor, lines: [String], total: Int, era: Int) -> Delta {
        let total = max(0, total)
        let cleared = era != c.era || total < c.total     // total giảm = đã xoá mà era không đổi (phòng thủ)
        let seen = cleared ? 0 : c.total
        let fresh = total - seen
        let take = min(fresh, lines.count)
        return Delta(lines: Array(lines.suffix(take)), dropped: fresh - take, cleared: cleared,
                     cursor: Cursor(era: era, total: total))
    }

    /// Trần một dòng trong một sự kiện (byte UTF-8); dài hơn bị cắt + "…".
    static let maxLineBytes = 16 * 1024

    /// Một sự kiện SSE: các dòng văn bản (tách theo CRLF/CR/LF — ký tự xuống dòng không được nằm trong trường data)
    /// thành nhiều dòng `data:`; `name` (nếu có) thành dòng `event:`.
    static func event(_ text: String, name: String? = nil) -> Data {
        var out = ""
        if let name, !name.isEmpty, !name.contains(where: { $0 == "\n" || $0 == "\r" }) {
            out += "event: " + name + "\n"
        }
        for part in splitLines(text) { out += "data: " + part + "\n" }
        out += "\n"
        return Data(out.utf8)
    }

    /// Chú thích SSE (giữ kết nối, trình nhận bỏ qua).
    static func comment(_ text: String) -> Data {
        Data((": " + splitLines(text).joined(separator: " ") + "\n\n").utf8)
    }

    /// Mã hoá một Delta thành byte gửi đi. TỔNG (kể cả sự kiện `clear`/`dropped`) không quá `maxBytes` — trừ khi
    /// `maxBytes` nhỏ hơn chính phần điều khiển (khi đó chỉ gửi phần điều khiển). Dòng cũ nhất bị bỏ trước, cộng vào
    /// `dropped` (review Codex R15-09).
    static func encode(_ d: Delta, maxBytes: Int = 256 * 1024) -> Data {
        let clear = d.cleared ? event("", name: "clear") : Data()
        let reserve = event(String(Int.max), name: "dropped").count   // chỗ cho sự kiện dropped dài nhất
        let budget = maxBytes - clear.count - reserve
        var events: [Data] = []
        var size = 0
        var dropped = d.dropped
        // Dựng từ dòng MỚI nhất ngược lên để giữ phần mới khi vượt trần.
        var kept = 0
        for line in d.lines.reversed() {
            let e = event(clip(line))
            if size + e.count > budget { break }
            events.append(e); size += e.count; kept += 1
        }
        dropped += d.lines.count - kept
        var out = clear
        if dropped > 0 { out.append(event(String(dropped), name: "dropped")) }
        for e in events.reversed() { out.append(e) }
        return out
    }

    static func clip(_ line: String) -> String {
        guard line.utf8.count > maxLineBytes else { return line }
        var cut = ""
        var used = 0
        for ch in line {
            let n = String(ch).utf8.count
            if used + n > maxLineBytes - 3 { break }
            cut.append(ch); used += n
        }
        return cut + "…"
    }

    /// Tách theo CRLF, CR, LF (như bộ phân tích SSE). Chuỗi rỗng -> [""].
    static func splitLines(_ s: String) -> [String] {
        guard s.utf8.contains(where: { $0 == 10 || $0 == 13 }) else { return [s] }
        var parts: [String] = []
        var cur = ""
        var lastCR = false
        for u in s.unicodeScalars {
            if u == "\n" {
                if lastCR { lastCR = false; continue }
                parts.append(cur); cur = ""
            } else if u == "\r" {
                parts.append(cur); cur = ""; lastCR = true
            } else {
                lastCR = false
                cur.unicodeScalars.append(u)
            }
        }
        parts.append(cur)
        return parts
    }

    /// Đầu phản hồi luồng: KHÔNG có Content-Length (thân kết thúc khi đóng kết nối — `Connection: close`).
    static func head(cors: Bool) -> Data {
        let h = WebApiCompat.responseHead(200, "OK", contentType: "text/event-stream; charset=utf-8", bodyCount: nil,
                                          extra: ["X-Accel-Buffering": "no"], cors: cors)
        return Data(h.utf8)
    }

    /// `?last=` của luồng: số dòng cũ gửi kèm khi mở (mặc định 200, trần 1000 = trần bộ đệm engine).
    static func backlog(_ raw: String?) -> Int {
        guard let raw, let n = Int(raw.trimmingCharacters(in: .whitespaces)) else { return 200 }
        return min(max(0, n), 1000)
    }

    // Giới hạn phía server (WebControl.swift dùng).
    static let maxStreams = 4
    static let heartbeat: TimeInterval = 15
    static let maxLifetime: TimeInterval = 30 * 60
    static let maxInflight = 8      // số lần gửi chưa xác nhận; vượt = máy nhận quá chậm -> đóng luồng
    static let retryMillis = 2000
}

/// Tells the readers of the log (browsers, the log port) about new lines, at most three times a second. While no line comes, only the heartbeat runs, and nothing at all without a reader. Main thread.
final class LogFeed {
    static let shared = LogFeed()
    static let pause: TimeInterval = 0.3
    /// `beat`: nothing new, time to say that the connection is alive and to look whether it still may be open.
    typealias Reader = (_ beat: Bool) -> Void
    private var readers: [Int: Reader] = [:], number = 0, due = false, last = -1.0, heart: DispatchSourceTimer?
    var isIdle: Bool { readers.isEmpty && heart == nil }

    func add(_ read: @escaping Reader) -> Int {
        number += 1
        readers[number] = read
        if heart == nil {
            let t = DispatchSource.makeTimerSource(queue: .main)
            t.schedule(deadline: .now() + LogStream.heartbeat, repeating: LogStream.heartbeat, leeway: .seconds(1))
            t.setEventHandler { [weak self] in self?.tell(beat: true) }
            heart = t
            t.resume()
        }
        return number
    }
    func remove(_ id: Int) {
        readers[id] = nil
        if readers.isEmpty { heart?.cancel(); heart = nil }
    }
    /// The log has new lines or was cleared.
    func changed() {
        guard !readers.isEmpty, !due else { return }
        due = true
        let wait = max(0, last + Self.pause - ProcessInfo.processInfo.systemUptime)
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [self] in
            due = false; last = ProcessInfo.processInfo.systemUptime
            tell(beat: false)
        }
    }
    private func tell(beat: Bool) { for r in Array(readers.values) { r(beat) } }
}
