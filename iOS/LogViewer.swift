import SwiftUI

/// Xem tệp nhật ký: phần cuối (1 MiB), lọc theo chữ, chỉ hiện lỗi, tải lại; cuộn tới dòng mới nhất.
struct LogViewer: View {
    let url: URL
    var title: String? = nil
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
                guard q.isEmpty, let last = got.last?.id else { return }
                try? await Task.sleep(nanoseconds: 60_000_000)                                               // the list has these rows only after its next update
                if !Task.isCancelled { proxy.scrollTo(last, anchor: .bottom) }
            }
        }
        .navigationTitle(title ?? url.lastPathComponent)
        .toolbar { Button { round += 1 } label: { Image(systemName: "arrow.clockwise") }.barItem().accessibilityLabel(tr("Tải lại")) }
    }

    private func load() async {
        await ScriptLog.shared.flushed()
        let url = url
        do {
            let got = try await Task.detached { () -> LogTail.Tail in
                guard let at = FilePlace.of(url, home: Explorer.home) else { throw FileOps.Failure.outside }
                return try LogTail.read(root: at.root, at.comps)
            }.value
            guard !Task.isCancelled else { return }
            tail = got; failure = ""; loaded += 1
        } catch { if !Task.isCancelled { tail = nil; rows = nil; loaded += 1; failure = error.localizedDescription } }
    }

    nonisolated private static func filter(_ lines: [String], _ query: String, _ onlyErrors: Bool, _ word: String) -> [Row] {
        lines.enumerated().compactMap { i, s in
            let bad = s.contains("⛔︎")
            guard !onlyErrors || bad || s.localizedCaseInsensitiveContains("error") || s.localizedCaseInsensitiveContains(word), query.isEmpty || s.localizedCaseInsensitiveContains(query) else { return nil }
            return Row(id: i, text: LogBuffer.row(LogTail.readable(s)), bad: bad)
        }
    }
}

/// One of the two logs, from the "More" screen: the file may not exist yet, or come into being while the screen is open.
struct LogScreen: View {
    let name: String
    let title: String
    @State private var found: Bool?
    @State private var problem = ""
    @State private var round = 0
    @State private var confirm = false

    var body: some View {
        ZStack {
            if found == true { LogViewer(url: AppScope.documents.appendingPathComponent(ScriptLog.folder).appendingPathComponent(name), title: title) }
            else if !problem.isEmpty { Text(tr("Không đọc được thư mục") + ": " + problem).foregroundColor(.red).multilineTextAlignment(.center).padding().navigationTitle(title) }
            else if found == false { Text(tr("Chưa có tệp nhật ký.")).foregroundColor(.secondary).navigationTitle(title) }
            else { ProgressView().navigationTitle(title) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: round) {
            await ScriptLog.shared.flushed()
            let home = Explorer.home, name = name
            if let there = try? await OffMain.run({ ScriptLog.look(root: home) }) { found = there.names.contains(name); problem = there.problem ?? "" }
        }
        .onReceive(NotificationCenter.default.publisher(for: ScriptLog.changed)) { _ in round += 1 }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { confirm = true } label: { Image(systemName: "trash") }.barItem().accessibilityLabel(tr("Xóa nhật ký")).disabled(found != true)
            }
        }
        .confirmationDialog(tr("Xoá tệp nhật ký này?"), isPresented: $confirm, titleVisibility: .visible) {
            Button(tr("Xóa"), role: .destructive) {
                Task { if let bad = await ScriptLog.shared.clear([name]).failed.first { AppNotices.shared.fail(tr("Không xoá được:") + " " + bad.name + ": " + bad.reason) } }
            }
            Button(tr("Hủy"), role: .cancel) {}
        }
    }
}

/// Mục "Tệp nhật ký" ở màn Tự động hóa: hai tệp Script Log / Error Log, bật/tắt ghi, xoá. Danh sách tự đọc lại khi có thêm tệp nhật ký (script vừa ghi dòng đầu tiên).
struct ScriptLogRows: View {
    @AppStorage(ScriptLog.enabledKey) private var enabled = true
    @State private var confirm = false
    @State private var files: [URL]?
    @State private var round = 0
    @State private var clearing = false
    @State private var failure = ""
    @State private var unread = ""
    @State private var unwritten = ""

    var body: some View {
        Toggle(tr("Ghi nhật ký ra tệp"), isOn: $enabled)
            .task(id: round) { await reload() }
            .onReceive(NotificationCenter.default.publisher(for: ScriptLog.changed)) { _ in round += 1 }
        ForEach(files ?? [], id: \.self) { u in
            NavigationLink { LogViewer(url: u) } label: { Label(u.lastPathComponent == ScriptLog.main ? tr("Nhật ký script") : tr("Nhật ký lỗi"), systemImage: "doc.text.magnifyingglass") }
        }
        if enabled, !unwritten.isEmpty { Text(tr("Không ghi được tệp") + ": " + unwritten).font(.footnote).foregroundColor(.red) }
        if !unread.isEmpty { Text(tr("Không đọc được thư mục") + ": " + unread).font(.footnote).foregroundColor(.red) }
        else if files?.isEmpty == true { Text(tr("Chưa có tệp nhật ký.")).foregroundColor(.secondary) }
        if files?.isEmpty == false || !failure.isEmpty {
            Button(tr("Xoá tệp nhật ký"), role: .destructive) { confirm = true }
                .disabled(clearing)
                .confirmationDialog(tr("Xoá nhật ký script và nhật ký lỗi đã lưu?"), isPresented: $confirm, titleVisibility: .visible) {
                    Button(tr("Xóa"), role: .destructive) { clear() }
                    Button(tr("Hủy"), role: .cancel) {}
                }
        }
        if !failure.isEmpty { Text(failure).font(.footnote).foregroundColor(.red).textSelection(.enabled) }
    }

    private func clear() {
        clearing = true; failure = ""
        Task {
            let r = await ScriptLog.shared.clear()
            await reload()
            // Danh sách đã đọc lại: tệp nào còn thì nói vì sao còn.
            if !r.failed.isEmpty { failure = tr("Không xoá được:") + "\n" + r.failed.map { $0.name + ": " + $0.reason }.joined(separator: "\n") }
            clearing = false
        }
    }

    private func reload() async {
        await ScriptLog.shared.flushed()
        let home = Explorer.home
        guard let got = try? await OffMain.run({ ScriptLog.look(root: home) }) else { return }
        let names = got.names
        unread = got.problem ?? ""; unwritten = ScriptLog.shared.problem ?? ""
        let dir = home.appendingPathComponent(ScriptLog.folder, isDirectory: true)
        files = names.map { dir.appendingPathComponent($0) }
    }
}
