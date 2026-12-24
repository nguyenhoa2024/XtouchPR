import SwiftUI

struct UnsavedNavigation: ViewModifier {
    let dirty: Bool
    /// Tệp đang soạn: bấm "Bỏ thay đổi" thì quên cả bản nháp.
    var file: URL? = nil
    @Environment(\.dismiss) private var dismiss
    /// Cột nội dung iPad: khung chứa tự hỏi trước khi đóng/đổi tệp -> chỉ báo trạng thái, không thêm nút Quay lại.
    @Environment(\.reportDocumentDirty) private var report
    @State private var confirm = false
    func body(content: Content) -> some View {
        content.navigationBarBackButtonHidden(dirty && report == nil)
            .onAppear { report?(dirty) }
            .onChange(of: dirty) { report?($0) }
            .toolbar {
                // iOS 15: ToolbarContentBuilder chưa hỗ trợ `if` (chỉ từ iOS 16) → đặt điều kiện
                // bên trong ToolbarItem (ViewBuilder). Không dirty → item rỗng, nút Back hệ thống vẫn hiện.
                ToolbarItem(placement: .navigationBarLeading) {
                    if dirty && report == nil { Button(tr("Quay lại")) { confirm = true }.barItem() }
                }
            }
            .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"), isPresented: $confirm, titleVisibility: .visible) {
                Button(tr("Bỏ thay đổi"), role: .destructive) { if let file { DraftStore.shared.discard(file) }; dismiss() }
                Button(tr("Hủy"), role: .cancel) {}
            }
    }
}

struct DocumentView: View {
    let url: URL
    @State private var content = ""
    @State private var original: String?
    @State private var saving = false
    @State private var restored = false          // đang hiện bản nháp của lần trước
    @State private var confirmReopen = false
    @State private var error = ""
    @State private var round = 0                 // tăng để đọc lại tệp
    @State private var edits = 0                 // tăng mỗi lần nội dung đổi
    @State private var left: Int?                // khung đã biến mất: mã bản nháp để lại
    @Environment(\.scenePhase) private var phase
    @AppStorage("indent") private var indent = 4
    @AppStorage("editorReadOnly") private var readOnly = false

    private var dirty: Bool { original.map { !TextDocument.same(content, $0) } ?? false }
    private var draft: DraftStore.Draft? { dirty ? original.map { .init(text: content, original: $0) } : nil }

    var body: some View {
        let dirty = self.dirty, limit = TextDocument.limit(url)
        Form {
            if original == nil, !error.isEmpty { Text(error).foregroundColor(.red) }
            if restored {
                Text(tr("Đã khôi phục thay đổi chưa lưu.")).foregroundColor(AppTheme.warn)
                Button(tr("Bỏ bản nháp và mở lại tệp"), role: .destructive) { confirmReopen = true }.disabled(saving)
                    .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"), isPresented: $confirmReopen, titleVisibility: .visible) {
                        Button(tr("Bỏ thay đổi"), role: .destructive) { reopen() }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
            }
            if let original {
                CodeEditorBox(text: $content, title: url.lastPathComponent, lua: ["lua", "snippet"].contains(url.pathExtension.lowercased()),
                              readOnly: readOnly, minHeight: DeviceClass.isPad ? 480 : 320)
                Toggle(tr("Chỉ đọc"), isOn: $readOnly)
                Button(tr("Lưu thay đổi")) { save(original) }.disabled(!dirty || saving || content.utf8.count > limit)
                if !error.isEmpty { Text(error).foregroundColor(.red) }                                 // next to the button that failed: the top of the form is out of sight
                if content.utf8.count > limit { Text(TextDocument.tooLarge(limit)) }
                NavigationLink(tr("Công cụ soạn thảo")) { EditorPanel(script: Binding(get: { content }, set: { if !readOnly { content = $0 } }), width: indent, limit: limit, locked: readOnly) }
                if url.pathExtension.lowercased() == "json" { JSONStructure(source: content, revision: edits) }
            } else if error.isEmpty { HStack { Spacer(); ProgressView(); Spacer() } }
            else { Button(tr("Thử lại")) { round += 1 } }
        }
        .navigationTitle(url.lastPathComponent)
        .modifier(UnsavedNavigation(dirty: dirty, file: url))
        .onChange(of: TextDocument.Bytes(content)) { _ in edits += 1 }
        .task(id: round) { await load() }
        // Bản nháp trên đĩa: sau khi ngừng gõ một lát, khi rời ứng dụng, và khi khung biến mất.
        .task(id: edits) {
            guard edits > 0, (try? await Task.sleep(nanoseconds: 2_000_000_000)) != nil else { return }
            keep()
        }
        .onChange(of: phase) { if $0 != .active { keep() } }
        .onAppear { left = nil }
        .onDisappear { left = original == nil ? 0 : DraftStore.shared.leave(url, draft) }        // chưa nạp xong thì không có gì để ghi hay xoá
    }

    private func keep() { if original != nil { DraftStore.shared.checkpoint(url, draft) } }

    /// Đọc ngoài main: tệp tới 2 MiB, hoặc bản nháp trên đĩa (được ưu tiên).
    private func load() async {
        guard original == nil else { return }
        error = ""
        let file = url, claim = UUID()
        do {
            let got = try await OffMain.run { () -> (draft: DraftStore.Draft?, text: String) in
                if let d = DraftStore.shared.begin(file, by: claim) { return (d, d.text) }
                return (nil, try DocumentTools.preview(file))
            }
            content = got.text
            original = got.draft?.original ?? got.text
            restored = got.draft != nil
        } catch is CancellationError { DraftStore.shared.release(file, by: claim) }
        catch { self.error = error.localizedDescription }
    }

    private func reopen() {
        guard !saving else { return }                                                   // lần lưu dở sẽ ghi bản nháp vào chính tệp sắp mở lại
        DraftStore.shared.discard(url)
        restored = false; original = nil; content = ""
        round += 1
    }

    private func save(_ original: String) {
        // Lưu ngoài main (R10-02); chụp bản đang lưu.
        let text = content
        keep()                                                                          // ứng dụng bị tắt giữa lúc lưu vẫn còn đúng bản này
        saving = true
        Task {
            do {
                try await TextDocument.saveInBackground(text, to: url, original: original)
                self.original = text
                error = ""; restored = false
                if let left { DraftStore.shared.settle(url, draft, left: left) } else { keep() }        // gõ tiếp trong lúc lưu: nháp mới theo bản vừa lưu
            } catch { self.error = error.localizedDescription }
            saving = false
        }
    }
}

/// Cấu trúc của tài liệu JSON đang soạn: đọc và lọc ngoài main, hiện từng trang. Nội dung đổi thì kết quả cũ bị bỏ.
private struct JSONStructure: View {
    let source: String
    let revision: Int
    private struct Key: Equatable { let round: Int, query: String }
    private static let page = 200
    @State private var request = 0               // 0 = chưa đọc
    @State private var requests = 0
    @State private var found: TextDocument.Structure?
    @State private var matches: [TextDocument.Field]?
    @State private var filter = ""
    @State private var limit = JSONStructure.page
    @State private var failure = ""

    var body: some View {
        Button(tr("Đọc cấu trúc JSON")) { reset(); requests += 1; request = requests }
            .disabled(reading)
            .task(id: request) { await read() }
            .task(id: Key(round: found == nil ? 0 : request, query: filter)) { await match() }
            .onChange(of: revision) { _ in reset() }
        if reading { ProgressView() }
        if !failure.isEmpty { Text(failure).foregroundColor(.red) }
        if let found {
            TextField(tr("Lọc đường dẫn hoặc giá trị"), text: $filter)
            if found.truncated {
                Text(String(format: tr("Tài liệu có quá nhiều mục: chỉ đọc %ld mục đầu. Mở bằng “Trình xem plist/JSON” để xem đủ."), found.fields.count))
                    .font(.footnote).foregroundColor(AppTheme.warn)
            }
            if let matches {
                if matches.isEmpty { Text(tr("Không có kết quả")).foregroundStyle(.secondary) }
                ForEach(matches.prefix(limit)) { field in
                    VStack(alignment: .leading) {
                        Text(verbatim: field.id).font(.caption)
                        Text(verbatim: LogBuffer.row(field.value)).textSelection(.enabled)
                    }
                }
                if matches.count > limit {
                    Button(String(format: tr("Hiện thêm (đang hiện %ld / %ld)"), limit, matches.count)) { limit += Self.page }
                }
            } else { ProgressView() }
        }
    }

    private var reading: Bool { request > 0 && found == nil && failure.isEmpty }
    private func reset() { request = 0; found = nil; matches = nil; filter = ""; failure = ""; limit = Self.page }

    private func read() async {
        guard request > 0, found == nil else { return }
        let text = source
        do { found = try await OffMain.run { try TextDocument.fields(text) } }
        catch { if !(error is CancellationError) { failure = error.localizedDescription } }
    }

    private func match() async {
        guard let all = found?.fields else { return }
        let query = filter
        if !query.isEmpty { try? await Task.sleep(nanoseconds: 200_000_000) }              // gõ xong mới lọc
        guard let got = try? await OffMain.run({ try TextDocument.matching(all, query) }) else { return }
        matches = got; limit = Self.page
    }
}

struct SnippetLibrary: View {
    @Binding var source: String
    let directory: URL
    var limit = mocScriptLimit
    /// Mã đang khoá (chỉ đọc): xem và lưu mã thành đoạn mẫu được, không chèn vào mã.
    var locked = false
    @State private var urls: [URL]?
    @State private var name = ""
    @State private var error = ""
    @State private var round = 0
    @State private var busy = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section(tr("Lưu mã hiện tại thành đoạn mẫu")) {
                TextField(tr("Tên"), text: $name)
                Button(tr("Lưu"), action: store).disabled(busy || name.isEmpty || source.isEmpty || source.utf8.count > mocScriptLimit)
            }
            if !error.isEmpty { Text(error).foregroundColor(.red) }
            Section(header: Text(tr("Chèn vào cuối mã")), footer: Text(locked ? tr("Đang ở chế độ chỉ đọc.") : "")) {
                if let urls {
                    if urls.isEmpty { Text(tr("Chưa có")).foregroundColor(.secondary) }
                    ForEach(urls, id: \.self) { url in
                        Button(url.deletingPathExtension().lastPathComponent) { insert(url) }.disabled(busy || locked)
                    }
                } else if error.isEmpty { ProgressView() }
            }
        }
        .navigationTitle(tr("Đoạn mã mẫu"))
        .task(id: round) { await reload() }
    }

    private func reload() async {
        let dir = directory
        do { urls = try await OffMain.run { try TextDocument.snippets(in: dir) } }
        catch { if !(error is CancellationError) { self.error = error.localizedDescription } }
    }

    private func store() {
        let label = name, text = source, dir = directory
        busy = true
        Task {
            defer { busy = false }
            do {
                _ = try await OffMain.run { try FileWriteGate.exclusive { try TextDocument.snippet(label, source: text, in: dir) } }
                FolderEvents.post(dir)
                name = ""; error = ""
                round += 1
            } catch { self.error = error.localizedDescription }
        }
    }

    private func insert(_ url: URL) {
        busy = true
        Task {
            defer { busy = false }
            do {
                let snippet = try await OffMain.run { try DocumentTools.preview(url) }
                let result = source + (source.isEmpty || source.hasSuffix("\n") ? "" : "\n") + snippet
                guard result.utf8.count <= limit else { error = TextDocument.tooLarge(limit); return }
                source = result
                // Khung soạn ở chế độ chỉ đọc lặng lẽ bỏ qua việc ghi: không được đóng màn hình như thể đã chèn.
                guard TextDocument.same(source, result) else { error = tr("Đang ở chế độ chỉ đọc — chưa chèn gì."); return }
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}
