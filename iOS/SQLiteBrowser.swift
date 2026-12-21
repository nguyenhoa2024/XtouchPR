import Foundation

/// Lõi Swift của trình xem SQLite CHỈ ĐỌC (tương đương "Database Viewer"/"SQLite Database" của XXTExplorer gốc:
/// XXTESQLiteDatabaseManager — getAllTables, PRAGMA table_info, SELECT * FROM). Gọi iOS/SQLiteBrowse.c (khai báo qua
/// Bridge.h) và giải mã JSON nó trả về. Không SwiftUI — test thật trên Linux (tests/sqlitebrowser/main.swift).
/// Khác gốc: gốc nạp TOÀN BỘ bảng một lần (SELECT * FROM %@); bản này đọc theo trang (LIMIT/OFFSET) để bảng lớn không
/// làm cạn bộ nhớ, và mở CSDL chỉ đọc (không khoá/không ghi, có dự phòng immutable cho CSDL WAL).
enum SQLiteBrowser {
    /// Lỗi đọc CSDL. `detail` là thông báo của lớp C (tiếng Việt, có thể kèm thông báo hệ thống/SQLite bằng tiếng Anh) —
    /// giao diện hiển thị một tiêu đề đã bản địa hoá + `detail` nguyên văn.
    struct Failure: Error, Equatable {
        let detail: String
        /// Lời gọi bị ngắt bởi token huỷ (Task bị huỷ) — không phải lỗi để hiển thị.
        var cancelled: Bool { detail == "đã huỷ" }
    }

    /// Lỗi do huỷ (token C hoặc Task đã huỷ trước/sau khi chạy) — giao diện bỏ qua, không hiện.
    static func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? Failure)?.cancelled == true
    }

    struct Table: Identifiable, Equatable {
        let name: String
        /// Số dòng; nil khi chưa/không đếm (danh sách nhanh, hết ngân sách, lỗi) — bảng vẫn mở được.
        let rows: Int64?
        /// Đếm dừng ở trần (100 000): số thật ≥ `rows`.
        var atLeast = false
        /// Định danh theo BYTE UTF-8: SQLite phân biệt "é" dựng sẵn với "e"+dấu kết hợp, còn `String ==` coi là một (R17-08).
        var id: [UInt8] { Array(name.utf8) }
    }

    /// immutable: CSDL chỉ mở được ở chế độ bất biến (thư mục không ghi được) — thay đổi chưa gộp từ -wal có thể
    /// không hiện; giao diện phải báo (review Codex R16-06).
    struct Listing: Equatable {
        let tables: [Table]
        let immutable: Bool
    }

    struct Column: Identifiable, Equatable {
        let name: String
        let type: String
        let notNull: Bool
        /// Vị trí trong khoá chính (1…), 0 = không thuộc khoá chính (như PRAGMA table_info).
        let primaryKey: Int
        /// Cột sinh (GENERATED … VIRTUAL/STORED) — có trong SELECT * nên có trong lưới (PRAGMA table_xinfo).
        var generated = false
        var id: [UInt8] { Array(name.utf8) }
    }

    struct Schema: Equatable {
        let columns: [Column]
        let immutable: Bool
    }

    enum Cell: Equatable {
        case null
        case integer(String)
        case real(String)
        /// cut = lớp C đã cắt văn bản ở 2000 byte (không vỡ ký tự).
        case text(String, cut: Bool)
        /// count = tổng số byte; head = hex của tối đa 16 byte đầu.
        case blob(count: Int, head: String)

        /// Chuỗi một dòng cho lưới (không bản địa hoá — dạng kỹ thuật như trình xem CSDL thông thường).
        var display: String {
            switch self {
            case .null: return "NULL"
            case .integer(let s), .real(let s): return s
            case .text(let s, let cut):
                let line = s.replacingOccurrences(of: "\r\n", with: "⏎").replacingOccurrences(of: "\n", with: "⏎")
                    .replacingOccurrences(of: "\r", with: "⏎").replacingOccurrences(of: "\t", with: "⇥")
                return cut ? line + "…" : line
            case .blob(let count, let head):
                return "BLOB \(count) B" + (head.isEmpty ? "" : " · " + head + (count > head.count / 2 ? "…" : ""))
            }
        }

        /// Nội dung đầy đủ để xem/sao chép (văn bản giữ nguyên xuống dòng).
        var full: String {
            switch self {
            case .text(let s, _): return s
            default: return display
            }
        }
    }

    struct Page: Equatable {
        let columns: [String]
        let rows: [[Cell]]
        /// Còn dòng sau trang này (trang có thể NGẮN hơn pageSize — lật theo số dòng thực nhận).
        let more: Bool
        let offset: Int64
        var immutable = false
        /// Trang dừng GIỮA CHỪNG vì lỗi (ô quá lớn, hết hạn/ngân sách, tệp hỏng…): các dòng trước đó vẫn trả, kèm nguyên
        /// nhân — trình xem hiện cảnh báo, không im lặng (R18-09). nil = trang đầy đủ.
        var warning: String? = nil
    }

    /// Token huỷ của lớp C (MocSqlCancel, atomic): `cancel()` từ luồng bất kỳ ngắt truy vấn đang chạy qua progress
    /// handler. Lớp giữ token sống tới khi mọi bên (công việc + trình xử lý huỷ) xong — giải phóng ở deinit.
    final class Cancel: @unchecked Sendable {
        fileprivate let raw: OpaquePointer?
        init() { raw = moc_sqlite_cancel_new() }
        func cancel() { moc_sqlite_cancel(raw) }
        deinit { moc_sqlite_cancel_free(raw) }
    }

    /// Chạy `work` ngoài luồng chính; Task bị huỷ (SwiftUI `.task(id:)` đổi id / rời màn) -> token huỷ ngắt truy vấn
    /// đang chạy thay vì để nó chạy tiếp vô ích chồng lên truy vấn mới (review Codex R16-10).
    /// Task đã huỷ TRƯỚC khi chạy -> không dựng việc nền; huỷ trong lúc chạy mà truy vấn nhỏ kịp xong -> vẫn ném
    /// `CancellationError` (kết quả cũ không được dùng) — R17-06.
    static func run<T: Sendable>(_ work: @escaping @Sendable (Cancel) throws -> T) async throws -> T {
        try Task.checkCancellation()
        let token = Cancel()
        let value = try await withTaskCancellationHandler {
            try await Task.detached(priority: .userInitiated) { try work(token) }.value
        } onCancel: {
            token.cancel()
        }
        try Task.checkCancellation()
        return value
    }

    /// Gộp số dòng (lượt 2) vào danh sách đang hiện (lượt 1) theo byte tên — tệp có thể đổi giữa hai lượt: bảng mới
    /// chờ làm mới, bảng đã mất giữ "chưa đếm".
    static func merged(_ shown: [Table], with counted: [Table]) -> [Table] {
        let byID = Dictionary(counted.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return shown.map { byID[$0.id] ?? $0 }
    }

    /// Thông báo lỗi để hiển thị.
    static func message(_ error: Error) -> String {
        (error as? Failure)?.detail ?? error.localizedDescription
    }

    /// Số dòng mỗi trang của giao diện (lớp C chặn trần 500).
    static let pageSize = 100

    // MARK: - Gọi lớp C (mỗi lời gọi tự mở/đóng CSDL; chạy ngoài luồng chính)

    /// counts = false: chỉ tên (nhanh); true: kèm số dòng đếm có chặn (≤ 100 000, chung hạn thời gian).
    static func tables(_ path: String, counts: Bool, cancel: Cancel? = nil) throws -> Listing {
        try decodeListing(call { moc_sqlite_tables(path, counts ? 1 : 0, cancel?.raw, $0, $1) })
    }

    static func columns(_ path: String, table: String, cancel: Cancel? = nil) throws -> Schema {
        try decodeSchema(call { moc_sqlite_columns(path, table, cancel?.raw, $0, $1) })
    }

    static func page(_ path: String, table: String, offset: Int64, limit: Int = pageSize, cancel: Cancel? = nil) throws -> Page {
        let start = max(0, offset)
        return try decodePage(call { moc_sqlite_rows(path, table, start, Int32(clamping: limit), cancel?.raw, $0, $1) },
                              offset: start)
    }

    private static func call(_ body: (UnsafeMutablePointer<CChar>, Int) -> UnsafeMutablePointer<CChar>?) throws -> Data {
        var err = [CChar](repeating: 0, count: 512)
        let out = err.withUnsafeMutableBufferPointer { body($0.baseAddress!, $0.count) }
        guard let out else {
            let detail = err.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
            throw Failure(detail: detail)
        }
        defer { moc_sqlite_free(out) }
        return Data(bytes: out, count: strlen(out))
    }

    // MARK: - Giải mã JSON của SQLiteBrowse.c (định dạng trong SQLiteBrowse.h)

    private static func json(_ data: Data) throws -> Any {
        do { return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) }
        catch { throw Failure(detail: "JSON: \(error.localizedDescription)") }
    }

    private static func bad(_ what: String) -> Failure { Failure(detail: "JSON sai định dạng: \(what)") }

    private static func int64(_ v: Any?) -> Int64? {
        switch v {
        case let n as Int: return Int64(n)
        case let n as Int64: return n
        case let n as NSNumber: return n.int64Value
        default: return nil
        }
    }

    static func decodeListing(_ data: Data) throws -> Listing {
        guard let o = try json(data) as? [String: Any], let arr = o["tables"] as? [[String: Any]] else { throw bad("tables") }
        let tables: [Table] = try arr.map { t in
            guard let name = t["name"] as? String, let rows = int64(t["rows"]) else { throw bad("table") }
            return Table(name: name, rows: rows >= 0 ? rows : nil, atLeast: rows >= 0 && int64(t["atleast"]) == 1)
        }
        return Listing(tables: tables, immutable: int64(o["immutable"]) == 1)
    }

    static func decodeSchema(_ data: Data) throws -> Schema {
        guard let o = try json(data) as? [String: Any], let arr = o["columns"] as? [[String: Any]] else { throw bad("columns") }
        let cols: [Column] = try arr.map { c in
            guard let name = c["name"] as? String, let type = c["type"] as? String,
                  let nn = int64(c["notnull"]), let pk = int64(c["pk"]) else { throw bad("column") }
            return Column(name: name, type: type, notNull: nn != 0, primaryKey: Int(clamping: pk),
                          generated: int64(c["generated"]) == 1)
        }
        return Schema(columns: cols, immutable: int64(o["immutable"]) == 1)
    }

    static func decodePage(_ data: Data, offset: Int64) throws -> Page {
        guard let o = try json(data) as? [String: Any], let cols = o["columns"] as? [String],
              let rows = o["rows"] as? [[Any]], let more = o["more"] as? Bool else { throw bad("rows") }
        let cells: [[Cell]] = try rows.map { r in
            guard r.count == cols.count else { throw bad("row width") }
            return try r.map(decodeCell)
        }
        return Page(columns: cols, rows: cells, more: more, offset: offset, immutable: int64(o["immutable"]) == 1,
                    warning: (o["warning"] as? String).flatMap { $0.isEmpty ? nil : $0 })
    }

    static func decodeCell(_ v: Any) throws -> Cell {
        if v is NSNull { return .null }
        guard let a = v as? [Any], let tag = a.first as? String, a.count >= 2, let s = a[1] as? String else { throw bad("cell") }
        switch tag {
        case "i": return .integer(s)
        case "r": return .real(s)
        case "t": return .text(s, cut: a.count >= 3 && int64(a[2]) == 1)
        case "b":
            guard a.count >= 3, let n = Int(s), n >= 0, let head = a[2] as? String else { throw bad("blob") }
            return .blob(count: n, head: head)
        default: throw bad("cell tag")
        }
    }
}
