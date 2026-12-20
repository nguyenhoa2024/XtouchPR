import SwiftUI
import UniformTypeIdentifiers

final class Journal: ObservableObject {
    @Published var lines = UserDefaults.standard.stringArray(forKey: "events") ?? [] {
        didSet { UserDefaults.standard.set(lines, forKey: "events") }
    }
    @Published var running = false
    func record(_ action: String) {
        lines = Array((["\(Date().formatted()) · \(action)"] + lines).prefix(100))
    }
}

struct Preferences: View {
    @AppStorage("editNew") private var editNew = false
    @State private var filter = ""
    @State private var confirmReset = false
    @AppStorage("pasteDetect") private var detect = false
    @AppStorage("sort") var sort = Sample.sort
    @AppStorage("desc") var desc = Sample.descending
    @AppStorage("dots") var dots = Sample.hideDots
    @AppStorage("ext") var ext = Sample.hideExtension
    @AppStorage("home") private var showHome = false
    @AppStorage("hideSubtitle") var hideSubtitle = false
    @AppStorage("album") var album = Sample.album
    @AppStorage("size") var size = 16
    @AppStorage("indent") var indent = 4
    @AppStorage("theme") var theme = 0
    @AppStorage("autoRun") var auto = true
    private func matches(_ labels: [String]) -> Bool {
        filter.isEmpty || labels.contains { $0.localizedCaseInsensitiveContains(filter) }
    }
    var body: some View {
        Section { TextField(tr("Tìm nhóm cài đặt"), text: $filter).mocAutocorrectionDisabled() }
        if matches([tr("Quản lý tệp"), tr("Sắp xếp"), tr("Thứ tự"), tr("Ẩn tệp có dấu chấm"),
                    tr("Ẩn đuôi tệp đã biết"), tr("Mở tệp sau khi tạo"), tr("Hiện thư mục chính"), tr("Ẩn nhãn thao tác")]) {
            Section(tr("Quản lý tệp")) {
                Picker(tr("Sắp xếp"), selection: $sort) {
                    ForEach(Sample.fields.indices, id: \.self) { Text(tr(Sample.fields[$0])).tag($0) }
                }
                Picker(tr("Thứ tự"), selection: $desc) {
                    Text(tr(Sample.orders[0])).tag(false)
                    Text(tr(Sample.orders[1])).tag(true)
                }
                Toggle(tr("Ẩn tệp có dấu chấm"), isOn: $dots)
                Toggle(tr("Ẩn đuôi tệp đã biết"), isOn: $ext)
                Toggle(tr("Mở tệp sau khi tạo"), isOn: $editNew)
                Toggle(tr("Hiện thư mục chính"), isOn: $showHome)
                Toggle(tr("Ẩn nhãn thao tác"), isOn: $hideSubtitle)
            }
        }
        if matches([tr("Trình soạn thảo"), tr("Phông chữ"), tr("Màu cú pháp"), tr("Thụt lề theo dòng trước"),
                    tr("Dùng khoảng trắng thay cho Tab"), tr("Viết hoa đầu câu trong mã"), tr("Tự sửa trong mã"),
                    tr("Cỡ chữ %d"), tr("Thụt lề %d dấu cách"), tr("Giao diện"), tr("Cho phép chọn ảnh"), tr("Chạy Lua sau OCR")]) {
            Section(tr("Trình soạn thảo")) {
                CodeSettings()
                Stepper(String(format: tr("Cỡ chữ %d"), size), value: $size, in: 11...28)
                Stepper(String(format: tr("Thụt lề %d dấu cách"), indent), value: $indent, in: 1...8)
                Picker(tr("Giao diện"), selection: $theme) {
                    Text(tr("Hệ thống")).tag(0)
                    Text(tr("Sáng")).tag(1)
                    Text(tr("Tối")).tag(2)
                }
                Toggle(tr("Cho phép chọn ảnh"), isOn: $album)
                Toggle(tr("Chạy Lua sau OCR"), isOn: $auto)
            }
        }
        if matches([tr("Khôi phục cài đặt mặc định")]) {
            Section {
                Button(tr("Khôi phục cài đặt mặc định"), role: .destructive) { confirmReset = true }
                    .confirmationDialog(tr("Đặt lại tùy chọn? Tệp, nhật ký và giấy phép sẽ được giữ nguyên."), isPresented: $confirmReset, titleVisibility: .visible) {
                        Button(tr("Khôi phục cài đặt mặc định"), role: .destructive) {
                            CodeSettings.reset()
                            sort = Sample.sort; desc = Sample.descending
                            dots = Sample.hideDots; ext = Sample.hideExtension
                            album = Sample.album; showHome = false; hideSubtitle = false
                            size = 16; indent = 4; theme = 0; auto = true; detect = false; editNew = false
                        }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
            }
        }
    }
}

struct Entry: Identifiable {
    let id: URL
    let info: URLResourceValues
    var folder: Bool { info.isDirectory == true }
    var name: String { id.lastPathComponent }
}

struct Explorer: View {
    // Dùng .first thay vì [0]: nếu không truy cập được Documents (vd app chạy không sandbox/không container),
    // mảng có thể rỗng -> [0] sẽ crash. Fallback về thư mục tạm để app vẫn mở được.
    static let home: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    let goHome: () -> Void
    let directory: URL
    let expiry: Date
    let verified: Bool
    let awaitingNetwork: Bool
    @EnvironmentObject var journal: Journal
    @AppStorage("sort") var sort = Sample.sort
    @AppStorage("desc") var desc = Sample.descending
    @AppStorage("dots") var dots = Sample.hideDots
    @AppStorage("ext") var ext = Sample.hideExtension
    @AppStorage("home") private var showHome = false
    @AppStorage("hideSubtitle") var hideSubtitle = false
    @State private var entries: [Entry] = []
    @State private var details: Entry?
    @State private var moving: Entry?
    @State private var query = ""
    @State private var name = ""
    @State private var editing: Entry?
    @State private var folder = false
    @State private var newSuffix = "lua"
    @State private var sharedFile: Entry?
    @State private var opened: URL?
    @State private var photoTools = false
    @AppStorage("album") private var allowAlbum = Sample.album
    @AppStorage("editNew") private var editNew = false
    @State private var prompt = false
    @State private var removal: Entry?
    @State private var archiving = false
    @State private var importing = false
    @State private var error = ""

    private var visible: [Entry] {
        entries.filter { (!dots || !$0.name.hasPrefix(".")) &&
            (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }.sorted {
            let a = desc ? $1 : $0, b = desc ? $0 : $1
            switch sort {
            case 0: return (a.info.creationDate ?? .distantPast) < (b.info.creationDate ?? .distantPast)
            case 1: return (a.info.contentModificationDate ?? .distantPast) < (b.info.contentModificationDate ?? .distantPast)
            case 3: return a.folder && !b.folder
            case 4: return (a.info.fileSize ?? 0) < (b.info.fileSize ?? 0)
            default: return a.name.localizedStandardCompare(b.name) == .orderedAscending
            }
        }
    }

    private func refresh() {
        do {
            let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey,
                .creationDateKey, .contentModificationDateKey, .fileSizeKey]
            entries = try FileManager.default.contentsOfDirectory(at: directory,
                includingPropertiesForKeys: Array(keys)).compactMap { url in
                let info = try url.resourceValues(forKeys: keys)
                guard info.isSymbolicLink != true, info.isDirectory == true ||
                    (info.isRegularFile == true && (TextDocument.accepts(url) || ["png","zip"].contains(url.pathExtension.lowercased()))) else { return nil }
                return Entry(id: url, info: info)
            }
        } catch { self.error = error.localizedDescription }
    }

    private func change(_ action: String, _ work: () throws -> Void) {
        do { try work(); journal.record(action); refresh() }
        catch { self.error = error.localizedDescription }
    }

    private func saveName() {
        var value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value != ".", value != "..", !value.contains("/"), !value.utf8.contains(0),
              !(dots && value.hasPrefix(".")) else { error = tr("Tên không hợp lệ hoặc đang bị ẩn."); return }
        let suffix = editing?.id.pathExtension ?? newSuffix
        if !folder && !value.lowercased().hasSuffix("." + suffix.lowercased()) { value += "." + suffix }
        let url = directory.appendingPathComponent(value, isDirectory: folder)
        change(editing == nil ? tr("Đã tạo mục") : tr("Đã đổi tên")) {
            if let old = editing { try FileManager.default.moveItem(at: old.id, to: url) }
            else if folder { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false) }
            else {
                let initial = suffix == "lua" ? "return text" : (suffix == "json" ? "{}" : "")
                try Data(initial.utf8).write(to: url, options: .withoutOverwriting)
                if editNew { opened = url }
            }
        }
    }

    private func ask(_ isFolder: Bool, _ entry: Entry? = nil, suffix: String = "lua") {
        newSuffix = suffix
        editing = entry; name = entry?.name ?? ""; folder = isFolder; prompt = true
    }

    private func duplicate(_ item: Entry) {
        change(tr("Đã nhân bản")) {
            let base = item.id.deletingPathExtension().lastPathComponent
            let suffix = item.id.pathExtension
            var n = 1
            var target: URL
            repeat {
                let label = n == 1 ? "\(base) copy" : "\(base) copy \(n)"
                target = directory.appendingPathComponent(label).appendingPathExtension(suffix)
                n += 1
            } while FileManager.default.fileExists(atPath: target.path)
            try FileManager.default.copyItem(at: item.id, to: target)
        }
    }

    private func move(_ item: Entry, to destination: URL) {
        moving = nil
        guard verified, !awaitingNetwork, Date() < expiry else { return }
        change(tr("Đã di chuyển mục")) {
            let target = destination.appendingPathComponent(item.name)
            guard !FileManager.default.fileExists(atPath: target.path) else {
                throw CocoaError(.fileWriteFileExists)
            }
            try FileManager.default.moveItem(at: item.id, to: target)
        }
    }

    @ViewBuilder private func row(_ item: Entry) -> some View {
        NavigationLink {
            if item.folder { AnyView(Explorer(goHome: goHome, directory: item.id, expiry: expiry,
                                              verified: verified, awaitingNetwork: awaitingNetwork)) }
            else { editor(item.id) }
        } label: {
            Label {
                VStack(alignment: .leading) {
                    Text(ext && !item.folder ? item.id.deletingPathExtension().lastPathComponent : item.name)
                    if !hideSubtitle {
                        Text(item.folder ? tr("Thư mục") : String(format: tr("%@ · %ld byte"), item.id.pathExtension.uppercased(), item.info.fileSize ?? 0))
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
            } icon: { Image(systemName: item.folder ? "folder.fill" : "doc.text") }
        }
        .contextMenu {
            Button(tr("Chi tiết mục")) { details = item }
            if item.folder || item.id.pathExtension.lowercased() != "zip" {
                Button(tr("Nén thành ZIP")) { archive(item.id) }
            }
            Button(tr("Đổi tên")) { ask(item.folder, item) }
            Button(tr("Di chuyển…")) { moving = item }
            if !item.folder {
                Button(tr("Nhân bản")) { duplicate(item) }
                if #available(iOS 16, *) {
                    ShareLink(item: item.id)
                } else {
                    Button { sharedFile = item } label: {
                        Label(tr("Chia sẻ"), systemImage: "square.and.arrow.up")
                    }
                }
            }
            Button(tr("Xóa"), role: .destructive) { removal = item }
        }
    }

    private func archive(_ url: URL) {
        guard !archiving, verified, Date() < expiry else { return }
        archiving = true
        Task {
            defer { archiving = false }
            do {
                try await Task.detached { try DocumentArchive.compress(url) }.value
                journal.record(tr("Đã nén ZIP"))
                refresh()
            } catch { self.error = error.localizedDescription }
        }
    }

    @ViewBuilder private func editor(_ url: URL) -> some View {
        if url.pathExtension.lowercased() == "lua" { Studio(expiry: expiry, verified: verified, file: url) }
        else if url.pathExtension.lowercased() == "png" { ImageLab(file: url, directory: directory) }
        else if url.pathExtension.lowercased() == "zip" { ArchivePanel(url: url) }
        else { DocumentView(url: url) }
    }

    var body: some View {
        List {
            if showHome {
                Button(action: goHome) {
                    Label(tr("Thư mục chính"), systemImage: "house")
                }.disabled(directory == Self.home && query.isEmpty)
            }
            if !error.isEmpty {
                Button { error = "" } label: {
                    Label(error, systemImage: "xmark.circle").foregroundColor(.red)
                }.accessibilityHint(tr("Đóng"))
            }
            if visible.isEmpty { Text(tr("Chưa có mục phù hợp. Nhấn + để tạo hoặc nhập script.")) }
            ForEach(visible) { item in row(item) }
        }
        .pushDestination(isPresented: Binding(get: { opened != nil }, set: { if !$0 { opened = nil } })) {
            if let url = opened { editor(url) }
        }
        .pushDestination(isPresented: $photoTools) {
            ImageLab(directory: directory)
        }
        .disabled(archiving)
        .overlay { if archiving { ProgressView() } }
        .navigationTitle(directory == Self.home ? tr("Tệp của tôi") : directory.lastPathComponent)
        .searchable(text: $query, prompt: tr("Tìm theo tên"))
        .onAppear { refresh() }.refreshable { refresh() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    if allowAlbum { Button(tr("Công cụ ảnh")) { photoTools = true } }
                    Button(tr("Script Lua mới")) { ask(false) }
                    Button(tr("Văn bản mới")) { ask(false, suffix: "txt") }
                    Button(tr("Tệp JSON mới")) { ask(false, suffix: "json") }
                    Button(tr("Thư mục mới")) { ask(true) }
                    Button(tr("Nhập Lua, TXT, JSON, XML, strings, snippet hoặc ZIP")) { importing = true }
                } label: { Image(systemName: "plus") }
                .accessibilityLabel(tr("Tạo mới"))
                .disabled(archiving)
            }
        }
        .sheet(item: $sharedFile) { ActivitySheet(item: $0.id) }
        .namePrompt(editing == nil ? tr("Tạo mới") : tr("Đổi tên"), presented: $prompt, name: $name, save: saveName)
        .confirmationDialog(tr("Xóa cả nội dung bên trong?"), isPresented: Binding(
            get: { removal != nil }, set: { if !$0 { removal = nil } }), titleVisibility: .visible,
            presenting: removal) { item in
            Button(String(format: tr("Xóa %@"), item.name), role: .destructive) {
                change(tr("Đã xóa mục")) { try FileManager.default.removeItem(at: item.id) }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            change(tr("Đã nhập tệp")) {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if url.pathExtension.lowercased() == "zip" {
                    let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true, let size = info.fileSize,
                          size <= DocumentArchive.limit + 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    try FileManager.default.copyItem(at: url, to: directory.appendingPathComponent(url.lastPathComponent))
                    return
                }
                guard TextDocument.accepts(url) else { throw CocoaError(.fileReadUnsupportedScheme) }
                let data = Data(try DocumentTools.preview(url).utf8)
                try data.write(to: directory.appendingPathComponent(url.lastPathComponent), options: .withoutOverwriting)
            }
        }
        .onChange(of: awaitingNetwork) { offline in
            if offline { moving = nil; details = nil }
        }
        .sheet(item: $details) { item in
            NavStack {
                ItemDetails(item: item)
                    .toolbar { Button(tr("Đóng")) { details = nil } }
            }
        }
        .sheet(item: $moving) { item in
            MovePicker(item: item, onPick: { move(item, to: $0) }, onCancel: { moving = nil })
                .disabled(!verified || awaitingNetwork)
        }
    }
}

struct MovePicker: View {
    let item: Entry
    let onPick: (URL) -> Void
    let onCancel: () -> Void
    var body: some View {
        NavStack {
            FolderBrowser(directory: Explorer.home, item: item, onPick: onPick)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy"), action: onCancel) }
                }
        }
    }
}

struct FolderBrowser: View {
    let directory: URL
    let item: Entry
    let onPick: (URL) -> Void
    @State private var folders: [URL] = []
    @State private var loadError: String?

    // Không cho chuyển một thư mục vào chính nó hoặc hậu duệ của nó.
    private func forbidden(_ dir: URL) -> Bool {
        item.folder && (dir == item.id || dir.path.hasPrefix(item.id.path + "/"))
    }

    private func load() {
        let found: [URL]
        do {
            found = try FileManager.default.contentsOfDirectory(at: directory,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            loadError = nil
        } catch {
            folders = []
            loadError = error.localizedDescription
            return
        }
        folders = found.filter {
            let v = try? $0.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            return v?.isDirectory == true && v?.isSymbolicLink != true
        }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    var body: some View {
        List {
            Button(tr("Chuyển vào thư mục này")) { onPick(directory) }
                .disabled(forbidden(directory) || directory == item.id.deletingLastPathComponent())
            if let loadError { Text(verbatim: loadError).foregroundColor(.red) }
            ForEach(folders, id: \.self) { sub in
                NavigationLink {
                    FolderBrowser(directory: sub, item: item, onPick: onPick)
                } label: {
                    Label(sub.lastPathComponent, systemImage: "folder.fill")
                }.disabled(forbidden(sub))
            }
        }
        .navigationTitle(directory == Explorer.home ? tr("Chọn thư mục đích") : directory.lastPathComponent)
        .onAppear(perform: load)
    }
}

private struct ItemDetails: View {
    let item: Entry
    @State private var content = ""
    @State private var failure = ""

    var body: some View {
        List {
            valueRow(tr("Tên"), value: item.name)
            valueRow(tr("Loại mục"), value: item.folder ? tr("Thư mục") : item.id.pathExtension.uppercased())
            if let size = item.info.fileSize, !item.folder {
                valueRow(tr("Kích thước của mục"), value: "\(size) byte")
            }
            if let date = item.info.creationDate {
                valueRow(tr("Ngày tạo"), value: date.formatted())
            }
            if let date = item.info.contentModificationDate {
                valueRow(tr("Ngày thay đổi"), value: date.formatted())
            }
            if !item.folder && TextDocument.accepts(item.id) {
                Section(tr("Xem trước")) {
                    if !failure.isEmpty { Text(failure).foregroundColor(.red) }
                    else { Text(verbatim: content).font(.system(.body, design: .monospaced)).textSelection(.enabled) }
                }
            }
        }
        .navigationTitle(tr("Chi tiết mục"))
        .task(id: item.id) {
            guard !item.folder, TextDocument.accepts(item.id) else { return }
            do { content = try DocumentTools.preview(item.id) }
            catch { failure = error.localizedDescription }
        }
    }
}

private extension View {
    @ViewBuilder func namePrompt(_ title: String, presented: Binding<Bool>, name: Binding<String>,
                                 save: @escaping () -> Void) -> some View {
        if #available(iOS 16, *) {
            alert(title, isPresented: presented) {
                TextField(tr("Tên"), text: name)
                Button(tr("Lưu"), action: save)
                Button(tr("Hủy"), role: .cancel) {}
            }
        } else {
            sheet(isPresented: presented) {
                NavStack {
                    Form { TextField(tr("Tên"), text: name) }
                        .navigationTitle(title)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(tr("Hủy")) { presented.wrappedValue = false }
                            }
                            ToolbarItem(placement: .confirmationAction) {
                                Button(tr("Lưu")) { presented.wrappedValue = false; save() }
                            }
                        }
                }
            }
        }
    }
}
