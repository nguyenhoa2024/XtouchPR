import SwiftUI

struct UnsavedNavigation: ViewModifier {
    let dirty: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var confirm = false
    func body(content: Content) -> some View {
        content.navigationBarBackButtonHidden(dirty)
            .toolbar {
                // iOS 15: ToolbarContentBuilder chưa hỗ trợ `if` (chỉ từ iOS 16) → đặt điều kiện
                // bên trong ToolbarItem (ViewBuilder). Không dirty → item rỗng, nút Back hệ thống vẫn hiện.
                ToolbarItem(placement: .navigationBarLeading) {
                    if dirty { Button(tr("Quay lại")) { confirm = true } }
                }
            }
            .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"), isPresented: $confirm, titleVisibility: .visible) {
                Button(tr("Bỏ thay đổi"), role: .destructive) { dismiss() }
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

    private var dirty: Bool { original.map { !content.utf8.elementsEqual($0.utf8) } ?? false }

    var body: some View {
        Form {
            if !error.isEmpty { Text(error).foregroundColor(.red) }
            if let original {
                TextEditor(text: $content).frame(minHeight: 260)
                    .accessibilityLabel(Text(verbatim: url.lastPathComponent))
                    .modifier(CodeAppearance())
                    .mocAutocorrectionDisabled().textInputAutocapitalization(.never)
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
                }.disabled(!dirty || saving || content.utf8.count > mocScriptLimit)
                if content.utf8.count > mocScriptLimit { Text(tr("Mã vượt 256 KiB")) }
                NavigationLink(tr("Công cụ soạn thảo")) { EditorPanel(script: $content, width: indent) }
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
        .modifier(UnsavedNavigation(dirty: dirty))
        .onChange(of: content) { _ in fields = []; filter = "" }
        .onAppear {
            guard original == nil else { return }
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
