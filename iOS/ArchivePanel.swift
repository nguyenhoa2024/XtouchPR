import SwiftUI

/// Xem nội dung ZIP và giải nén (mọi loại tệp, từng mục hoặc tất cả, có mật khẩu). Logic ở iOS/ZipFiles.swift.
struct ArchivePanel: View {
    let url: URL
    @EnvironmentObject private var journal: Journal
    @State private var source: ZipFiles.Source?          // tệp đã mở: danh sách và giải nén luôn cùng một tệp
    @State private var items: [ZipFiles.Item]?
    @State private var bytes = 0                         // tổng dung lượng, tính một lần khi mở
    @State private var found: Found?                     // kết quả lọc theo ô tìm
    @State private var picked = Set<Int>()
    @State private var password = ""
    @State private var query = ""
    @State private var done = 0
    @State private var total = 1
    @State private var busy = false
    @State private var stop: StopFlag?
    @State private var note = ""
    @State private var failure = ""
    /// A file of the rest of the device ("Thư mục gốc"), perhaps a private copy: what comes out goes to the scripts, not beside it.
    @State private var foreign = false

    /// Cờ dừng đọc được từ luồng nền.
    private final class StopFlag {
        private let lock = NSLock()
        private var on = false
        func set() { lock.lock(); on = true; lock.unlock() }
        var isSet: Bool { lock.lock(); defer { lock.unlock() }; return on }
    }

    private static let page = 2000
    private struct Found { let shown: [ZipFiles.Item], more: Int }
    private struct Key: Equatable { let count: Int?, query: String }

    /// Lọc ngoài main: tệp ZIP có thể có hàng chục nghìn mục, và màn hình dựng lại liên tục khi đang giải nén.
    private func search() async {
        guard let items else { return }
        let text = query, page = Self.page
        if !text.isEmpty { try? await Task.sleep(nanoseconds: 200_000_000) }
        let got = try? await OffMain.run { () -> Found in
            var out: [ZipFiles.Item] = [], more = 0
            for (i, it) in items.enumerated() {
                if i & 255 == 0 { try Task.checkCancellation() }
                guard text.isEmpty || it.name.localizedCaseInsensitiveContains(text) else { continue }
                if out.count < page { out.append(it) } else { more += 1 }
            }
            return Found(shown: out, more: more)
        }
        if let got { found = got }
    }

    var body: some View {
        List {
            if !failure.isEmpty { Text(failure).foregroundColor(.red) }
            if !note.isEmpty { Text(note).foregroundColor(AppTheme.good) }
            Section {
                SecureField(tr("Mật khẩu (nếu có)"), text: $password).disabled(busy)
                Button(picked.isEmpty ? tr("Giải nén tất cả") : String(format: tr("Giải nén %ld mục đã chọn"), picked.count)) { extract() }
                    .disabled(busy || items?.isEmpty != false)
                if busy {
                    HStack {
                        ProgressView(value: Double(done), total: Double(max(1, total)))
                        Button(tr("Hủy")) { stop?.set() }
                    }
                }
            } footer: {
                Text(foreign ? tr("Tệp nằm ngoài thư mục của ứng dụng: giải nén vào một thư mục mới trong “Script của tôi”.") : tr("Giải nén vào thư mục mới bên cạnh tệp ZIP. Không ghi đè tệp có sẵn."))
            }
            if let items {
                Section(String(format: tr("%ld mục · %@"), items.count, ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))) {
                    if found == nil { ProgressView() } else if found?.shown.isEmpty == true { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(found?.shown ?? []) { item in
                        Button { if picked.contains(item.id) { picked.remove(item.id) } else { picked.insert(item.id) } } label: { row(item) }
                            .foregroundColor(.primary).disabled(busy)
                    }
                    if let more = found?.more, more > 0 { Text(String(format: tr("Còn %ld mục không hiện — dùng ô tìm để lọc."), more)).foregroundColor(.secondary) }
                }
            } else if failure.isEmpty { ProgressView() }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("Tìm theo tên"))        // hidden at first, it left the first row under the bar
        .navigationBarBackButtonHidden(busy)
        .navigationTitle(url.lastPathComponent)
        .task(id: Key(count: items?.count, query: query)) { await search() }
        .task(id: url) {
            guard items == nil || source == nil else { return }          // quay lại màn hình hoặc tệp vừa đổi tên: vẫn là tệp đã mở
            picked = []; failure = ""; note = ""
            let url = url
            do {
                let got = try await OffMain.run { () -> (ZipFiles.Source, [ZipFiles.Item], Int, Bool) in
                    guard let at = FilePlace.of(url, home: Explorer.home) else { throw FileOps.Failure.outside }
                    let s = try ZipFiles.Source(root: at.root, at.comps), all = try s.items()
                    return (s, all, all.reduce(0) { $0 + $1.size }, !at.inside)
                }
                source = got.0; items = got.1; bytes = got.2; foreign = got.3
            } catch { if !Task.isCancelled { failure = error.localizedDescription } }
        }
    }

    private func row(_ item: ZipFiles.Item) -> some View {
        HStack {
            Image(systemName: picked.contains(item.id) ? "checkmark.circle.fill" : "circle").foregroundColor(picked.contains(item.id) ? .accentColor : .secondary)
            Image(systemName: item.isDir ? "folder" : "doc")
            VStack(alignment: .leading) {
                Text(verbatim: item.path.last ?? "").lineLimit(1)
                if item.path.count > 1 { Text(verbatim: item.path.dropLast().joined(separator: "/")).font(.caption).foregroundColor(.secondary).lineLimit(1) }
            }
            Spacer()
            if !item.isDir { Text(ByteCountFormatter.string(fromByteCount: Int64(item.size), countStyle: .file)).font(.caption).foregroundColor(.secondary) }
        }
        .contentShape(Rectangle())
    }

    private func extract() {
        let folderURL = foreign ? Explorer.scripts : url.deletingLastPathComponent()
        guard let source, let items, let dir = Explorer.folderComps(folderURL) else { return }
        let flag = StopFlag(), ids = picked.isEmpty ? nil : picked, secret = password, folder = url.deletingPathExtension().lastPathComponent
        failure = ""; note = ""; done = 0; total = 0; busy = true; stop = flag
        Task {
            defer { busy = false }
            let count = await Task.detached(priority: .userInitiated) { ZipFiles.chosen(items, ids).count }.value, step = max(1, count / 100)
            total = count
            do {
                let made = try await Task.detached(priority: .userInitiated) {
                    let zip = try source.zip(password: secret)
                    return try FileWriteGate.exclusive {
                        try ZipFiles.extract(zip, only: ids, root: Explorer.home, into: dir, folder: folder, verify: source.check) { n in
                            if n % step == 0 { DispatchQueue.main.async { done = n } }
                            return !flag.isSet
                        }
                    }
                }.value
                note = String(format: tr("Đã giải nén vào “%@”."), made)
                journal.record(tr("Đã giải nén ZIP"))
                FolderEvents.post(folderURL)                         // iPad: danh sách ở cột bên vẫn đang hiện thư mục này
            } catch { failure = error.localizedDescription }
        }
    }
}
