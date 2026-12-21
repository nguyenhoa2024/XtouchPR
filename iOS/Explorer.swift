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
    @AppStorage("noIdle") private var noIdle = false
    @AppStorage("scriptEndHint") private var endHint = false
    @AppStorage("showTouchPose") private var showPose = false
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
        if matches([tr("Tự động hóa"), tr("Giữ màn hình sáng khi mở app"), tr("Thông báo khi script kết thúc"),
                    tr("Hiện điểm chạm của script")]) {
            Section {
                Toggle(tr("Giữ màn hình sáng khi mở app"), isOn: $noIdle)
                    .onChange(of: noIdle) { _ in
                        #if os(iOS)
                        MocIdle.apply()
                        #endif
                    }
                Toggle(tr("Thông báo khi script kết thúc"), isOn: $endHint)
                Toggle(tr("Hiện điểm chạm của script"), isOn: $showPose)       // show_user_touch_pose gốc
                    .onChange(of: showPose) { on in
                        #if os(iOS)
                        _ = moc_hid_show_pose(on ? 1 : 0)
                        #endif
                    }
            } header: { Text(tr("Tự động hóa")) } footer: {
                Text(tr("Chỉ có hiệu lực khi XtouchPR đang mở ở foreground (iOS không cho app nền giữ màn hình sáng hay hiện thông báo phủ)."))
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
                            noIdle = false; endHint = false; showPose = false
                            #if os(iOS)
                            MocIdle.apply()
                            _ = moc_hid_show_pose(0)
                            #endif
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
    @State private var openWith: OpenWithTarget?
    @State private var opened: URL?
    @State private var photoTools = false
    @AppStorage("album") private var allowAlbum = Sample.album
    @AppStorage("editNew") private var editNew = false
    @State private var prompt = false
    @State private var removal: Entry?
    @State private var archiving = false
    @State private var importing = false
    @State private var urlPrompt = false
    @State private var urlText = ""
    @State private var downloading = false
    @State private var selecting = false          // chọn nhiều (như "%lu Selected" của bản gốc)
    @State private var picked = Set<URL>()
    @State private var confirmBatch = false
    @State private var error = ""
    @AppStorage(AutomationHost.selectedScriptKey) private var selectedScript = ""

    private func relativePath(_ url: URL) -> String {
        let home = Explorer.home.standardizedFileURL.resolvingSymlinksInPath().path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return PathBytes.inside(path, home) ?? ""
    }

    /// Script đã chọn đi theo khi đổi tên/di chuyển (chính tệp hoặc thư mục cha); bị xoá -> bỏ chọn.
    private func followSelection(fromRel oldRel: String, to new: URL?) {
        guard !oldRel.isEmpty, !selectedScript.isEmpty,
              let tail = selectedScript == oldRel ? Optional("") : PathBytes.inside(selectedScript, oldRel).map({ "/" + $0 }) else { return }
        guard let new else { AutomationHost.shared.selectScript(nil); selectedScript = ""; return }
        let newRel = relativePath(new)
        guard !newRel.isEmpty else { AutomationHost.shared.selectScript(nil); selectedScript = ""; return }
        selectedScript = newRel + tail
    }

    private func runScript(_ url: URL) {
        guard verified, !awaitingNetwork, Date() < expiry else { return }
        AutomationHost.shared.runFile(url) { ok, message in
            if !ok { error = message }
        }
    }

    private var visible: [Entry] {
        entries.filter { (!dots || !PathBytes.hidden($0.name)) &&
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
                // Như bản gốc: hiện MỌI thư mục + tệp thường (không theo symlink). Tệp không phải văn bản/PNG/ZIP
                // mở bằng QuickLook (chỉ xem).
                guard info.isSymbolicLink != true, info.isDirectory == true || info.isRegularFile == true else { return nil }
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
        guard !value.isEmpty, !PathBytes.isDotOrDotDot(value), !PathBytes.hasSlash(value), !value.utf8.contains(0),
              !(dots && PathBytes.hidden(value)) else { error = tr("Tên không hợp lệ hoặc đang bị ẩn."); return }
        let suffix = editing?.id.pathExtension ?? newSuffix
        if !folder && !suffix.isEmpty && !PathBytes.hasExtension(value, suffix) { value += "." + suffix }
        let url = directory.appendingPathComponent(value, isDirectory: folder)
        change(editing == nil ? tr("Đã tạo mục") : tr("Đã đổi tên")) {
            if let old = editing {
                let oldRel = relativePath(old.id)          // tính TRƯỚC khi đổi (đường dẫn cũ còn tồn tại)
                try FileManager.default.moveItem(at: old.id, to: url)
                followSelection(fromRel: oldRel, to: url)
            }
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
            let oldRel = relativePath(item.id)
            try FileManager.default.moveItem(at: item.id, to: target)
            followSelection(fromRel: oldRel, to: target)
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
            } icon: {
                Image(systemName: selectedScript == relativePath(item.id) && !item.folder ? "checkmark.circle.fill" : Self.symbol(item))
            }
        }
        .contextMenu {
            Button(tr("Chi tiết mục")) { details = item }
            if item.folder || item.id.pathExtension.lowercased() != "zip" {
                Button(tr("Nén thành ZIP")) { archive(item.id) }
            }
            Button(tr("Đổi tên")) { ask(item.folder, item) }
            Button(tr("Di chuyển…")) { moving = item }
            if !item.folder && item.id.pathExtension.lowercased() == "lua" {
                Button { runScript(item.id) } label: { Label(tr("Chạy bằng engine"), systemImage: "play.fill") }
                    .disabled(AutomationHost.shared.running)
                if selectedScript == relativePath(item.id) {
                    Button { AutomationHost.shared.selectScript(nil); selectedScript = "" } label: {
                        Label(tr("Bỏ chọn script"), systemImage: "checkmark.circle")
                    }
                } else {
                    Button { AutomationHost.shared.selectScript(item.id); selectedScript = relativePath(item.id) } label: {
                        Label(tr("Chọn làm script chạy"), systemImage: "checkmark.circle.fill")
                    }
                }
            }
            if !item.folder {
                Menu(tr("Mở bằng…")) {
                    ForEach(OpenWith.choices(for: item.id)) { v in
                        Button(v == OpenWith.defaultViewer(item.id) ? tr(v.titleKey) + " · " + tr("mặc định") : tr(v.titleKey)) {
                            openWith = OpenWithTarget(url: item.id, viewer: v)
                        }
                    }
                }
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

    /// Xoá các mục đã chọn: từng mục độc lập (một mục lỗi không chặn mục khác), script đã chọn được bỏ chọn nếu bị xoá.
    private func removePicked() {
        var failed = 0, removed = 0
        let scope = picked.intersection(visible.map(\.id))     // chỉ xoá mục đang hiển thị (đúng như đã xác nhận)
        for url in scope.sorted(by: { $0.path.count > $1.path.count }) {
            let oldRel = relativePath(url)
            do { try FileManager.default.removeItem(at: url); followSelection(fromRel: oldRel, to: nil); removed += 1 }
            catch { failed += 1 }
        }
        if removed > 0 { journal.record(String(format: tr("Đã xóa %ld mục"), removed)) }
        if failed > 0 { error = String(format: tr("Không xóa được %ld mục."), failed) }
        picked.removeAll()
        selecting = false
        refresh()
    }

    /// Nhập một tệp từ ứng dụng Tệp NGOÀI main (R8-06): giữ quyền security-scoped suốt thao tác; văn bản qua
    /// DocumentTools.preview (UTF-8, <= 256 KiB, không cắt cụt); ZIP/tệp khác chép theo khối có trần (copyBounded).
    private func importFile(_ url: URL) {
        guard !downloading else { return }
        downloading = true
        let target = directory.appendingPathComponent(url.lastPathComponent)
        Task {
            defer { downloading = false }
            do {
                try await Task.detached(priority: .userInitiated) {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true else {
                        throw CocoaError(.fileReadUnsupportedScheme)
                    }
                    let zip = url.pathExtension.lowercased() == "zip"
                    if zip || !TextDocument.accepts(url) {
                        try FileDownload.copyBounded(from: url, to: target,
                                                     limit: zip ? DocumentArchive.limit + 1024 * 1024 : FileDownload.limit)
                    } else {
                        let data = Data(try DocumentTools.preview(url).utf8)
                        try data.write(to: target, options: .withoutOverwriting)
                    }
                }.value
                journal.record(tr("Đã nhập tệp"))
                refresh()
            } catch { self.error = error.localizedDescription }
        }
    }

    /// Tải tệp từ URL vào thư mục này (FileDownload: http/https, trần 200 MiB, tên an toàn, không ghi đè).
    private func download() {
        guard !downloading, verified, !awaitingNetwork, Date() < expiry else { return }
        guard let url = FileDownload.validURL(urlText) else { error = tr("URL không hợp lệ (cần http/https)."); return }
        #if canImport(Darwin)
        downloading = true
        let dir = directory
        Task {
            defer { downloading = false }
            do {
                let saved = try await FileDownload.fetch(url, into: dir)
                urlText = ""
                journal.record(String(format: tr("Đã tải %@"), saved.lastPathComponent))
                refresh()
            } catch FileDownload.Failure.tooLarge {
                self.error = tr("Tệp vượt 200 MiB.")
            } catch FileDownload.Failure.badStatus(let code) {
                self.error = String(format: tr("Máy chủ trả mã HTTP %ld."), code)
            } catch { self.error = error.localizedDescription }
        }
        #endif
    }

    private static func symbol(_ item: Entry) -> String {
        if item.folder { return "folder.fill" }
        guard let type = UTType(filenameExtension: item.id.pathExtension) else { return "doc" }
        if type.conforms(to: .image) { return "photo" }
        if type.conforms(to: .movie) || type.conforms(to: .video) { return "film" }
        if type.conforms(to: .audio) { return "music.note" }
        if type.conforms(to: .pdf) { return "doc.richtext" }
        if type.conforms(to: .archive) { return "doc.zipper" }
        if type.conforms(to: .html) { return "globe" }
        return "doc.text"
    }

    /// Trình mặc định theo đuôi (OpenWith.defaultViewer — cùng thứ tự rẽ nhánh như trước).
    @ViewBuilder private func editor(_ url: URL) -> some View { viewer(OpenWith.defaultViewer(url), url) }

    @ViewBuilder private func viewer(_ v: OpenWith.Viewer, _ url: URL) -> some View {
        switch v {
        case .studio: Studio(expiry: expiry, verified: verified, file: url)
        case .image: ImageLab(file: url, directory: directory)
        case .archive: ArchivePanel(url: url)
        case .sqlite: SQLiteViewer(url: url)
        case .text: DocumentView(url: url)
        case .quickLook:
            #if os(iOS)
            QuickLookPreview(url: url).navigationTitle(url.lastPathComponent).ignoresSafeArea(edges: .bottom)
            #else
            Text(url.lastPathComponent)
            #endif
        }
    }

    var body: some View {
        List(selection: $picked) {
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
        .disabled(archiving || downloading)
        .overlay { if archiving || downloading { ProgressView() } }
        .environment(\.editMode, .constant(selecting ? .active : .inactive))
        .navigationTitle(selecting ? String(format: tr("Đã chọn %ld"), picked.count)
                         : (directory == Self.home ? tr("Tệp của tôi") : directory.lastPathComponent))
        .searchable(text: $query, prompt: tr("Tìm theo tên"))
        .onAppear { refresh() }.refreshable { refresh() }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(selecting ? tr("Xong") : tr("Chọn")) {
                    selecting.toggle()
                    picked.removeAll()
                }
                .disabled(entries.isEmpty && !selecting)
            }
            ToolbarItemGroup(placement: .bottomBar) {
                if selecting {
                    let all = Set(visible.map(\.id))
                    Button(!all.isEmpty && all.isSubset(of: picked) ? tr("Bỏ chọn tất cả") : tr("Chọn tất cả")) {
                        if !all.isEmpty && all.isSubset(of: picked) { picked.subtract(all) } else { picked.formUnion(all) }
                    }
                    Spacer()
                    Button(role: .destructive) { confirmBatch = true } label: {
                        Label(tr("Xóa"), systemImage: "trash")
                    }
                    .disabled(picked.isEmpty)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    if allowAlbum { Button(tr("Công cụ ảnh")) { photoTools = true } }
                    Button(tr("Script Lua mới")) { ask(false) }
                    Button(tr("Văn bản mới")) { ask(false, suffix: "txt") }
                    Button(tr("Tệp JSON mới")) { ask(false, suffix: "json") }
                    Button(tr("Tệp trống (tên tuỳ ý)")) { ask(false, suffix: "") }
                    Button(tr("Thư mục mới")) { ask(true) }
                    Button(tr("Nhập tệp từ ứng dụng Tệp")) { importing = true }
                    Button(tr("Tải tệp từ URL")) { urlPrompt = true }
                } label: { Image(systemName: "plus") }
                .accessibilityLabel(tr("Tạo mới"))
                .disabled(archiving || downloading)
            }
        }
        .sheet(item: $sharedFile) { ActivitySheet(item: $0.id) }
        // "Mở bằng…": trình người dùng chọn, trong sheet riêng (đóng bằng nút Đóng hoặc vuốt xuống).
        .sheet(item: $openWith, onDismiss: refresh) { target in
            NavigationView {
                viewer(target.viewer, target.url)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { openWith = nil } }
                    }
            }
            .navigationViewStyle(.stack)
        }
        .namePrompt(editing == nil ? tr("Tạo mới") : tr("Đổi tên"), presented: $prompt, name: $name, save: saveName)
        .namePrompt(tr("Tải tệp từ URL"), presented: $urlPrompt, name: $urlText, field: "https://", save: download)
        .confirmationDialog(tr("Xóa cả nội dung bên trong?"), isPresented: Binding(
            get: { removal != nil }, set: { if !$0 { removal = nil } }), titleVisibility: .visible,
            presenting: removal) { item in
            Button(String(format: tr("Xóa %@"), item.name), role: .destructive) {
                change(tr("Đã xóa mục")) {
                    let oldRel = relativePath(item.id)
                    try FileManager.default.removeItem(at: item.id)
                    followSelection(fromRel: oldRel, to: nil)
                }
            }
        }
        // Chọn nhiều CHỈ trong các mục đang hiển thị: đổi bộ lọc/danh sách -> bỏ chọn mục bị ẩn (R8-07).
        .onChange(of: visible.map(\.id)) { ids in picked.formIntersection(ids) }
        .confirmationDialog(String(format: tr("Xóa %ld mục đã chọn (gồm cả nội dung thư mục)?"), picked.count),
                            isPresented: $confirmBatch, titleVisibility: .visible) {
            Button(tr("Xóa"), role: .destructive) { removePicked() }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            switch result {
            case .success(let url): importFile(url)
            case .failure(let failure): error = failure.localizedDescription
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
        item.folder && (dir == item.id || PathBytes.inside(dir.path, item.id.path) != nil)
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
                                 field: String? = nil, save: @escaping () -> Void) -> some View {
        if #available(iOS 16, *) {
            alert(title, isPresented: presented) {
                TextField(field ?? tr("Tên"), text: name)
                Button(tr("Lưu"), action: save)
                Button(tr("Hủy"), role: .cancel) {}
            }
        } else {
            sheet(isPresented: presented) {
                NavStack {
                    Form { TextField(field ?? tr("Tên"), text: name) }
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
