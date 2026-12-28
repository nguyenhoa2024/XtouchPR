import SwiftUI

/// Trình xem SQLite CHỈ ĐỌC — tương đương "Database Viewer" của XXTExplorer gốc (danh sách bảng `getAllTables` →
/// lưới dữ liệu `columnNameInColumn:`/`contentAtRow:`). Lõi ở SQLiteBrowser.swift + SQLiteBrowse.c.
/// Khác gốc (có chủ đích): đọc theo trang 100 dòng thay vì nạp cả bảng; thêm chế độ "Cấu trúc" (PRAGMA table_xinfo mà gốc
/// chỉ dùng để lấy tên cột); không có chức năng sửa/xoá dòng (gốc cũng không có).
/// Mọi lần đọc chạy ngoài luồng chính qua `SQLiteBrowser.run` — rời màn / làm mới / lật trang huỷ truy vấn cũ ngay
/// (token huỷ của lớp C), không để nó chạy tới hạn 4 s chồng lên truy vấn mới.
struct SQLiteViewer: View {
    let url: URL
    @State private var tables: [SQLiteBrowser.Table] = []
    @State private var immutable = false
    @State private var failure: String?
    @State private var loading = true
    /// Danh sách tên đã hiện; số dòng đang được đếm (có chặn) ở lượt thứ hai.
    @State private var counting = false
    @State private var reload = 0
    @State private var named = -1                               // the `reload` round whose table names are loaded
    @State private var tallied = -1                             // the `reload` round whose rows are counted

    var body: some View {
        List {
            if loading {
                HStack { Spacer(); ProgressView(); Spacer() }
            } else if let failure {
                SQLiteFailure(detail: failure) { reload += 1 }
            } else if tables.isEmpty {
                Text(tr("Cơ sở dữ liệu không có bảng nào.")).foregroundColor(.secondary)
                if immutable { SQLiteImmutableNote() }      // ảnh chụp có thể thiếu bảng còn trong -wal (R17-09)
            } else {
                Section(header: Text(String(format: tr("%lld bảng"), tables.count)), footer: footer) {
                    ForEach(tables) { t in
                        NavigationLink { SQLiteTableView(url: url, table: t) } label: {
                            HStack {
                                Label(t.name, systemImage: "tablecells")
                                Spacer()
                                if t.rows == nil && counting {
                                    ProgressView().accessibilityLabel(tr("Đang đếm số dòng"))
                                } else {
                                    Text(SQLiteViewer.rowsText(t)).font(.footnote).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(url.lastPathComponent)
        .toolbar {
            Button { reload += 1 } label: { Image(systemName: "arrow.clockwise") }.barItem()
                .accessibilityLabel(tr("Làm mới")).disabled(loading)
        }
        .task(id: reload) { await load() }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(tr("Chỉ đọc — trình xem không ghi vào cơ sở dữ liệu."))
            if immutable { SQLiteImmutableNote() }
        }
    }

    /// "1 234 dòng", "≥ 100000 dòng" (đếm dừng ở trần), "?" (không đếm được trong ngân sách/hạn thời gian).
    static func rowsText(_ t: SQLiteBrowser.Table) -> String {
        guard let n = t.rows else { return "?" }
        return String(format: t.atLeast ? tr("≥ %lld dòng") : tr("%lld dòng"), n)
    }

    /// Lượt 1: chỉ tên bảng (nhanh, hiện ngay). Lượt 2: đếm có chặn (≤ 100 000/bảng, chung ngân sách + hạn 4 s) —
    /// CSDL lớn không làm màn hình trống tới khi đếm xong (review Codex R16-05).
    /// Back from a table: `.task` runs again but the list, scroll position and counts are kept; only an interrupted count resumes.
    private func load() async {
        let path = url.path, round = reload
        if named != round {
            loading = true
            counting = false
            failure = nil
            do {
                let names = try await SQLiteBrowser.run { try SQLiteBrowser.tables(path, counts: false, cancel: $0) }
                guard !Task.isCancelled else { return }
                tables = names.tables
                immutable = names.immutable
                named = round
            } catch {
                guard !Task.isCancelled, !SQLiteBrowser.isCancellation(error) else { return }
                tables = []
                immutable = false
                failure = SQLiteBrowser.message(error)
                loading = false
                return
            }
            loading = false
        }
        guard !tables.isEmpty, tallied != round else { return }
        counting = true
        let counted = try? await SQLiteBrowser.run { try SQLiteBrowser.tables(path, counts: true, cancel: $0) }
        guard !Task.isCancelled else { return }
        if let counted {
            tables = SQLiteBrowser.merged(tables, with: counted.tables)
            immutable = immutable || counted.immutable
        }
        tallied = round
        counting = false
    }
}

/// CSDL chỉ mở được ở chế độ bất biến (thư mục chứa không ghi được nên SQLite không dựng được -shm): thay đổi còn nằm
/// trong tệp -wal chưa gộp có thể không hiện (review Codex R16-06).
private struct SQLiteImmutableNote: View {
    var body: some View {
        Label(tr("Mở ở chế độ bất biến vì thư mục chứa không ghi được — thay đổi chưa gộp từ tệp -wal có thể không hiện."),
              systemImage: "exclamationmark.triangle")
            .font(.footnote).foregroundColor(AppTheme.warn)
    }
}

/// Lỗi đọc: tiêu đề đã bản địa hoá + chi tiết nguyên văn của lớp C + nút thử lại.
private struct SQLiteFailure: View {
    let detail: String
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("Không đọc được cơ sở dữ liệu")).foregroundColor(.red)
            Text(detail).font(.footnote).foregroundColor(.secondary).textSelection(.enabled)
            Button(tr("Làm mới"), action: retry).buttonStyle(.borderless)
        }
    }
}

struct SQLiteTableView: View {
    let url: URL
    let table: SQLiteBrowser.Table

    private enum Mode: Hashable { case data, schema }
    private struct Load: Equatable { let mode: Mode; let offset: Int64; let reload: Int }
    private struct Picked: Identifiable {
        let id = UUID()
        let column: String
        let row: Int64
        let cell: SQLiteBrowser.Cell
    }

    @State private var mode = Mode.data
    @State private var offset: Int64 = 0
    /// Offset các trang đã qua (cho "Trang trước"): trang có thể ngắn hơn pageSize khi dữ liệu lớn (SQLiteBrowse.h).
    @State private var history: [Int64] = []
    @State private var reload = 0
    @State private var page: SQLiteBrowser.Page?
    @State private var columns: [SQLiteBrowser.Column]?
    @State private var failure: String?
    @State private var loading = false
    @State private var immutable = false
    @State private var picked: Picked?

    private static let cellWidth: CGFloat = 160
    private static let indexWidth: CGFloat = 56

    var body: some View {
        VStack(spacing: 0) {
            Picker(tr("Chế độ xem"), selection: $mode) {
                Text(tr("Dữ liệu")).tag(Mode.data)
                Text(tr("Cấu trúc")).tag(Mode.schema)
            }
            .pickerStyle(.segmented).padding(.horizontal).padding(.vertical, 8)
            if immutable {
                SQLiteImmutableNote().frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.bottom, 8)
            }
            Divider()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            if mode == .data, failure == nil, let page, page.offset == offset, let w = page.warning {
                Label(String(format: tr("Trang chưa đầy đủ — %@"), w), systemImage: "exclamationmark.triangle")
                    .font(.footnote).foregroundColor(AppTheme.warn)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.vertical, 6)
            }
            if mode == .data { Divider(); pager }
        }
        .navigationTitle(table.name)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: Load(mode: mode, offset: offset, reload: reload)) { await load() }
        .sheet(item: $picked) { SQLiteCellDetail(column: $0.column, row: $0.row, cell: $0.cell).showsNotices() }
    }

    @ViewBuilder private var content: some View {
        if let failure {
            List { SQLiteFailure(detail: failure) { reload += 1 } }
        } else if mode == .schema {
            if let columns { schema(columns) } else { ProgressView() }
        } else if let page, page.offset == offset {
            if page.rows.isEmpty && page.columns.isEmpty {
                Text(tr("Không có dòng nào")).foregroundColor(.secondary)
            } else {
                grid(page)
            }
        } else {
            ProgressView()
        }
    }

    private func schema(_ cols: [SQLiteBrowser.Column]) -> some View {
        List(cols) { c in
            VStack(alignment: .leading, spacing: 4) {
                Text(c.name).font(.body.weight(.semibold)).textSelection(.enabled)
                HStack(spacing: 8) {
                    Text(c.type.isEmpty ? tr("(không khai báo kiểu)") : c.type)
                    if c.primaryKey > 0 { Text("PRIMARY KEY") }
                    if c.notNull { Text("NOT NULL") }
                    if c.generated { Text("GENERATED") }
                }
                .font(.system(.footnote, design: .monospaced)).foregroundColor(.secondary)
            }
        }
    }

    private func grid(_ page: SQLiteBrowser.Page) -> some View {
        GeometryReader { room in ScrollView([.horizontal, .vertical]) {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                Section(header: header(page.columns)) {
                    if page.rows.isEmpty {
                        Text(tr("Không có dòng nào")).foregroundColor(.secondary).padding()
                    }
                    ForEach(Array(page.rows.enumerated()), id: \.offset) { i, row in
                        let number = page.offset + Int64(i) + 1
                        HStack(spacing: 0) {
                            Text(String(number)).font(.caption.monospacedDigit()).foregroundColor(.secondary)
                                .frame(width: Self.indexWidth, alignment: .trailing).padding(.trailing, 6)
                            ForEach(Array(row.enumerated()), id: \.offset) { j, cell in
                                Button { picked = Picked(column: page.columns[j], row: number, cell: cell) } label: {
                                    Text(cell.display).lineLimit(1)
                                        .font(.system(.footnote, design: .monospaced))
                                        .foregroundColor(cell == .null ? .secondary : .primary)
                                        .frame(width: Self.cellWidth, alignment: .leading)
                                        .padding(.horizontal, 6).padding(.vertical, 4)
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(i % 2 == 1 ? Color.secondary.opacity(0.08) : Color.clear)
                    }
                }
            }
            .frame(minWidth: room.size.width, minHeight: room.size.height, alignment: .topLeading)          // a small table would float in the middle of the screen
        } }
    }

    private func header(_ cols: [String]) -> some View {
        HStack(spacing: 0) {
            Text("#").frame(width: Self.indexWidth, alignment: .trailing).padding(.trailing, 6)
            ForEach(Array(cols.enumerated()), id: \.offset) { _, name in
                Text(name).lineLimit(1).frame(width: Self.cellWidth, alignment: .leading).padding(.horizontal, 6)
            }
        }
        .font(.footnote.weight(.semibold)).padding(.vertical, 8).background(.bar)
    }

    private var pager: some View {
        HStack {
            Button { offset = history.popLast() ?? 0 } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                .accessibilityLabel(tr("Trang trước")).disabled(history.isEmpty || loading)
            Spacer()
            Text(rangeLabel).font(.footnote.monospacedDigit()).foregroundColor(.secondary)
            Spacer()
            Button {
                guard let page, page.offset == offset, page.more, !page.rows.isEmpty else { return }
                history.append(offset)
                offset = page.offset + Int64(page.rows.count)
            } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }
                .accessibilityLabel(tr("Trang sau")).disabled(!(page?.more ?? false) || page?.offset != offset || loading)
        }
        .padding(.horizontal, 8)
    }

    private var rangeLabel: String {
        guard let page, page.offset == offset else { return "…" }
        guard !page.rows.isEmpty else { return tr("Không có dòng nào") }
        let total = table.rows.map { table.atLeast ? "≥ \($0)" : String($0) } ?? "?"
        return String(format: tr("Dòng %lld–%lld / %@"), page.offset + 1, page.offset + Int64(page.rows.count), total)
    }

    /// Đổi chế độ/trang/làm mới -> `.task(id:)` huỷ lần tải cũ -> token huỷ ngắt truy vấn đang chạy (R16-10).
    private func load() async {
        loading = true
        failure = nil
        let path = url.path, name = table.name, want = mode, start = offset
        do {
            if want == .schema {
                let s = try await SQLiteBrowser.run { try SQLiteBrowser.columns(path, table: name, cancel: $0) }
                guard !Task.isCancelled else { return }
                columns = s.columns
                immutable = s.immutable
            } else {
                let p = try await SQLiteBrowser.run { try SQLiteBrowser.page(path, table: name, offset: start, cancel: $0) }
                guard !Task.isCancelled else { return }
                page = p
                immutable = p.immutable
            }
        } catch {
            guard !Task.isCancelled, !SQLiteBrowser.isCancellation(error) else { return }
            failure = SQLiteBrowser.message(error)
        }
        loading = false
    }
}

/// Xem đầy đủ một ô (văn bản giữ xuống dòng), chọn/sao chép được.
private struct SQLiteCellDetail: View {
    let column: String
    let row: Int64
    let cell: SQLiteBrowser.Cell
    @Environment(\.dismiss) private var dismiss

    private var copyable: String? {
        switch cell {
        case .integer(let s), .real(let s), .text(let s, _): return s
        case .null, .blob: return nil
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(cell.full).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        .foregroundColor(cell == .null ? .secondary : .primary)
                    if case .text(_, true) = cell {
                        Text(tr("Văn bản dài: chỉ hiện 2000 byte đầu.")).font(.footnote).foregroundColor(.secondary)
                    }
                    if case .blob = cell {
                        Text(tr("Dữ liệu nhị phân: chỉ hiện 16 byte đầu dạng hex.")).font(.footnote).foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .navigationTitle("\(column) · #\(row)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { dismiss() }.barItem() }
                ToolbarItem(placement: .primaryAction) {
                    Button(tr("Sao chép")) { if let copyable { UIPasteboard.general.string = copyable; AppNotices.shared.say(tr("Đã sao chép.")) } }.barItem()
                        .disabled(copyable == nil)
                }
            }
        }
    }
}
