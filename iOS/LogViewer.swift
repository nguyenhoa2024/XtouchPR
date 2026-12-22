import SwiftUI

/// Xem tệp nhật ký: phần cuối (1 MiB), lọc theo chữ, chỉ hiện lỗi, tải lại; cuộn tới dòng mới nhất.
struct LogViewer: View {
    let url: URL
    private struct Row: Identifiable { let id: Int, text: String, bad: Bool }
    private struct Key: Equatable { let round: Int, query: String, onlyErrors: Bool }
    @State private var tail: LogTail.Tail?
    @State private var rows: [Row]?
    @State private var query = ""
    @State private var onlyErrors = false
    @State private var failure = ""
    @State private var round = 0
    @State private var loaded = 0                 // tăng mỗi lần đọc xong: lọc lại theo nội dung mới

    var body: some View {
        ScrollViewReader { proxy in
            List {
                if !failure.isEmpty { Text(failure).foregroundColor(.red) }
                Toggle(tr("Chỉ hiện lỗi"), isOn: $onlyErrors)
                if tail?.truncated == true { Text(tr("Chỉ hiện phần cuối của tệp.")).font(.caption).foregroundColor(.secondary) }
                if let rows {
                    if rows.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(rows) { row in
                        Text(verbatim: row.text).font(.caption.monospaced()).textSelection(.enabled).foregroundColor(row.bad ? .red : .primary)
                    }
                } else if failure.isEmpty { ProgressView() }
            }
            .searchable(text: $query, prompt: tr("Tìm trong nhật ký"))
            .task(id: round) { await load() }
            .task(id: Key(round: loaded, query: query, onlyErrors: onlyErrors)) {
                guard let lines = tail?.lines else { return }
                if !query.isEmpty { try? await Task.sleep(nanoseconds: 250_000_000) }
                guard !Task.isCancelled else { return }
                let q = query, only = onlyErrors, word = tr("lỗi")
                let got = await Task.detached { Self.filter(lines, q, only, word) }.value                 // hàng chục nghìn dòng: lọc ngoài main
                guard !Task.isCancelled else { return }
                rows = got
                if q.isEmpty, let last = got.last?.id { proxy.scrollTo(last, anchor: .bottom) }
            }
        }
        .navigationTitle(url.lastPathComponent)
        .toolbar { Button { round += 1 } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel(tr("Tải lại")) }
    }

    private func load() async {
        await ScriptLog.shared.flushed()
        guard let dir = Explorer.folderComps(url.deletingLastPathComponent()) else { failure = tr("Đích nằm ngoài thư mục của ứng dụng."); return }
        let comps = dir + [url.lastPathComponent]
        do {
            let got = try await Task.detached { try LogTail.read(root: Explorer.home, comps) }.value
            guard !Task.isCancelled else { return }
            tail = got; failure = ""; loaded += 1
        } catch { if !Task.isCancelled { tail = nil; rows = nil; loaded += 1; failure = error.localizedDescription } }
    }

    private static func filter(_ lines: [String], _ query: String, _ onlyErrors: Bool, _ word: String) -> [Row] {
        lines.enumerated().compactMap { i, s in
            let bad = s.contains("⛔︎")
            guard !onlyErrors || bad || s.localizedCaseInsensitiveContains("error") || s.localizedCaseInsensitiveContains(word), query.isEmpty || s.localizedCaseInsensitiveContains(query) else { return nil }
            return Row(id: i, text: s, bad: bad)
        }
    }
}

/// Mục "Tệp nhật ký" ở màn Tự động hóa: hai tệp Script Log / Error Log, bật/tắt ghi, xoá.
struct ScriptLogRows: View {
    @AppStorage(ScriptLog.enabledKey) private var enabled = true
    @State private var confirm = false
    @State private var files: [URL] = []

    var body: some View {
        Toggle(tr("Ghi nhật ký ra tệp"), isOn: $enabled).task { await reload() }
        ForEach(files, id: \.self) { u in
            NavigationLink { LogViewer(url: u) } label: { Label(u.lastPathComponent == ScriptLog.main ? tr("Nhật ký script") : tr("Nhật ký lỗi"), systemImage: "doc.text.magnifyingglass") }
        }
        if files.isEmpty { Text(tr("Chưa có tệp nhật ký.")).foregroundColor(.secondary) }
        else {
            Button(tr("Xoá tệp nhật ký"), role: .destructive) { confirm = true }
                .confirmationDialog(tr("Xoá nhật ký script và nhật ký lỗi đã lưu?"), isPresented: $confirm, titleVisibility: .visible) {
                    Button(tr("Xóa"), role: .destructive) { Task { await ScriptLog.shared.clear(); await reload() } }
                    Button(tr("Hủy"), role: .cancel) {}
                }
        }
    }

    private func reload() async {
        await ScriptLog.shared.flushed()
        let dir = Explorer.home.appendingPathComponent(ScriptLog.folder, isDirectory: true)
        files = ScriptLog.existing(root: Explorer.home).map { dir.appendingPathComponent($0) }
    }
}
