import Foundation

// Test thật (Linux) cho iOS/LogStream.swift: con trỏ nhật ký + mã hoá Server-Sent Events.
// Bộ phân tích SSE bên dưới viết theo đặc tả WHATWG (§9.2.6 "Interpreting an event stream") để kiểm byte gửi đi
// được trình duyệt hiểu đúng — không phải tái dùng code đang được kiểm.

let mocScriptLimit = 262_144
var failures = 0
func check(_ cond: Bool, _ name: String) {
    if !cond { failures += 1; print("FAIL: \(name)") }
}

struct SSEEvent: Equatable { var type: String; var data: String }

func parseSSE(_ bytes: Data) -> (events: [SSEEvent], retry: Int?, comments: Int) {
    let text = String(decoding: bytes, as: UTF8.self)
    var lines: [String] = []
    var cur = ""
    var lastCR = false
    for u in text.unicodeScalars {
        if u == "\n" { if lastCR { lastCR = false; continue }; lines.append(cur); cur = "" }
        else if u == "\r" { lines.append(cur); cur = ""; lastCR = true }
        else { lastCR = false; cur.unicodeScalars.append(u) }
    }
    // Dòng cuối chưa có ký tự kết thúc: đặc tả bỏ qua (chưa trọn).
    var events: [SSEEvent] = []
    var dataBuf = ""
    var typeBuf = ""
    var retry: Int?
    var comments = 0
    for line in lines {
        if line.isEmpty {
            if dataBuf.isEmpty { typeBuf = ""; continue }
            if dataBuf.hasSuffix("\n") { dataBuf.removeLast() }
            events.append(SSEEvent(type: typeBuf.isEmpty ? "message" : typeBuf, data: dataBuf))
            dataBuf = ""; typeBuf = ""
            continue
        }
        if line.hasPrefix(":") { comments += 1; continue }
        var field = line
        var value = ""
        if let c = line.firstIndex(of: ":") {
            field = String(line[..<c])
            value = String(line[line.index(after: c)...])
            if value.hasPrefix(" ") { value.removeFirst() }
        }
        switch field {
        case "event": typeBuf = value
        case "data": dataBuf += value + "\n"
        case "retry": if let n = Int(value) { retry = n }
        default: break
        }
    }
    return (events, retry, comments)
}

func messages(_ d: Data) -> [String] { parseSSE(d).events.filter { $0.type == "message" }.map(\.data) }

// --- start(): backlog
do {
    let lines = ["a", "b", "c"]
    check(LogStream.start(lines: lines, total: 3, era: 0, backlog: 2) == .init(era: 0, total: 1), "backlog 2 -> con trỏ 1")
    check(LogStream.start(lines: lines, total: 3, era: 0, backlog: 0) == .init(era: 0, total: 3), "backlog 0 -> chỉ dòng mới")
    check(LogStream.start(lines: lines, total: 3, era: 0, backlog: 99) == .init(era: 0, total: 0), "backlog lớn hơn bộ đệm")
    check(LogStream.start(lines: lines, total: 1500, era: 2, backlog: 200) == .init(era: 2, total: 1497), "bộ đệm đã cắt: backlog ≤ số dòng có")
    check(LogStream.start(lines: [], total: 0, era: 0, backlog: -5) == .init(era: 0, total: 0), "backlog âm")
    let c = LogStream.start(lines: lines, total: 3, era: 0, backlog: 2)
    let d = LogStream.delta(from: c, lines: lines, total: 3, era: 0)
    check(d.lines == ["b", "c"] && d.dropped == 0 && !d.cleared, "lần đọc đầu trả backlog")
}

// --- delta(): dòng mới, không trùng, không mất
do {
    var buf: [String] = []
    var total = 0
    func push(_ s: [String]) { buf += s; total += s.count; if buf.count > 5 { buf.removeFirst(buf.count - 5) } }
    var c = LogStream.start(lines: buf, total: total, era: 0, backlog: 0)
    var got: [String] = []
    for round in 0..<20 {
        push((0..<(round % 3)).map { "r\(round)-\($0)" })
        let d = LogStream.delta(from: c, lines: buf, total: total, era: 0)
        check(d.dropped == 0 && !d.cleared, "vòng \(round): không mất")
        got += d.lines; c = d.cursor
    }
    let expected = (0..<20).flatMap { r in (0..<(r % 3)).map { "r\(r)-\($0)" } }
    check(got == expected, "ghép các delta = đúng thứ tự, không trùng")
    let idle = LogStream.delta(from: c, lines: buf, total: total, era: 0)
    check(idle.lines.isEmpty && idle.dropped == 0 && idle.cursor == c, "không có dòng mới -> rỗng")
    check(LogStream.encode(idle).isEmpty, "rỗng -> không gửi byte")

    // Tràn bộ đệm: 12 dòng mới, bộ đệm 5 -> 5 dòng + dropped 7
    push((0..<12).map { "o\($0)" })
    let over = LogStream.delta(from: c, lines: buf, total: total, era: 0)
    check(over.lines == ["o7", "o8", "o9", "o10", "o11"] && over.dropped == 7, "tràn: giữ phần mới, báo số dòng mất")
    let ev = parseSSE(LogStream.encode(over)).events
    check(ev.first == SSEEvent(type: "dropped", data: "7"), "sự kiện dropped=7 đứng trước")
    check(ev.dropFirst().map(\.data) == ["o7", "o8", "o9", "o10", "o11"], "các dòng còn lại đúng thứ tự")
    c = over.cursor

    // Xoá nhật ký: era tăng, total về 0
    let cleared = LogStream.delta(from: c, lines: [], total: 0, era: 1)
    check(cleared.cleared && cleared.lines.isEmpty && cleared.dropped == 0, "xoá -> cleared, không dòng")
    check(parseSSE(LogStream.encode(cleared)).events == [SSEEvent(type: "clear", data: "")], "xoá -> đúng 1 sự kiện clear (data rỗng vẫn phát)")
    let after = LogStream.delta(from: cleared.cursor, lines: ["n1", "n2"], total: 2, era: 1)
    check(after.lines == ["n1", "n2"] && !after.cleared, "sau xoá đọc tiếp bình thường")
    // Xoá rồi ghi nhiều trước khi luồng kịp đọc
    let fast = LogStream.delta(from: after.cursor, lines: ["x1", "x2", "x3"], total: 3, era: 2)
    check(fast.cleared && fast.lines == ["x1", "x2", "x3"] && fast.dropped == 0, "xoá + ghi giữa 2 nhịp")
    let fastEv = parseSSE(LogStream.encode(fast)).events
    check(fastEv.first?.type == "clear" && fastEv.dropFirst().map(\.data) == ["x1", "x2", "x3"], "clear đứng trước dòng mới")
    // total giảm cùng era (phòng thủ) -> coi như xoá
    let weird = LogStream.delta(from: .init(era: 2, total: 10), lines: ["y"], total: 1, era: 2)
    check(weird.cleared && weird.lines == ["y"], "total giảm -> cleared")
}

// --- event(): mỗi dòng nhật ký = 1 sự kiện message; xuống dòng bên trong được giữ
do {
    for s in ["", "abc", " lead", "a\nb", "a\r\nb", "a\rb", "x\n", "\n\n", "tiếng Việt ✓ ⛔︎ 中文", "data: inj\n\nevent: clear", ":colon"] {
        let ev = parseSSE(LogStream.event(s)).events
        let want = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        check(ev == [SSEEvent(type: "message", data: want)], "event round-trip \(s.debugDescription)")
    }
    // Không thể chèn sự kiện giả bằng nội dung nhật ký
    let inj = parseSSE(LogStream.event("ok\n\nevent: clear\ndata: x")).events
    check(inj.count == 1 && inj[0].type == "message", "nội dung có dòng trống không tách thành sự kiện khác")
    check(parseSSE(LogStream.event("v", name: "bad\nname")).events == [SSEEvent(type: "message", data: "v")], "tên sự kiện có xuống dòng bị bỏ")
    check(parseSSE(LogStream.comment("ping")).events.isEmpty && parseSSE(LogStream.comment("a\nb")).comments == 1, "comment không phát sự kiện")
}

// --- encode(): trần byte giữ phần MỚI, dòng quá dài bị cắt
do {
    let many = (0..<100).map { String(repeating: "z", count: 100) + "\($0)" }
    let d = LogStream.Delta(lines: many, dropped: 3, cleared: false, cursor: .init(era: 0, total: 100))
    let out = LogStream.encode(d, maxBytes: 2_000)
    check(out.count <= 2_000, "trần byte tính cả sự kiện điều khiển (\(out.count))")
    // Có cả clear + dropped, dòng lấp gần đầy: tổng vẫn ≤ trần (R15-09)
    for cap in [300, 777, 1_024, 4_096] {
        let full = LogStream.Delta(lines: many, dropped: 123_456_789, cleared: true, cursor: .init(era: 1, total: 100))
        let o = LogStream.encode(full, maxBytes: cap)
        let ev = parseSSE(o).events
        check(o.count <= cap, "clear + dropped + dòng ≤ trần \(cap) (\(o.count))")
        check(ev.first?.type == "clear" && ev.dropFirst().first?.type == "dropped", "thứ tự clear rồi dropped (trần \(cap))")
        let kept = ev.filter { $0.type == "message" }.count
        check(ev.dropFirst().first?.data == String(123_456_789 + 100 - kept), "dropped cộng dòng bị cắt (trần \(cap))")
    }
    let ev = parseSSE(out).events
    let msgs = ev.filter { $0.type == "message" }.map(\.data)
    check(!msgs.isEmpty && msgs.last == many.last, "giữ dòng mới nhất")
    check(Array(many.suffix(msgs.count)) == msgs, "giữ một đoạn liên tục cuối")
    check(ev.first == SSEEvent(type: "dropped", data: String(3 + 100 - msgs.count)), "dropped cộng phần bị cắt vì trần")

    let long = String(repeating: "é", count: LogStream.maxLineBytes)   // 2 byte/ký tự -> gấp đôi trần
    let clipped = LogStream.clip(long)
    check(clipped.utf8.count <= LogStream.maxLineBytes && clipped.hasSuffix("…"), "dòng dài bị cắt ≤ trần + …")
    check(LogStream.clip("ngắn") == "ngắn", "dòng ngắn giữ nguyên")
    let emoji = String(repeating: "👍🏽", count: LogStream.maxLineBytes)
    check(LogStream.clip(emoji).utf8.count <= LogStream.maxLineBytes, "cắt không vỡ ký tự ghép")
    check(messages(LogStream.encode(.init(lines: [long], dropped: 0, cleared: false, cursor: .init(era: 0, total: 1))))
            == [clipped], "encode dùng bản đã cắt")
}

// --- head(): không Content-Length, đúng kiểu, CORS theo cờ
do {
    let h = String(decoding: LogStream.head(cors: false), as: UTF8.self)
    check(h.hasPrefix("HTTP/1.1 200 OK\r\n") && h.hasSuffix("\r\n\r\n"), "dòng trạng thái + kết thúc header")
    check(h.contains("Content-Type: text/event-stream; charset=utf-8\r\n"), "Content-Type SSE")
    check(!h.lowercased().contains("content-length"), "không Content-Length")
    check(h.contains("Cache-Control: no-store\r\n") && h.contains("Connection: close\r\n"), "no-store + close")
    check(h.contains("X-Accel-Buffering: no\r\n"), "tắt đệm proxy")
    check(!h.contains("Access-Control") && String(decoding: LogStream.head(cors: true), as: UTF8.self).contains("Access-Control-Allow-Origin: *"), "CORS theo cờ")
    let normal = WebApiCompat.responseHead(200, "OK", contentType: "text/plain", bodyCount: 7)
    check(normal.contains("Content-Length: 7\r\n"), "phản hồi thường vẫn có Content-Length")
}

// --- backlog(?last=)
check(LogStream.backlog(nil) == 200 && LogStream.backlog("x") == 200, "last mặc định 200")
check(LogStream.backlog("0") == 0 && LogStream.backlog(" 50 ") == 50, "last hợp lệ")
check(LogStream.backlog("-3") == 0 && LogStream.backlog("999999") == 1000, "last bị kẹp 0…1000")

// --- splitLines
check(LogStream.splitLines("") == [""] && LogStream.splitLines("a\r\n\nb\r") == ["a", "", "b", ""], "splitLines CRLF/LF/CR")

print(failures == 0 ? "LOGSTREAM OK" : "LOGSTREAM FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
