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
                    if dirty && report == nil { Button(tr("Quay lại")) { confirm = true } }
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
    @State private var error = ""
    @State private var fields = [TextDocument.Field]()
    @State private var filter = ""
    @AppStorage("indent") private var indent = 4
    @AppStorage("editorReadOnly") private var readOnly = false

    private var dirty: Bool { original.map { !content.utf8.elementsEqual($0.utf8) } ?? false }

    var body: some View {
        Form {
            if !error.isEmpty { Text(error).foregroundColor(.red) }
            if let original {
                CodeEditorBox(text: $content, title: url.lastPathComponent, lua: ["lua", "snippet"].contains(url.pathExtension.lowercased()),
                              readOnly: readOnly, minHeight: DeviceClass.isPad ? 480 : 320)
                Toggle(tr("Chỉ đọc"), isOn: $readOnly)
                Button(tr("Lưu thay đổi")) {
                    // Lưu ngoài main (R10-02); chụp bản đang lưu.
                    let text = content
                    saving = true
                    Task {
                        do {
                            try await TextDocument.saveInBackground(text, to: url, original: original)
                            self.original = text
                            error = ""
                        } catch { self.error = error.localizedDescription }
                        saving = false
                    }
                }.disabled(!dirty || saving || content.utf8.count > TextDocument.limit(url))
                if content.utf8.count > TextDocument.limit(url) { Text(TextDocument.tooLarge(TextDocument.limit(url))) }
                NavigationLink(tr("Công cụ soạn thảo")) { EditorPanel(script: Binding(get: { content }, set: { if !readOnly { content = $0 } }), width: indent, limit: TextDocument.limit(url)) }
                if url.pathExtension.lowercased() == "json" {
                    Button(tr("Đọc cấu trúc JSON")) {
                        do { fields = try TextDocument.fields(content); error = "" }
                        catch { fields = []; self.error = error.localizedDescription }
                    }
                    if !fields.isEmpty {
                        TextField(tr("Lọc đường dẫn hoặc giá trị"), text: $filter)
                        let matches = fields.filter {
                            filter.isEmpty || $0.id.localizedCaseInsensitiveContains(filter) || $0.value.localizedCaseInsensitiveContains(filter)
                        }
                        if matches.isEmpty { Text(tr("Không có kết quả")).foregroundStyle(.secondary) }
                        ForEach(matches) { field in
                            VStack(alignment: .leading) {
                                Text(verbatim: field.id).font(.caption)
                                Text(verbatim: field.value).textSelection(.enabled)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(url.lastPathComponent)
        .modifier(UnsavedNavigation(dirty: dirty, file: url))
        .onChange(of: content) { _ in fields = []; filter = "" }
        .onDisappear { DraftStore.shared.leave(url, dirty ? original.map { .init(text: content, original: $0) } : nil) }
        .onAppear {
            guard original == nil else { return }
            if let d = DraftStore.shared.begin(url) { content = d.text; original = d.original; error = tr("Đã khôi phục thay đổi chưa lưu."); return }
            do { content = try DocumentTools.preview(url); original = content }
            catch { self.error = error.localizedDescription }
        }
    }
}

struct SnippetLibrary: View {
    @Binding var source: String
    let directory: URL
    @State private var urls = [URL]()
    @State private var name = ""
    @State private var error = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Form {
            Section(tr("Lưu mã hiện tại thành đoạn mẫu")) {
                TextField(tr("Tên"), text: $name)
                Button(tr("Lưu")) {
                    do {
                        _ = try TextDocument.snippet(name, source: source, in: directory)
                        name = ""
                        reload()
                    } catch { self.error = error.localizedDescription }
                }.disabled(name.isEmpty || source.isEmpty || source.utf8.count > mocScriptLimit)
            }
            if !error.isEmpty { Text(error).foregroundColor(.red) }
            Section(tr("Chèn vào cuối mã")) {
                ForEach(urls, id: \.self) { url in
                    Button(url.deletingPathExtension().lastPathComponent) {
                        do {
                            let snippet = try DocumentTools.preview(url)
                            let result = source + (source.isEmpty || source.hasSuffix("\n") ? "" : "\n") + snippet
                            guard result.utf8.count <= mocScriptLimit else { error = tr("Mã vượt 256 KiB"); return }
                            source = result
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                }
            }
        }.navigationTitle(tr("Đoạn mã mẫu")).onAppear(perform: reload)
    }
    private func reload() {
        do { urls = try TextDocument.snippets(in: directory); error = "" }
        catch { self.error = error.localizedDescription }
    }
}
