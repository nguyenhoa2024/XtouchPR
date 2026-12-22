import SwiftUI

/// Xem nội dung ZIP và giải nén (mọi loại tệp, từng mục hoặc tất cả, có mật khẩu). Logic ở iOS/ZipFiles.swift.
struct ArchivePanel: View {
    let url: URL
    @EnvironmentObject private var journal: Journal
    @State private var source: ZipFiles.Source?          // tệp đã mở: danh sách và giải nén luôn cùng một tệp
    @State private var items: [ZipFiles.Item]?
    @State private var picked = Set<Int>()
    @State private var password = ""
    @State private var query = ""
    @State private var done = 0
    @State private var total = 1
    @State private var busy = false
    @State private var stop: StopFlag?
    @State private var note = ""
    @State private var failure = ""

    /// Cờ dừng đọc được từ luồng nền.
    private final class StopFlag {
        private let lock = NSLock()
        private var on = false
        func set() { lock.lock(); on = true; lock.unlock() }
        var isSet: Bool { lock.lock(); defer { lock.unlock() }; return on }
    }

    private var shown: [ZipFiles.Item] {
        (items ?? []).filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            if !failure.isEmpty { Text(failure).foregroundColor(.red) }
            if !note.isEmpty { Text(note).foregroundColor(.green) }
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
            } footer: { Text(tr("Giải nén vào thư mục mới bên cạnh tệp ZIP. Không ghi đè tệp có sẵn.")) }
            if let items {
                Section(String(format: tr("%ld mục · %@"), items.count, ByteCountFormatter.string(fromByteCount: Int64(items.reduce(0) { $0 + $1.size }), countStyle: .file))) {
                    if shown.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(shown.prefix(2000)) { item in
                        Button { if picked.contains(item.id) { picked.remove(item.id) } else { picked.insert(item.id) } } label: { row(item) }
                            .foregroundColor(.primary).disabled(busy)
                    }
                    if shown.count > 2000 { Text(String(format: tr("Còn %ld mục không hiện — dùng ô tìm để lọc."), shown.count - 2000)).foregroundColor(.secondary) }
                }
            } else if failure.isEmpty { ProgressView() }
        }
        .searchable(text: $query, prompt: tr("Tìm theo tên"))
        .navigationBarBackButtonHidden(busy)
        .navigationTitle(url.lastPathComponent)
        .task(id: url) {
            items = nil; source = nil; picked = []; failure = ""; note = ""
            guard let dir = Explorer.folderComps(url.deletingLastPathComponent()) else { failure = tr("Đích nằm ngoài thư mục của ứng dụng."); return }
            let comps = dir + [url.lastPathComponent]
            do {
                let got = try await Task.detached { () -> (ZipFiles.Source, [ZipFiles.Item]) in
                    let s = try ZipFiles.Source(root: Explorer.home, comps)
                    return (s, try s.items())
                }.value
                if !Task.isCancelled { source = got.0; items = got.1 }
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
        guard let source, let items, let dir = Explorer.folderComps(url.deletingLastPathComponent()) else { return }
        let flag = StopFlag(), ids = picked.isEmpty ? nil : picked, secret = password, folder = url.deletingPathExtension().lastPathComponent
        total = ZipFiles.chosen(items, ids).count
        let step = max(1, total / 100)
        failure = ""; note = ""; done = 0; busy = true; stop = flag
        Task {
            defer { busy = false }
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
            } catch { failure = error.localizedDescription }
        }
    }
}
