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
    @AppStorage(AutomationHost.guardKey) private var guardRun = false
    @AppStorage("scriptSockets") private var scriptSockets = true
    @AppStorage("selectLaunched") private var selectLaunched = false
    @State private var language = AppLanguage.current
    @AppStorage(RespringWatch.key) private var homeAfterRespring = false
    @State private var respringNote = ""
    private func applyRespringWatch() {
        Task { respringNote = await Task.detached { RespringWatch.apply() }.value ?? "" }
    }
    private func matches(_ labels: [String]) -> Bool {
        let words = filter.trimmingCharacters(in: .whitespaces)
        return words.isEmpty || labels.contains { $0.localizedCaseInsensitiveContains(words) }
    }
    // Every label of a section: the search must find each of them (tests/ui_matrix.py compares).
    private var filesLabels: [String] {
        [tr("Quản lý tệp"), tr("Sắp xếp"), tr("Thứ tự"), tr("Ẩn tệp có dấu chấm"), tr("Ẩn đuôi tệp đã biết"), tr("Mở tệp sau khi tạo"), tr("Hiện thư mục chính"),
         tr("Ẩn nhãn thao tác"), tr("Chọn script vừa chạy"), tr("Gợi ý tải liên kết trong bộ nhớ tạm")]
    }
    private var editorLabels: [String] {
        [tr("Trình soạn thảo"), tr("Phông chữ"), tr("Màu cú pháp"), tr("Thụt lề theo dòng trước"), tr("Dùng khoảng trắng thay cho Tab"), tr("Viết hoa đầu câu trong mã"),
         tr("Tự sửa trong mã"), String(format: tr("Cỡ chữ %d"), size), String(format: tr("Thụt lề %d dấu cách"), indent), tr("Giao diện"), tr("Cho phép chọn ảnh"), tr("Chạy Lua sau OCR")] + CodeSettings.labels
    }
    private var runLabels: [String] {
        [tr("Tự động hóa"), tr("Giữ màn hình sáng khi mở app"), tr("Thông báo khi script kết thúc"), tr("Tự chạy lại script khi dịch vụ lỗi"),
         tr("Hiện điểm chạm của script"), tr("Cho script dùng socket mạng (LuaSocket)")]
    }
    private var respringLabels: [String] { [tr("Tự vào Home sau respring"), "respring"] }
    private var languageLabels: [String] { [tr("Ngôn ngữ")] + AppLanguage.allCases.map(\.name) }
    private var resetLabels: [String] { [tr("Khôi phục cài đặt mặc định")] }
    private var nothing: Bool { ![filesLabels, editorLabels, runLabels, respringLabels, DaemonsOption.labels, languageLabels, resetLabels].contains(where: matches) }
    var body: some View {
        Section { TextField(tr("Tìm nhóm cài đặt"), text: $filter).mocAutocorrectionDisabled() }
        if nothing { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
        if matches(filesLabels) {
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
                Toggle(tr("Chọn script vừa chạy"), isOn: $selectLaunched)
                Toggle(tr("Gợi ý tải liên kết trong bộ nhớ tạm"), isOn: $detect)
            }
        }
        if matches(editorLabels) {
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
        if matches(runLabels) {
            Section {
                Toggle(tr("Giữ màn hình sáng khi mở app"), isOn: $noIdle)
                    .onChange(of: noIdle) { _ in
                        #if os(iOS)
                        MocIdle.apply()
                        #endif
                    }
                Toggle(tr("Thông báo khi script kết thúc"), isOn: $endHint)
                Toggle(tr("Tự chạy lại script khi dịch vụ lỗi"), isOn: $guardRun)
                Toggle(tr("Hiện điểm chạm của script"), isOn: $showPose)       // show_user_touch_pose gốc
                    .onChange(of: showPose) { on in
                        #if os(iOS)
                        _ = moc_hid_show_pose(on ? 1 : 0)
                        #endif
                    }
            } header: { Text(tr("Tự động hóa")) } footer: {
                Text(tr("Giữ màn hình sáng chỉ có hiệu lực khi XtouchPR đang mở. Thông báo và điểm chạm hiện trên mọi ứng dụng."))
            }
            Section { Toggle(tr("Cho script dùng socket mạng (LuaSocket)"), isOn: $scriptSockets) } footer: {   // đọc ở moc_host_app_str("script_sockets")
                Text(tr("Khi bật, script mở được kết nối TCP/UDP trực tiếp tới máy bất kỳ. Chỉ bật cho script bạn tin tưởng."))
            }
        }
        if matches(respringLabels) {
            Section {
                Toggle(tr("Tự vào Home sau respring"), isOn: $homeAfterRespring).onChange(of: homeAfterRespring) { _ in applyRespringWatch() }
                if !respringNote.isEmpty { Text(respringNote).font(.footnote).foregroundColor(.red) }
            } footer: { Text(tr("Mỗi lần SpringBoard khởi động lại, máy tự bật màn hình và vào màn hình chính. Máy có mật mã chỉ được bật màn hình. Sau khi tắt nguồn, mở XtouchPR một lần để chạy lại.")) }
        }
        if matches(DaemonsOption.labels) { DaemonsOption() }
        if matches(languageLabels) {
            Section {
                Picker(tr("Ngôn ngữ"), selection: $language) { ForEach(AppLanguage.allCases) { Text($0.name).tag($0) } }
                    .onChange(of: language) { $0.apply() }
            } footer: { Text(tr("Mở lại ứng dụng để đổi ngôn ngữ.")) }
        }
        if matches(resetLabels) {
            Section {
                Button(tr("Khôi phục cài đặt mặc định"), role: .destructive) { confirmReset = true }
                    .confirmationDialog(tr("Đặt lại tùy chọn? Tệp, nhật ký và giấy phép sẽ được giữ nguyên."), isPresented: $confirmReset, titleVisibility: .visible) {
                        Button(tr("Khôi phục cài đặt mặc định"), role: .destructive) {
                            CodeSettings.reset()
                            sort = Sample.sort; desc = Sample.descending
                            dots = Sample.hideDots; ext = Sample.hideExtension
                            album = Sample.album; showHome = false; hideSubtitle = false
                            size = 16; indent = 4; theme = 0; auto = true; detect = false; editNew = false
                            noIdle = false; endHint = false; showPose = false; selectLaunched = false; scriptSockets = true; guardRun = false
                            language = .system; AppLanguage.system.apply()
                            homeAfterRespring = false                               // onChange ends the helper
                            for key in [OpenWith.savedKey, ScriptLog.enabledKey, TouchRecorder.upKey, TouchRecorder.downKey, TouchRecorder.oldKey] { UserDefaults.standard.removeObject(forKey: key) }
                            #if os(iOS)
                            if UserDefaults.standard.bool(forKey: Daemons.key) { UserDefaults.standard.set(false, forKey: Daemons.key); Daemons.changed() }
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

extension DragPayload {
    /// Khai trong Info.plist (UTExportedTypeDeclarations, project.yml).
    static let utType = UTType(exportedAs: DragPayload.type)
}

/// Khung xem một tệp theo trình đã chọn — dùng chung cho màn hình đẩy (iPhone), cột nội dung (iPad) và "Mở bằng…".
struct FileViewer: View {
    let viewer: OpenWith.Viewer
    let url: URL
    let expiry: Date
    let verified: Bool

    var body: some View {
        switch viewer {
        case .studio: Studio(expiry: expiry, verified: verified, file: url)
        case .image: ImageLab(file: url, directory: url.deletingLastPathComponent())
        case .archive: ArchivePanel(url: url)
        case .sqlite: SQLiteViewer(url: url)
        case .text: DocumentView(url: url)
        case .object: ObjectViewer(url: url)
        case .log: LogViewer(url: url)
        case .web:
            #if os(iOS)
            HtmlViewer(url: url).navigationTitle(url.lastPathComponent).ignoresSafeArea(edges: .bottom)
            #else
            Text(url.lastPathComponent)
            #endif
        case .install: PackageInstaller(url: url)
        case .quickLook:
            #if os(iOS)
            QuickLookPreview(url: url).navigationTitle(url.lastPathComponent).ignoresSafeArea(edges: .bottom)
            #else
            Text(url.lastPathComponent)
            #endif
        }
    }
}

struct Explorer: View {
    /// Thư mục chính: Documents của ứng dụng; bản ký không có container -> thư mục con riêng (AppScope).
    nonisolated static let home: URL = AppScope.documents
    /// Where the app opens, as the original: scripts live here.
    nonisolated static let scripts: URL = home.appendingPathComponent("lua/scripts", isDirectory: true)
    let goHome: () -> Void
    let directory: URL
    let expiry: Date
    let verified: Bool
    let awaitingNetwork: Bool
    @EnvironmentObject var journal: Journal
    @EnvironmentObject private var router: DetailRouter
    @Environment(\.openInDetail) private var openInDetail
    @AppStorage("sort") var sort = Sample.sort
    @AppStorage("desc") var desc = Sample.descending
    @AppStorage("dots") var dots = Sample.hideDots
    @AppStorage("ext") var ext = Sample.hideExtension
    @AppStorage("home") private var showHome = false
    @AppStorage("hideSubtitle") var hideSubtitle = false
    /// Khoá nơi đang được kéo tới (để tô sáng); nil = không có.
    @State private var hover: String?
    @StateObject private var model = ExplorerModel()
    @State private var onScreen = false
    @State private var details: Entry?
    @State private var placing: Placement?       // đang chọn thư mục đích để chuyển/chép/đặt liên kết
    @State private var query = ""
    @State private var name = ""
    @State private var editing: Entry?
    @State private var folder = false
    @State private var newSuffix = "lua"
    @State private var sharedFile: Entry?
    @State private var openWith: OpenWithTarget?
    @State private var opened: URL?
    @State private var browsing: URL?            // "Xem nội dung gói"
    @State private var aboutPackage: Entry?
    @State private var xpaClash: XpaClash?
    @State private var badSnippet: BadSnippet?
    private struct BadSnippet { let url: URL, why: String }
    @State private var snippet: Entry?           // .snippet có output: chạy riêng
    @State private var photoTools = false
    @AppStorage("album") private var allowAlbum = Sample.album
    @AppStorage("editNew") private var editNew = false
    @State private var prompt = false
    @State private var nameProblem = ""         // why the typed name was refused: the prompt comes again with the same text
    @State private var removal: Entry?
    @State private var archiving = false
    @State private var importing = false
    @State private var urlPrompt = false
    @State private var urlText = ""
    @State private var downloading = false
    @ObservedObject private var clipboard = FileClipboard.shared
    @State private var revealed: URL?            // row whose actions are open (info button)
    @State private var adding = false            // sheet of the "new" button
    @State private var makingItem = false        // kinds of new item
    @State private var showJournal = false
    @State private var sharedFiles: SharedFiles?
    @State private var selecting = false          // chọn nhiều (như "%lu Selected" của bản gốc)
    @State private var picked = Set<URL>()
    @State private var pickedFiles: [URL: FileOps.FileID] = [:]        // mục nào trên đĩa lúc được chọn
    @State private var confirmBatch = false
    @State private var batchLoses = false        // trong nhóm sắp xoá có thay đổi chưa lưu
    @State private var working = false           // đang ghi/xoá/đổi tên ngoài main
    @State private var progress: (done: Int, total: Int)?
    @State private var job: Task<Void, Never>?   // the task blocking the screen, so Cancel can stop it
    @State private var amount = ""               // downloaded amount
    @State private var suffixChange: SuffixChange?
    @AppStorage(OpenWith.revisionKey) private var viewerRevision = 0
    @State private var error = ""
    @State private var locking: Placement?       // các mục chờ đặt mật khẩu ZIP
    @State private var scanned: String?          // nội dung mã vừa quét, không phải địa chỉ web
    @State private var offerURL = false          // bộ nhớ tạm đang có liên kết
    @AppStorage("pasteDetect") private var pasteDetect = false
    @AppStorage("selectLaunched") private var selectLaunched = false
    @AppStorage(AutomationHost.selectedScriptKey) private var selectedScript = ""

    private func relativePath(_ url: URL) -> String { Self.folderComps(url)?.joined(separator: "/") ?? "" }

    /// Chỉ để VẼ (thanh đường dẫn, so thư mục): theo lần đọc gần nhất, không chạm hệ tệp mỗi lần dựng giao diện.
    private var shownComps: [String] { model.dir ?? PathBytes.inside(directory.path, Self.home.path).map { PathBytes.split($0) } ?? [] }
    private var display: ExplorerModel.Display { .init(order: .init(field: sort, descending: desc), hideDots: dots, query: query) }
    private var allowed: Bool { verified && !awaitingNetwork && Date() < expiry }
    private var blocked: Bool { archiving || downloading || working }
    private struct SuffixChange { let old: String, new: String, changed: String, kept: String }

    /// Runs a screen-blocking task; Cancel cancels exactly this task.
    private func start(_ work: @escaping @MainActor () async -> Void) { job = Task { @MainActor in await work(); job = nil } }

    /// Thành phần tương đối Documents của thư mục đang xem ([] = CHÍNH Documents). Thư mục không còn nằm trong Documents (vd. vừa bị thay bằng liên kết ra ngoài)
    /// -> [".."]: AnchoredFS/FileOps từ chối thành phần này nên mọi thao tác dừng lại, thay vì nhầm sang mục cùng tên ở Documents.
    private var dirComps: [String] { Self.folderComps(directory) ?? [".."] }
    /// Thành phần của CHÍNH mục (không theo liên kết ở tên cuối).
    private func comps(_ item: Entry) -> [String] { dirComps + [item.name] }
    /// The same for an item that may come from another folder (clipboard).
    private func origin(_ item: Entry) -> [String] { (Self.folderComps(item.id.deletingLastPathComponent()) ?? [".."]) + [item.name] }
    /// Nhiều mục của thư mục đang xem: phân giải thư mục MỘT lần (mỗi lần là vài lệnh gọi hệ tệp).
    private func comps(_ items: [Entry]) -> [[String]] { let dir = dirComps; return items.map { dir + [$0.name] } }
    private static func url(_ comps: [String]) -> URL {
        comps.isEmpty ? home : home.appendingPathComponent(comps.joined(separator: "/"))
    }

    /// Script đã chọn đi theo khi đổi tên/di chuyển (chính tệp hoặc thư mục cha); bị xoá -> bỏ chọn.
    /// The start-up script and scheduled tasks too; a task whose script was deleted keeps the name and says at its time that the file is gone.
    private func followSelection(fromRel oldRel: String, to new: URL?) {
        guard !oldRel.isEmpty else { return }
        let newRel = new.map(relativePath) ?? ""
        if let now = PathBytes.follow(selectedScript, from: oldRel, to: newRel) {
            if now.isEmpty { AutomationHost.shared.selectScript(nil) }
            selectedScript = now
        }
        let defaults = UserDefaults.standard, key = WebConsoleApi.startupScript
        if let now = PathBytes.follow(defaults.string(forKey: key) ?? "", from: oldRel, to: newRel) { defaults.set(now, forKey: key) }
        if !newRel.isEmpty { Scheduler.shared.scriptMoved(from: oldRel, to: newRel) }
    }

    private func runScript(_ url: URL) {
        guard allowed else { return }
        // Như "Select Launched Script" của bản gốc.
        if selectLaunched { AutomationHost.shared.selectScript(url); selectedScript = relativePath(url) }
        AutomationHost.shared.runFile(url) { ok, message in
            if !ok { error = message }
        }
    }

    /// Chạm vào gói: có giao diện cấu hình -> mở nó; không thì chạy script của gói (tài liệu XPP: Executable/MainInterfaceFile).
    private func openPackage(_ url: URL, run: Bool = false) {
        guard allowed else { return }
        Task {
            let info = await Task.detached { Result { try XppPackage.info(url) } }.value
            switch info {
            case .failure(let e): error = url.lastPathComponent + ": " + e.localizedDescription
            case .success(let i):
                #if os(iOS)
                if !run, !i.interface.isEmpty {
                    let unmet = XppPackage.unmet(i, .current)
                    if unmet.isEmpty { XuiPresenter.shared.show(bundle: url, file: i.interface) } else { error = unmet.joined(separator: "\n") }
                    return
                }
                #endif
                runScript(url)
            }
        }
    }

    /// Tệp .snippet trong lua/scripts: có `output` -> chạy hàng đợi bộ chọn và ghi tệp cạnh nó; không có -> mở như văn bản.
    private func openSnippet(_ item: Entry, _ url: URL) {
        Task {
            let spec = await Task.detached { Result { try SnippetSpec.load(.init(bundle: nil, file: url.path), home: Explorer.home, languages: Array(Locale.preferredLanguages.prefix(8))) } }.value
            switch spec {
            case .success(let s): if s.output.isEmpty { openFile(url) } else { snippet = item }
            case .failure(let e): badSnippet = .init(url: url, why: e.localizedDescription)
            }
        }
    }
    private func saveSnippet(_ url: URL, _ value: XuiValue?) {
        let home = Explorer.home, languages = Array(Locale.preferredLanguages.prefix(8))
        mutate { () -> URL in
            let spec = try SnippetSpec.load(.init(bundle: nil, file: url.path), home: home, languages: languages)
            return try SnippetSpec.save(value, output: spec.output, beside: url)
        } then: { (saved: URL) in journal.record(String(format: tr("Đã lưu %@"), saved.lastPathComponent)) }
    }

    struct XpaClash {
        let file: URL, found: [XppPackage.Existing]
        var names: [String] { found.map(\.name) }
        var title: String { String(format: tr("Đã có gói %@. Thay bằng gói mới?"), names.prefix(6).joined(separator: ", ") + (names.count > 6 ? "… (\(names.count))" : "")) }
    }
    /// Cài gói `.xpa` vào thư mục đang xem; trùng tên -> hỏi trước khi thay.
    private func installPackage(_ file: URL, replacing: [XppPackage.Existing] = []) {
        guard !blocked, allowed else { return }
        archiving = true
        let dir = dirComps
        start {
            defer { archiving = false }
            let done: Result<[String], Error>
            do {
                done = .success(try await OffMain.complete {
                    guard let zip = ZipReader.open(file.path) else { throw XppPackage.Failure(message: tr("Không mở được tệp .xpa (hỏng hoặc không phải ZIP).")) }
                    return try FileWriteGate.exclusive { try XppPackage.install(zip, root: Explorer.home, into: dir, clash: .only(replacing)) }
                })
            } catch { done = .failure(error) }
            switch done {
            case .success(let names): journal.record(String(format: tr("Đã cài gói %@"), names.joined(separator: ", "))); refresh()
            case .failure(let e as XppPackage.Exists): xpaClash = XpaClash(file: file, found: e.found)
            case .failure(let e): error = Task.isCancelled ? "" : e.localizedDescription
            }
        }
    }

    private func refresh() { model.reload(directory) }

    /// Mọi thao tác ghi của màn này: chạy ngoài main, trong khoá ghi chung với Web Control và giải nén (khoá có thể đang bị giữ lâu — không bao giờ chờ nó trên
    /// main), xong mới cập nhật giao diện. `then` chạy trên main khi thành công.
    private func mutate<T>(_ work: @escaping @Sendable () throws -> T, then: @escaping (T) -> Void) {
        guard !blocked else { error = tr("Đang có tác vụ khác."); return }
        working = true
        start {
            defer { working = false; progress = nil }
            do {
                let made = try await OffMain.complete { try FileWriteGate.exclusive(work) }
                error = ""
                then(made)
            } catch { self.error = Task.isCancelled ? "" : error.localizedDescription }
            refresh()
        }
    }

    /// Asks again with the text the user typed, and says what is wrong with it.
    private func askAgain(_ why: String) { nameProblem = why; DispatchQueue.main.async { prompt = true } }

    private func saveName() {
        var value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !PathBytes.isDotOrDotDot(value), !PathBytes.hasSlash(value), !value.utf8.contains(0),
              !(dots && PathBytes.hidden(value)) else { askAgain(tr("Tên không hợp lệ hoặc đang bị ẩn.")); return }
        if let editing, PathBytes.equal(value, editing.name) { return }                 // saved without a change
        let suffix = editing?.id.pathExtension ?? newSuffix
        if folder { commitName(value, suffix); return }
        if editing == nil { if !suffix.isEmpty && !PathBytes.hasExtension(value, suffix) { value += "." + suffix }; commitName(value, suffix); return }
        switch FileOps.newName(value, keeping: suffix) {
        case .ready(let n): commitName(n, suffix)
        case .asks(let changed, let kept, let ext): DispatchQueue.main.async { suffixChange = SuffixChange(old: suffix, new: ext, changed: changed, kept: kept) }      // after the name prompt is fully closed
        }
    }
    private func commitName(_ value: String, _ suffix: String) {
        if model.shown.entries.contains(where: { PathBytes.equal($0.name, value) }) { askAgain(FileOps.Failure.exists(value).errorDescription ?? ""); return }
        let url = directory.appendingPathComponent(value, isDirectory: folder), isFolder = folder
        if let old = editing {
            let source = old.id, at = comps(old), rel = at.joined(separator: "/"), root = Explorer.home, file = old.file
            mutate { try FileOps.rename(root: root, at, to: value, expect: file) } then: { _ in      // liên kết: đổi tên chính liên kết
                followSelection(fromRel: rel, to: url)
                router.moved(from: source, to: url)
                journal.record(tr("Đã đổi tên"))
            }
        } else {
            mutate {
                if isFolder { try HomeAccess.with(url) { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false) }; return }
                let initial = suffix == "lua" ? "return text" : (suffix == "json" ? "{}" : "")
                try HomeAccess.with(url) { try Data(initial.utf8).write(to: url, options: .withoutOverwriting) }
            } then: { _ in
                journal.record(tr("Đã tạo mục"))
                if editNew && !isFolder { if let openInDetail { openInDetail(url, nil) } else { opened = url } }
            }
        }
    }

    private func ask(_ isFolder: Bool, _ entry: Entry? = nil, suffix: String = "lua") {
        newSuffix = suffix
        editing = entry; name = entry?.name ?? ""; folder = isFolder; nameProblem = ""; prompt = true
    }

    private func duplicate(_ item: Entry) {
        let url = item.id
        mutate { try FileOps.duplicate(url) } then: { _ in journal.record(tr("Đã nhân bản")) }
    }

    private func remove(_ item: Entry) {
        let target = comps(item), url = item.id, root = Explorer.home, file = item.file
        mutate { try FileOps.remove(root: root, target, expect: file) } then: { _ in            // liên kết: chỉ xoá liên kết
            followSelection(fromRel: target.joined(separator: "/"), to: nil)
            router.removed(url)
            journal.record(tr("Đã xóa mục"))
        }
    }

    /// Đã chọn thư mục đích.
    private func place(_ p: Placement, in destination: URL) {
        placing = nil
        guard allowed else { return }
        guard let dir = Self.folderComps(destination) else { error = FileOps.Failure.outside.errorDescription ?? ""; return }
        switch p.mode {
        case .move, .copy:
            let list = p.items.map(origin)
            if p.mode == .move, FileOps.refusal(items: list, into: dir, copy: false) == .sameFolder { error = FileOps.Failure.sameFolder.errorDescription ?? ""; return }
            transfer(list, into: dir, copy: p.mode == .copy, expect: Dictionary(zip(list, p.items.map(\.file)), uniquingKeysWith: { a, _ in a })) { out in
                // Cut items wait until they have really moved: what failed can be pasted elsewhere.
                guard p.mode == .move, p.id == clipboard.held?.id else { return }
                let moved = Set(out.done.map(\.from)), left = p.items.filter { !moved.contains(origin($0)) }
                clipboard.held = left.isEmpty ? nil : Placement(mode: .move, items: left)
            }
        case .link: if let one = p.items.first { createLink(one, in: destination) }
        }
    }

    /// Thành phần tương đối Documents của một thư mục; nil = ngoài Documents.
    nonisolated static func folderComps(_ url: URL) -> [String]? {
        ExplorerListing.comps(url, root: home)
    }

    /// Chuyển nhiều mục (kéo thả / "Di chuyển…") ngoài main, trong cùng khoá ghi với Web Control. Từng mục độc lập; script đã
    /// chọn và tệp đang mở ở cột nội dung đi theo.
    private func transfer(_ items: [[String]], into dir: [String], copy: Bool = false, expect: [[String]: FileOps.FileID] = [:], then: @escaping (FileOps.Outcome) -> Void = { _ in }) {
        guard !blocked else { error = tr("Đang có tác vụ khác."); return }
        working = true
        start {
            defer { working = false }
            let out = await carry(items, into: dir, copy: copy, expect: expect)
            then(out)
            error = Task.isCancelled ? tr("Đã huỷ.") : out.failed.first?.reason ?? ""
            picked.removeAll()
            refresh()
        }
    }

    private func carry(_ items: [[String]], into dir: [String], copy: Bool, expect: [[String]: FileOps.FileID] = [:]) async -> FileOps.Outcome {
        if let why = FileOps.refusal(items: items, into: dir, copy: copy) {
            var none = FileOps.Outcome()
            if why != .sameFolder { none.failed.append(([], why.errorDescription ?? "")) }
            return none
        }
        let root = Explorer.home
        let out = (try? await OffMain.complete { FileWriteGate.exclusive { FileOps.transfer(root: root, items: items, into: dir, copy: copy, expect: expect) } }) ?? FileOps.Outcome()
        for d in out.done where !copy {
            followSelection(fromRel: d.from.joined(separator: "/"), to: Self.url(d.to))
            router.moved(from: Self.url(d.from), to: Self.url(d.to))
        }
        if !out.done.isEmpty { journal.record(String(format: copy ? tr("Đã sao chép %ld mục") : tr("Đã di chuyển %ld mục"), out.done.count)) }
        return out
    }

    /// Tạo liên kết tới `item` trong `destination`, tên trống gần nhất với tên mục.
    private func createLink(_ item: Entry, in destination: URL) {
        let source = origin(item), name = item.name, root = Explorer.home
        mutate {
            guard let dir = Self.folderComps(destination) else { throw FileOps.Failure.outside }
            try FileOps.createLink(root: root, in: dir, name: FileOps.freeName(root: root, in: dir, name), to: source)
        } then: { _ in journal.record(tr("Đã tạo liên kết")) }
    }

    // MARK: - kéo thả

    private static let dropTypes: [UTType] = [DragPayload.utType, .fileURL, .item]

    /// Kéo một hàng: mục đang chọn (nếu hàng thuộc nhóm đã chọn) hoặc chính nó. Dữ liệu nội bộ chỉ tiến trình này đọc được;
    /// tệp thường kèm bản tệp để thả sang ứng dụng khác (iPad).
    private func dragProvider(_ item: Entry) -> NSItemProvider {
        let group = selecting && picked.contains(item.id) ? chosen : [item]
        var provider = NSItemProvider()
        if group.count == 1, !item.folder, item.link == nil, let file = NSItemProvider(contentsOf: item.id) { provider = file }
        provider.suggestedName = item.name
        if let data = DragPayload.encode(comps(group)) {
            provider.registerDataRepresentation(forTypeIdentifier: DragPayload.type, visibility: .ownProcess) { done in
                done(data, nil)
                return nil
            }
        }
        return provider
    }

    private func hovering(_ key: String) -> Binding<Bool> {
        Binding(get: { hover == key }, set: { on in
            if on { hover = key } else if hover == key { hover = nil }
        })
    }

    /// Kết quả các mục vừa thả; các lời gọi lại của hệ thống tới từ nhiều luồng.
    private final class Dropped: @unchecked Sendable {
        private let lock = NSLock()
        private var items: [[String]] = [], report = DropReport()
        /// Chép tuần tự: nhiều tệp cùng tên tới cùng lúc vẫn mỗi tệp một tên.
        let copying = DispatchQueue(label: "vn.moc.drop", qos: .userInitiated)
        func own(_ got: [[String]]) { lock.lock(); items += got; lock.unlock() }
        func took() { lock.lock(); report.took(); lock.unlock() }
        func failed(_ name: String?, _ reason: String) { lock.lock(); report.failed(name, reason); lock.unlock() }
        var result: (items: [[String]], report: DropReport) { lock.lock(); defer { lock.unlock() }; return (items, report) }
    }

    /// Thả vào thư mục `dir`: mục của chính ứng dụng -> chuyển; tệp từ ứng dụng khác -> chép vào (không ghi đè). Một lần thả có thể lẫn cả hai: xử lý hết, mục nào
    /// hỏng thì nêu mục đó. Hệ thống chỉ cho xin dữ liệu ngay trong lời gọi này nên mọi lần tải bắt đầu ở đây, không để sang Task.
    private func accept(_ providers: [NSItemProvider], into dir: [String]) -> Bool {
        guard allowed, !blocked else { return false }
        let own = providers.filter { $0.hasItemConformingToTypeIdentifier(DragPayload.type) }
        let files = providers.filter { !$0.hasItemConformingToTypeIdentifier(DragPayload.type) && $0.hasItemConformingToTypeIdentifier(UTType.item.identifier) }
        guard !own.isEmpty || !files.isEmpty else { return false }
        downloading = true
        let group = DispatchGroup(), got = Dropped(), folder = Self.url(dir)
        var loads: [Progress] = []
        for p in own {
            group.enter()
            loads.append(p.loadDataRepresentation(forTypeIdentifier: DragPayload.type) { data, failure in
                if let items = data.flatMap({ DragPayload.decode($0) }) { got.own(items) }
                else { got.failed(p.suggestedName, failure?.localizedDescription ?? tr("Không đọc được dữ liệu kéo thả.")) }
                group.leave()
            })
        }
        for p in files {
            group.enter()
            loads.append(Self.receive(p, into: folder, on: got.copying) { failure in
                if let failure { got.failed(p.suggestedName, failure.localizedDescription) } else { got.took() }
                group.leave()
            })
        }
        let waiting = loads
        start {
            defer { downloading = false }
            // A file that is still in iCloud can take for ever: Cancel ends the waiting.
            await withTaskCancellationHandler {
                await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in group.notify(queue: .main) { c.resume() } }
            } onCancel: { waiting.forEach { $0.cancel() } }
            let items = got.result.items
            var report = got.result.report
            if report.accepted > 0 { journal.record(tr("Đã nhập tệp")) }
            if !items.isEmpty, !Task.isCancelled {
                let out = await carry(items, into: dir, copy: false)
                report.took(out.done.count)
                for f in out.failed { report.failed(f.item.last, f.reason) }
                picked.removeAll()
            }
            error = Task.isCancelled ? tr("Đã huỷ.") : report.message ?? ""
            refresh()
        }
        return true
    }

    /// Nhận một tệp từ ứng dụng khác: tệp tạm của hệ thống chỉ tồn tại trong lời gọi lại -> chép NGAY, có trần dung lượng.
    private static func receive(_ provider: NSItemProvider, into dir: URL, on queue: DispatchQueue, done: @escaping (Error?) -> Void) -> Progress {
        let type = provider.registeredTypeIdentifiers.first { UTType($0)?.conforms(to: .item) == true } ?? UTType.item.identifier
        return provider.loadFileRepresentation(forTypeIdentifier: type) { url, failure in
            guard let url else { done(failure ?? CocoaError(.fileReadUnknown)); return }
            queue.sync {
                do {
                    let name = FileDownload.safeName(suggested: nil, url: url)
                    try FileDownload.copyBounded(from: url, to: FileDownload.uniqueURL(in: dir, name: name), limit: FileDownload.limit)
                    done(nil)
                } catch { done(error) }
            }
        }
    }

    /// Four actions, as the original: scan, new, sort, clipboard; while selecting: share, compress, delete, clipboard.
    private var actionBar: some View {
        HStack(spacing: 0) {
            if selecting {
                tool("square.and.arrow.up", tr("Chia sẻ"), off: picked.isEmpty) { shareChosen() }
                Menu {
                    Button { archive(chosen) } label: { Label(tr("Nén thành ZIP"), systemImage: "doc.zipper") }
                    Button { locking = Placement(mode: .copy, items: chosen) } label: { Label(tr("Nén có mật khẩu…"), systemImage: "lock.doc") }
                } label: { toolIcon("archivebox") }.accessibilityLabel(tr("Nén thành ZIP")).disabled(picked.isEmpty)
                tool("trash", tr("Xóa"), off: picked.isEmpty, action: askRemovePicked)
                copyMenu
            } else {
                tool("qrcode.viewfinder", tr("Quét mã QR")) { scan() }
                tool("doc.badge.plus", tr("Tạo mới"), off: blocked) { adding = true }
                sortMenu
                pasteMenu
            }
        }
        .frame(height: 50).background(Color(uiColor: .systemBackground))
    }
    private func toolIcon(_ symbol: String) -> some View {
        ToolIcon(symbol: symbol)
    }
    private func tool(_ symbol: String, _ title: String, off: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { toolIcon(symbol) }.accessibilityLabel(title).disabled(off)
    }
    private var sortMenu: some View {
        Menu {
            Picker(tr("Sắp xếp"), selection: $sort) { ForEach(Sample.fields.indices, id: \.self) { Text(tr(Sample.fields[$0])).tag($0) } }
            Picker(tr("Thứ tự"), selection: $desc) { Text(tr(Sample.orders[0])).tag(false); Text(tr(Sample.orders[1])).tag(true) }
        } label: { toolIcon("arrow.up.arrow.down") }
        .accessibilityLabel(tr("Sắp xếp"))
    }
    /// Files put aside to be pasted in another folder.
    private var pasteMenu: some View {
        Menu {
            if let held = clipboard.held {
                Text(String(format: tr("%ld mục đang chờ dán"), held.items.count))
                Button { place(held, in: directory) } label: { Label(held.mode == .move ? tr("Chuyển tới đây") : tr("Dán bản sao"), systemImage: "doc.on.clipboard") }
                if held.items.count == 1 { Button { place(Placement(mode: .link, items: held.items), in: directory) } label: { Label(tr("Tạo liên kết tại đây"), systemImage: "link") } }
                Button(role: .destructive) { clipboard.held = nil } label: { Label(tr("Bỏ các mục đang chờ"), systemImage: "xmark") }
            }
        } label: { toolIcon("doc.on.clipboard") }
        .accessibilityLabel(tr("Dán")).disabled(clipboard.held == nil || blocked)
    }
    private var copyMenu: some View {
        Menu {
            Button { hold(.copy, chosen) } label: { Label(tr("Sao chép"), systemImage: "doc.on.doc") }
            Button { hold(.move, chosen) } label: { Label(tr("Cắt"), systemImage: "scissors") }
            Button { placing = Placement(mode: .move, items: chosen) } label: { Label(tr("Di chuyển…"), systemImage: "folder") }
            Button { placing = Placement(mode: .copy, items: chosen) } label: { Label(tr("Sao chép tới…"), systemImage: "folder.badge.plus") }
        } label: { toolIcon("doc.on.clipboard") }
        .accessibilityLabel(tr("Thao tác")).disabled(picked.isEmpty)
    }
    private func hold(_ mode: Placement.Mode, _ items: [Entry]) {
        clipboard.held = Placement(mode: mode, items: items)
        picked.removeAll(); selecting = false
    }
    private func shareChosen() {
        let files = chosen.filter { !$0.folder }.compactMap(\.target)
        if files.count < picked.count { error = tr("Chỉ chia sẻ được tệp, không chia sẻ được thư mục.") }           // said too when only some of the items can be shared
        if !files.isEmpty { sharedFiles = SharedFiles(urls: files) }
    }

    /// "~/lua/scripts": tap to go to a parent folder, drop items here to move them one level up.
    private var pathBar: some View {
        let parts = shownComps
        return Menu {
            Button { jump([]) } label: { Label(tr("Thư mục chính"), systemImage: "house") }.disabled(parts.isEmpty)
            ForEach(parts.indices.dropLast(), id: \.self) { i in Button { jump(Array(parts[0 ... i])) } label: { Label(parts[i], systemImage: "folder") } }
            if parts != ["lua", "scripts"] { Button(action: goHome) { Label(tr("Script của tôi"), systemImage: "doc.text") } }
        } label: {
            Text(verbatim: "~/" + parts.joined(separator: "/")).font(.system(size: 14).italic()).foregroundColor(.primary).lineLimit(1).truncationMode(.head)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading).padding(.horizontal, 12).contentShape(Rectangle())
        }
        .background(hover == "/.." ? AppTheme.page : AppTheme.strip)
        .onDrop(of: Self.dropTypes, isTargeted: hovering("/..")) { parts.isEmpty ? false : accept($0, into: Array(parts.dropLast())) }
        .accessibilityHint(tr("Mở thư mục cha"))
    }
    private func jump(_ parts: [String]) { browsing = Self.url(parts) }

    private func subtitle(_ item: Entry) -> String {
        switch item.link {
        case .inside(let rel, _)?: return "→ " + (rel.isEmpty ? tr("Thư mục chính") : rel.joined(separator: "/"))
        case .outside?: return tr("Liên kết ra ngoài thư mục ứng dụng — không mở được")
        case .broken?: return tr("Liên kết hỏng")
        case .loop?: return tr("Liên kết vòng")
        case nil: break
        }
        if item.package { return tr("Gói script XPP") }
        return (item.modified ?? item.created).map { Self.day.string(from: $0) + "  " + Self.clock.string(from: $0) } ?? tr("Thư mục")
    }
    /// Date first, then the time: Vietnamese puts them the other way round in one long phrase.
    private static let day: DateFormatter = { let f = DateFormatter(); f.dateStyle = .short; f.timeStyle = .none; return f }()
    private static let clock: DateFormatter = { let f = DateFormatter(); f.dateStyle = .none; f.timeStyle = .medium; return f }()

    /// One row: badge, name, date, info button; the script that runs is green with a bar on the left.
    private func label(_ item: Entry) -> some View {
        let on = item.isSelected(selectedScript)
        return HStack(spacing: 14) {
            badge(item).overlay(alignment: .bottomTrailing) { mark(item, on) }
            VStack(alignment: .leading, spacing: 4) {
                Text(ext && (!item.folder || item.package) ? item.id.deletingPathExtension().lastPathComponent : item.name)
                    .foregroundColor(on ? AppTheme.chosen : item.target == nil ? .secondary : .primary).lineLimit(1).truncationMode(.middle)
                if !hideSubtitle || item.link != nil {
                    Text(subtitle(item)).font(.system(size: 13)).foregroundColor(on ? AppTheme.chosen : .secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 18).frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
        .overlay(alignment: .leading) { if on { Rectangle().fill(AppTheme.chosen).frame(width: 4) } }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
    @ViewBuilder private func badge(_ item: Entry) -> some View {
        if item.folder && !item.package { Image(systemName: "folder.fill").font(.system(size: 33)).foregroundColor(AppTheme.brand).frame(width: 42, height: 44) }
        else { FileBadge(ext: (item.name as NSString).pathExtension) }
    }
    @ViewBuilder private func mark(_ item: Entry, _ on: Bool) -> some View {
        if on { Image(systemName: "checkmark.circle.fill").font(.system(size: 17)).foregroundColor(AppTheme.chosen).background(Circle().fill(Color(uiColor: .systemBackground))).offset(x: 4, y: 2) }
        else if item.link != nil {
            Image(systemName: item.target == nil ? "exclamationmark.circle.fill" : "arrow.up.right.circle.fill")
                .font(.caption).foregroundColor(item.target == nil ? .red : AppTheme.brand).offset(x: 4, y: 2)
        }
    }

    private struct RowAction: Identifiable { let id: String, title: String, color: Color, run: () -> Void }
    /// Run, Edit, Details: right swipe or the info button, as the original.
    private func actions(_ item: Entry) -> [RowAction] {
        var out: [RowAction] = []
        if let target = item.target {
            let lua = !item.folder && PathBytes.hasExtension(target.lastPathComponent, "lua")
            if lua || item.package { out.append(RowAction(id: "play.fill", title: tr("Chạy"), color: AppTheme.go) { if item.package { openPackage(target, run: true) } else { runScript(target) } }) }
            if item.package { out.append(RowAction(id: "slider.horizontal.3", title: tr("Cấu hình"), color: AppTheme.edit) { openPackage(target) }) }
            else if !item.folder { out.append(RowAction(id: "square.and.pencil", title: tr("Sửa"), color: AppTheme.edit) { openFile(target) }) }
        }
        out.append(RowAction(id: "info.circle.fill", title: tr("Chi tiết"), color: AppTheme.slate) { details = item })
        return out
    }
    private func openFile(_ url: URL) { if let openInDetail { openInDetail(url, nil) } else { opened = url } }

    /// Tap: a script becomes the one that runs, a folder opens, any other file opens in its viewer.
    private func activate(_ item: Entry) {
        guard let target = item.target else { error = item.name + ": " + subtitle(item); return }
        let name = target.lastPathComponent
        if item.package || (!item.folder && PathBytes.hasExtension(name, "lua")) {
            guard allowed else { return }
            AutomationHost.shared.selectScript(target); selectedScript = relativePath(target)
        } else if item.folder { browsing = target }
        else if PathBytes.hasExtension(name, "xpa") { installPackage(target) }
        else if SnippetSpec.isSnippet(target), shownComps.starts(with: ["lua", "scripts"]) { openSnippet(item, target) }
        else { openFile(target) }
    }

    /// While selecting, the row must not be a button: the list handles the tap itself.
    @ViewBuilder private func opener(_ item: Entry) -> some View {
        if selecting { label(item) } else {
            let open = revealed == item.id, list = open ? actions(item) : []
            HStack(spacing: 0) {
                Button { if revealed != nil { withAnimation { revealed = nil } } else { activate(item) } } label: { label(item) }.buttonStyle(.plain)
                Button { withAnimation(.easeOut(duration: 0.22)) { revealed = open ? nil : item.id } } label: {
                    Image(systemName: "info.circle").font(.system(size: 22)).foregroundColor(AppTheme.brand).frame(width: 56, height: 68).contentShape(Rectangle())
                }
                .buttonStyle(.borderless).accessibilityLabel(tr("Thao tác") + ", " + item.name)
            }
            .background(Color(uiColor: .systemBackground))
            .offset(x: CGFloat(list.count) * 76)
            .background(alignment: .leading) {
                HStack(spacing: 0) {
                    ForEach(list) { a in
                        Button { revealed = nil; a.run() } label: {
                            VStack(spacing: 5) { Image(systemName: a.id).font(.system(size: 19)); Text(a.title).font(.system(size: 12)) }
                                .foregroundColor(.white).frame(width: 76).frame(maxHeight: .infinity).background(a.color)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            .clipped()
        }
    }

    /// Everything outside `item` that changes how its row looks or acts.
    private func look(_ item: Entry) -> ExplorerRow.Look {
        ExplorerRow.Look(directory: directory, chosen: item.isSelected(selectedScript), revealed: revealed == item.id, selecting: selecting, open: isOpen(item), allowed: allowed,
                         hover: hover != nil && hover == item.place.map { "/" + $0.joined(separator: "/") }, short: ext, plain: hideSubtitle, viewers: viewerRevision)
    }
    @ViewBuilder fileprivate func row(_ item: Entry) -> some View {
        if item.folder, !item.package, let dir = item.place {
            let key = "/" + dir.joined(separator: "/")
            menu(item).onDrag { dragProvider(item) }
                .onDrop(of: Self.dropTypes, isTargeted: hovering(key)) { accept($0, into: dir) }
                .opacity(hover == key ? 0.55 : 1)
        } else {
            menu(item).onDrag { dragProvider(item) }
        }
    }

    private func menu(_ item: Entry) -> some View {
        opener(item)
        .listRowInsets(EdgeInsets()).listRowSeparator(.hidden)
        .overlay(alignment: .bottom) { Rectangle().fill(AppTheme.line).frame(height: 0.5) }
        .listRowBackground(isOpen(item) ? AppTheme.page.opacity(0.5) : Color(uiColor: .systemBackground))
        .swipeActions(edge: .leading, allowsFullSwipe: false) { ForEach(actions(item)) { a in Button(action: a.run) { Label(a.title, systemImage: a.id) }.tint(a.color) } }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) { Button { removal = item } label: { Label(tr("Xóa"), systemImage: "trash") }.tint(AppTheme.danger) }
        .lazyContextMenu { menuEntries(item) }
    }
    /// What a long press on the row offers. Made when the menu opens (iOS/LazyMenu.swift), so it shows the state of that moment.
    private func menuEntries(_ item: Entry) -> [MenuEntry] {
        var out = [MenuEntry(title: tr("Chi tiết mục")) { details = item }]
        if item.link == nil {
            out.append(MenuEntry(title: tr("Nén thành ZIP")) { archive([item]) })
            out.append(MenuEntry(title: tr("Nén có mật khẩu…")) { locking = Placement(mode: .copy, items: [item]) })
        }
        out.append(MenuEntry(title: tr("Đổi tên")) { ask(item.folder, item) })
        out.append(MenuEntry(title: tr("Sao chép"), symbol: "doc.on.doc") { hold(.copy, [item]) })
        out.append(MenuEntry(title: tr("Cắt"), symbol: "scissors") { hold(.move, [item]) })
        out.append(MenuEntry(title: tr("Di chuyển…")) { placing = Placement(mode: .move, items: [item]) })
        out.append(MenuEntry(title: tr("Sao chép tới…")) { placing = Placement(mode: .copy, items: [item]) })
        if item.link == nil { out.append(MenuEntry(title: tr("Tạo liên kết…"), symbol: "link") { placing = Placement(mode: .link, items: [item]) }) }
        if item.package, let target = item.target {
            out.append(MenuEntry(title: tr("Xem nội dung gói"), symbol: "shippingbox") { browsing = target })
            out.append(MenuEntry(title: tr("Thông tin gói"), symbol: "info.circle") { aboutPackage = item })
        }
        if !item.folder, let target = item.target, PathBytes.hasExtension(target.lastPathComponent, "xpa") {
            out.append(MenuEntry(title: tr("Cài gói vào thư mục này"), symbol: "square.and.arrow.down") { installPackage(target) })
        }
        if let target = item.target, item.package || (!item.folder && target.pathExtension.lowercased() == "lua") {
            out.append(MenuEntry(title: tr("Chạy bằng engine"), symbol: "play.fill") { if item.package { openPackage(target, run: true) } else { runScript(target) } })   // runFile reports when busy
            if item.isSelected(selectedScript) {
                out.append(MenuEntry(title: tr("Bỏ chọn script"), symbol: "checkmark.circle") { AutomationHost.shared.selectScript(nil); selectedScript = "" })
            } else {
                out.append(MenuEntry(title: tr("Chọn làm script chạy"), symbol: "checkmark.circle.fill") { AutomationHost.shared.selectScript(target); selectedScript = relativePath(target) })
            }
        }
        if !item.folder, let target = item.target {
            let usual = OpenWith.viewer(for: target)
            var with = OpenWith.choices(for: target).map { v in
                MenuEntry(title: v == usual ? tr(v.titleKey) + " · " + tr("mặc định") : tr(v.titleKey)) {
                    if let openInDetail { openInDetail(target, v) } else { openWith = OpenWithTarget(url: target, viewer: v) }
                }
            }
            if !target.pathExtension.isEmpty { with.append(defaultViewerMenu(target.pathExtension.lowercased())) }
            out.append(MenuEntry(title: tr("Mở bằng…"), children: with))
            out.append(MenuEntry(title: tr("Nhân bản")) { duplicate(item) })
            out.append(MenuEntry(title: tr("Chia sẻ"), symbol: "square.and.arrow.up") { sharedFile = item })
        }
        out.append(MenuEntry(title: tr("Xóa"), symbol: "trash", destructive: true) { removal = item })
        return out
    }

    /// iPad: this file is the one open in the content column.
    private func isOpen(_ item: Entry) -> Bool {
        guard openInDetail != nil, let shown = router.state.item?.url, let target = item.target else { return false }
        return shown.standardizedFileURL.path == target.standardizedFileURL.path
    }

    /// "Luôn mở .xyz bằng…" (Allow Open Method của bản gốc): nhớ trình cho mọi tệp cùng đuôi.
    private func defaultViewerMenu(_ ext: String) -> MenuEntry {
        let kept = OpenWith.saved[ext]
        var list = OpenWith.Viewer.allCases.map { v in MenuEntry(title: tr(v.titleKey), checked: kept == v.rawValue) { OpenWith.remember(v, for: ext) } }
        if kept != nil { list.append(MenuEntry(title: tr("Mặc định của ứng dụng")) { OpenWith.remember(nil, for: ext) }) }
        return MenuEntry(title: String(format: tr("Luôn mở .%@ bằng…"), ext), children: list)
    }

    /// Nén một hay nhiều mục đang xem thành một tệp ZIP trong thư mục này.
    private func archive(_ items: [Entry], password: String? = nil) {
        guard !blocked, allowed, let first = items.first else { return }
        archiving = true
        let dir = dirComps, list = comps(items)
        let name = items.count == 1 ? first.name : (directory == Self.home ? tr("Tệp nén") : directory.lastPathComponent)
        start {
            defer { archiving = false }
            do {
                let made = try await OffMain.complete {
                    try FileWriteGate.exclusive { try ZipFiles.compress(root: Explorer.home, items: list, into: dir, name: name, password: password) { _ in !Task.isCancelled } }
                }
                journal.record(tr("Đã nén ZIP"))
                error = made.skipped > 0 ? String(format: tr("Đã tạo %@; bỏ qua %ld liên kết (liên kết không được nén)."), made.name, made.skipped) : ""
                picked.removeAll(); selecting = false
                refresh()
            } catch { self.error = Task.isCancelled ? "" : error.localizedDescription }
        }
    }

    /// Quét mã bằng camera: địa chỉ web -> hỏi tải tệp; nội dung khác -> hiện để sao chép.
    private func scan() {
        #if os(iOS)
        mocScanCode { got in
            switch got {
            case .failure(let e): if !e.message.isEmpty { error = e.message }
            case .success(let text): if FileDownload.validURL(text) != nil { urlText = text; urlPrompt = true } else { scanned = text }
            }
        }
        #endif
    }
    private func refreshOffer() {
        #if os(iOS)
        offerURL = pasteDetect && ScenePhaseNow.value == .active && UIPasteboard.general.hasURLs       // chỉ hỏi "có liên kết không", chưa đọc nội dung
        #endif
    }
    /// Gợi ý tải từ liên kết trong bộ nhớ tạm; chỉ đọc khi người dùng bấm.
    @ViewBuilder private var pasteOffer: some View {
        if offerURL {
            HStack {
                Label(tr("Bộ nhớ tạm có liên kết"), systemImage: "link")
                Spacer()
                #if os(iOS)
                pasteTextButton { strings in
                    offerURL = false
                    if let text = strings.first, FileDownload.validURL(text) != nil { urlText = text; urlPrompt = true } else { error = tr("URL không hợp lệ (cần http/https).") }
                }
                #endif
            }
        }
    }

    /// Các mục đang chọn, theo thứ tự đang hiện. Chỉ tính khi cần dùng.
    private var chosen: [Entry] { model.shown.entries.filter { picked.contains($0.id) } }

    /// Hỏi trước khi xoá nhóm: nói rõ nếu trong đó có thay đổi chưa lưu.
    private func askRemovePicked() {
        let held = router.unsaved(in: directory)
        batchLoses = !held.isEmpty && picked.contains { held.contains($0.lastPathComponent) }
        confirmBatch = true
    }

    /// Xoá các mục đã chọn: từng mục độc lập (một mục lỗi không chặn mục khác), script đã chọn được bỏ chọn nếu bị xoá.
    private func removePicked() {
        guard !blocked else { error = tr("Đang có tác vụ khác."); return }
        let scope = picked.intersection(model.shown.ids)     // chỉ xoá mục đang hiển thị (đúng như đã xác nhận)
        guard !scope.isEmpty else { return }
        let dir = dirComps, root = Explorer.home, total = scope.count, step = max(1, total / 100)
        let expect = scope.reduce(into: [String: FileOps.FileID]()) { $0[$1.lastPathComponent] = pickedFiles[$1] ?? model.shown.files[$1] }
        working = true
        progress = (0, total)
        start {
            defer { working = false; progress = nil }
            let out = (try? await OffMain.complete {
                FileOps.removeEach(scope.map { dir + [$0.lastPathComponent] }, tick: { n in
                    if n % step == 0 { DispatchQueue.main.async { if progress != nil { progress = (n, total) } } }
                }) { item in try FileWriteGate.exclusive { try FileOps.remove(root: root, item, expect: item.last.flatMap { expect[$0] }) } }     // liên kết: chỉ xoá liên kết
            }) ?? FileOps.Removal()
            for item in out.removed { followSelection(fromRel: item.joined(separator: "/"), to: nil) }
            router.removed(out.removed.compactMap(\.last), in: directory)
            if !out.removed.isEmpty { journal.record(String(format: tr("Đã xóa %ld mục"), out.removed.count)) }
            error = out.failed.first.map { String(format: tr("Không xóa được %ld mục."), out.failed.count) + " " + ($0.item.last ?? "") + ": " + $0.reason } ?? ""
            picked.removeAll()
            selecting = false
            refresh()
        }
    }

    /// Imports one file from the Files app OFF main (R8-06): keeps the security scope for the whole operation, byte-exact copy with a size limit, same as drag and drop.
    /// Files that are not UTF-8 or too large to edit are still imported; the viewer explains.
    private func importFile(_ url: URL) {
        guard !blocked else { error = tr("Đang có tác vụ khác."); return }
        downloading = true
        let folder = directory
        start {
            defer { downloading = false }
            do {
                try await OffMain.complete {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true else {
                        throw CocoaError(.fileReadUnsupportedScheme)
                    }
                    try FileDownload.copyBounded(from: url, to: FileDownload.uniqueURL(in: folder, name: url.lastPathComponent), limit: FileDownload.limit)      // same name: "a 2.lua", as drag and drop
                }
                journal.record(tr("Đã nhập tệp"))
                refresh()
            } catch { self.error = Task.isCancelled ? "" : error.localizedDescription }
        }
    }

    /// Tải tệp từ URL vào thư mục này (FileDownload: http/https, trần 200 MiB, tên an toàn, không ghi đè).
    private func download() {
        guard !blocked, allowed else { return }
        guard let url = FileDownload.validURL(urlText) else { error = tr("URL không hợp lệ (cần http/https)."); return }
        #if canImport(Darwin)
        downloading = true
        let dir = directory
        start {
            defer { downloading = false; amount = "" }
            do {
                let saved = try await FileDownload.fetch(url, into: dir) { got, all in
                    let size = { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) }
                    let text = all > 0 ? size(Int64(got)) + " / " + size(all) : size(Int64(got))
                    DispatchQueue.main.async { if downloading { amount = text } }
                }
                urlText = ""
                journal.record(String(format: tr("Đã tải %@"), saved.lastPathComponent))
                refresh()
            } catch FileDownload.Failure.tooLarge {
                self.error = tr("Tệp vượt 200 MiB.")
            } catch FileDownload.Failure.badStatus(let code) {
                self.error = String(format: tr("Máy chủ trả mã HTTP %ld."), code)
            } catch { self.error = Task.isCancelled ? "" : error.localizedDescription }
        }
        #endif
    }

    /// Trình mặc định theo đuôi, hoặc trình người dùng đã chọn cho đuôi đó.
    private func editor(_ url: URL) -> some View { viewer(OpenWith.viewer(for: url), url) }

    private func viewer(_ v: OpenWith.Viewer, _ url: URL) -> some View {
        FileViewer(viewer: v, url: url, expiry: expiry, verified: verified)
    }

    private var list: some View {
        let _ = viewerRevision                                   // "Always open .xyz with…" changed: NavigationLink destinations are built eagerly, redraw
        return List(selection: $picked) {
            if showHome {
                Button { jump([]) } label: {
                    HStack(spacing: 14) { Image(systemName: "house.fill").font(.system(size: 28)).foregroundColor(AppTheme.brand).frame(width: 42, height: 44); Text(tr("Thư mục chính")); Spacer() }
                        .padding(.leading, 18).frame(minHeight: 60).contentShape(Rectangle())
                }
                .buttonStyle(.plain).listRowInsets(EdgeInsets()).disabled(shownComps.isEmpty)
            }
            if !model.failure.isEmpty {
                Button { refresh() } label: { Label(model.failure, systemImage: "exclamationmark.triangle").foregroundColor(.red) }
                    .accessibilityHint(tr("Thử lại"))
            }
            if model.unreadable > 0 {
                Label(String(format: tr("Không đọc được thông tin của %ld mục — danh sách này thiếu chúng."), model.unreadable), systemImage: "exclamationmark.triangle")
                    .font(.footnote).foregroundColor(AppTheme.warn)
            }
            pasteOffer
            if !model.ready {
                if model.failure.isEmpty { HStack { Spacer(); ProgressView().accessibilityLabel(tr("Đang tải danh sách")); Spacer() } }
            } else if model.shown.entries.isEmpty { Text(query.isEmpty ? tr("Chưa có mục phù hợp. Nhấn + để tạo hoặc nhập script.") : tr("Không có kết quả")) }
            ForEach(model.shown.entries) { item in
                ExplorerRow(list: self, item: item, look: look(item)).equatable()
            }
        }
        .listStyle(.plain)
    }

    private var title: String {
        if selecting { return String(format: tr("Đã chọn %ld"), picked.count) }
        return directory == Self.scripts ? tr("Script của tôi") : directory == Self.home ? tr("Thư mục chính") : directory.lastPathComponent
    }

    /// Error of the last operation: pinned below the path bar, visible at any scroll position.
    @ViewBuilder private var errorBar: some View {
        if !error.isEmpty {
            Button { error = "" } label: {
                HStack(alignment: .firstTextBaseline) {
                    Label(error, systemImage: "exclamationmark.triangle").font(.footnote).foregroundColor(.red).lineLimit(4).frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                }
                .padding(.horizontal, 12).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).background(.bar).accessibilityHint(tr("Đóng"))
        }
    }

    @ViewBuilder private var busyMark: some View {
        if blocked {
            VStack(spacing: 8) {
                ProgressView()
                if let progress { Text(String(format: tr("Đang xoá %ld / %ld…"), progress.done, progress.total)).font(.footnote.monospacedDigit()) }
                if !amount.isEmpty { Text(amount).font(.footnote.monospacedDigit()) }
                if let job { Button(tr("Hủy"), role: .cancel) { job.cancel() }.buttonStyle(.bordered) }
            }
            .padding(16).background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private static func announce(_ text: String) {
        #if os(iOS)
        UIAccessibility.post(notification: .announcement, argument: text)
        #endif
    }

    /// The same two bindings every time: a new one would tell every row that the mode has changed.
    private static let choosing = Binding.constant(EditMode.active), browsingMode = Binding.constant(EditMode.inactive)

    private func appeared() {
        onScreen = true
        model.display(display)
        refresh()
        if model.ready { LaunchClock.mark("rows") }                                // read before the screen was built (LaunchListing)
        refreshOffer()
    }

    /// Danh sách với điều hướng, thanh công cụ và việc tải lại. Tách khỏi `body` (các sheet/hộp hỏi) để biểu thức không quá dài với trình biên dịch.
    private var screen: some View {
        list
        .pushDestination(isPresented: Binding(get: { opened != nil }, set: { if !$0 { opened = nil } })) {
            if let url = opened { editor(url) }
        }
        .pushDestination(isPresented: Binding(get: { browsing != nil }, set: { if !$0 { browsing = nil } })) {
            if let dir = browsing {
                AnyView(Explorer(goHome: goHome, directory: dir, expiry: expiry, verified: verified, awaitingNetwork: awaitingNetwork))
            }
        }
        .pushDestination(isPresented: $photoTools) {
            ImageLab(directory: directory)
        }
        .onDrop(of: Self.dropTypes, isTargeted: nil) { accept($0, into: dirComps) }
        .safeAreaInset(edge: .top, spacing: 0) { VStack(spacing: 0) { actionBar; pathBar; errorBar } }
        .onChange(of: error) { if !$0.isEmpty { Self.announce($0) } }
        .disabled(blocked)
        .overlay { busyMark }
        .environment(\.editMode, selecting ? Self.choosing : Self.browsingMode)
        .navigationTitle(title)
        .searchable(text: $query, prompt: tr("Tìm theo tên"))
        .onAppear(perform: appeared)
        .onDisappear { onScreen = false; model.cancel() }
        .refreshable { await model.reloaded(directory) }
        .onChange(of: display) { model.display($0) }
        .onReceive(NotificationCenter.default.publisher(for: FolderEvents.changed)) { note in
            if let folder = note.object as? URL, Self.folderComps(folder) == shownComps { refresh() }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                if selecting {
                    // `picked` luôn là tập con của các mục đang hiện (xem onChange của model.stamp) nên chỉ cần so số lượng.
                    let all = !picked.isEmpty && picked.count >= model.shown.ids.count
                    Button(all ? tr("Bỏ chọn tất cả") : tr("Chọn tất cả")) { picked = all ? [] : model.shown.ids }.barItem()
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(selecting ? tr("Xong") : tr("Sửa")) {
                    revealed = nil
                    selecting.toggle()
                    picked.removeAll()
                }
                .barItem().disabled(model.total == 0 && !selecting)
            }
        }
    }

    /// "New" button: the four entries of the original, then downloading from an address.
    private var withAdding: some View {
        screen
        .confirmationDialog(tr("Tạo mới"), isPresented: $adding, titleVisibility: .hidden) {
            Button(tr("Mục mới…")) { DispatchQueue.main.async { makingItem = true } }
            if allowAlbum { Button(tr("Thư viện ảnh")) { photoTools = true } }
            Button(tr("Xem lịch sử")) { showJournal = true }
            Button(tr("Duyệt…")) { importing = true }
            Button(tr("Tải tệp từ URL")) { urlPrompt = true }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .confirmationDialog(tr("Mục mới"), isPresented: $makingItem, titleVisibility: .visible) {
            Button(tr("Script Lua mới")) { ask(false) }
            Button(tr("Văn bản mới")) { ask(false, suffix: "txt") }
            Button(tr("Tệp JSON mới")) { ask(false, suffix: "json") }
            Button(tr("Tệp trống (tên tuỳ ý)")) { ask(false, suffix: "") }
            Button(tr("Thư mục mới")) { ask(true) }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .sheet(isPresented: $showJournal) { JournalSheet(lines: journal.lines) }
        .sheet(item: $sharedFiles) { ActivitySheet(items: $0.urls) }
    }

    /// True while `item` is set; dismissing clears it.
    private func shown<T>(_ item: Binding<T?>) -> Binding<Bool> {
        Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
    private var suffixTitle: String {
        guard let c = suffixChange else { return "" }
        return String(format: tr("Đổi đuôi .%@ thành .%@?"), c.old, c.new)
    }
    private var removalTitle: String {
        if let item = removal, router.loses(item.id) { return tr("Tệp đang mở còn thay đổi CHƯA LƯU. Xoá sẽ mất luôn phần đó.") }
        if removal?.link != nil { return tr("Chỉ xoá liên kết, mục nó trỏ tới được giữ nguyên.") }
        return removal?.folder == false ? tr("Xóa tệp này?") : tr("Xóa cả nội dung bên trong?")
    }
    private var batchTitle: String {
        let question = String(format: tr("Xóa %ld mục đã chọn (gồm cả nội dung thư mục)?"), picked.count)
        return batchLoses ? question + "\n" + tr("Tệp đang mở còn thay đổi CHƯA LƯU. Xoá sẽ mất luôn phần đó.") : question
    }
    private func keepShownPicks() {
        guard !picked.isEmpty else { return }
        let files = model.shown.files
        picked = picked.filter { id in files[id] != nil && files[id] == pickedFiles[id] }
    }
    private func rememberPicks(_ now: Set<URL>) {
        let files = model.shown.files
        var next: [URL: FileOps.FileID] = [:]
        for id in now { next[id] = pickedFiles[id] ?? files[id] }
        pickedFiles = next
    }

    // `body` is built in four steps: Xcode gives up type-checking one long modifier chain ("unable to type-check this expression in reasonable time").
    private var withPrompts: some View {
        withAdding
        .sheet(item: $sharedFile) { ActivitySheet(item: $0.target ?? $0.id) }
        // "Mở bằng…": trình người dùng chọn, trong sheet riêng; còn thay đổi chưa lưu thì hỏi trước khi đóng.
        .sheet(item: $openWith, onDismiss: refresh) { target in
            OpenWithSheet(file: target.url, close: { openWith = nil }) { viewer(target.viewer, target.url) }
        }
        .namePrompt(editing == nil ? tr("Tạo mới") : tr("Đổi tên"), presented: $prompt, name: $name, problem: nameProblem, save: saveName)
        .confirmationDialog(suffixTitle, isPresented: shown($suffixChange), titleVisibility: .visible, presenting: suffixChange) { c in
            Button(String(format: tr("Dùng .%@"), c.new)) { commitName(c.changed, c.old) }
            Button(String(format: tr("Giữ .%@"), c.old)) { commitName(c.kept, c.old) }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .namePrompt(tr("Tải tệp từ URL"), presented: $urlPrompt, name: $urlText, field: "https://", action: tr("Tải"), save: download)
        .confirmationDialog(removalTitle, isPresented: shown($removal), titleVisibility: .visible, presenting: removal) { item in
            Button(String(format: tr("Xóa %@"), item.name), role: .destructive) { remove(item) }
        }
    }

    private var withSelection: some View {
        withPrompts
        // Chọn nhiều CHỈ trong các mục đang hiển thị: đổi bộ lọc/danh sách -> bỏ chọn mục bị ẩn (R8-07).
        // Tệp đã chọn bị thay bằng tệp khác cùng tên thì cũng bỏ chọn.
        .onChange(of: model.stamp) { _ in keepShownPicks() }
        .onChange(of: picked) { rememberPicks($0) }
        .confirmationDialog(batchTitle, isPresented: $confirmBatch, titleVisibility: .visible) {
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
            if offline { placing = nil; details = nil }
        }
    }

    private var withSheets: some View {
        withSelection
        .sheet(item: $details) { item in
            NavStack {
                ItemDetails(item: item)
                    .toolbar { Button(tr("Đóng")) { details = nil }.barItem() }
            }
        }
        .sheet(item: $snippet) { item in
            if let url = item.target { SnippetScreen(source: .init(bundle: nil, file: url.path)) { saveSnippet(url, $0) } }
        }
        .alert(tr("Tệp .snippet hỏng"), isPresented: shown($badSnippet), presenting: badSnippet) { b in
            Button(tr("Mở dạng văn bản")) { openFile(b.url) }
            Button(tr("Đóng"), role: .cancel) {}
        } message: { b in Text(b.url.lastPathComponent + "\n" + b.why) }
        .sheet(item: $aboutPackage) { item in
            NavStack { PackageDetails(url: item.target ?? item.id).toolbar { Button(tr("Đóng")) { aboutPackage = nil }.barItem() } }
        }
    }

    var body: some View {
        withSheets
        .confirmationDialog(xpaClash?.title ?? "", isPresented: shown($xpaClash), titleVisibility: .visible, presenting: xpaClash) { c in
            Button(tr("Thay gói cũ"), role: .destructive) { installPackage(c.file, replacing: c.found) }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .sheet(item: $placing) { p in
            MovePicker(placement: p, onPick: { place(p, in: $0) }, onCancel: { placing = nil })
                .disabled(!verified || awaitingNetwork)
        }
        .sheet(item: $locking) { p in
            ZipPasswordSheet { archive(p.items, password: $0) }
        }
        .confirmationDialog(scanned ?? "", isPresented: shown($scanned), titleVisibility: .visible, presenting: scanned) { text in
            #if os(iOS)
            Button(tr("Sao chép")) { UIPasteboard.general.string = text }
            #endif
            Button(tr("Đóng"), role: .cancel) {}
        }
        .onScenePhase { p in
            refreshOffer()
            if p == .active && onScreen { refresh() }           // tệp có thể đã đổi từ ứng dụng khác khi ở nền
        }
        .onChange(of: pasteDetect) { _ in refreshOffer() }
    }
}

/// One row of the list. Compared by what it shows: typing, choosing or opening the actions of one row must not build all the others again.
private struct ExplorerRow: View, Equatable {
    struct Look: Equatable { let directory: URL, chosen, revealed, selecting, open, allowed, hover, short, plain: Bool, viewers: Int }
    let list: Explorer
    let item: Entry
    let look: Look
    nonisolated static func == (a: ExplorerRow, b: ExplorerRow) -> Bool { a.look == b.look && a.item == b.item }
    var body: some View { list.row(item) }
}
/// Thông tin một gói XPP (Info.lua, PackageControl, yêu cầu không đạt).
private struct PackageDetails: View {
    let url: URL
    @State private var info: XppInfo?
    @State private var icon: UIImage?
    @State private var failure: String?
    var body: some View {
        List {
            if let i = info {
                Section {
                    if let icon {
                        Image(uiImage: icon).resizable().scaledToFit().frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 14)).frame(maxWidth: .infinity)
                    }
                    valueRow(tr("Tên"), value: i.name)
                    valueRow(tr("Phiên bản"), value: i.version)
                    valueRow("ID", value: i.identifier)
                    if !i.executable.isEmpty { valueRow("Executable", value: i.executable) }
                    if !i.interface.isEmpty { valueRow("MainInterfaceFile", value: i.interface) }
                }
                let unmet = XppPackage.unmet(i, .current)
                if !unmet.isEmpty { Section(tr("Không đạt yêu cầu")) { ForEach(unmet, id: \.self) { Text($0).foregroundColor(.red) } } }
                if !i.about.isEmpty { Section("PackageControl") { ForEach(i.about, id: \.key) { valueRow($0.key, value: $0.value) } } }
            } else if let failure { Text(failure).foregroundColor(.red) } else { ProgressView() }
        }
        .navigationTitle(url.deletingPathExtension().lastPathComponent).navigationBarTitleDisplayMode(.inline)
        .task {
            let url = url
            switch await Task.detached(operation: { Result { try XppPackage.info(url) } }).value {
            case .success(let i):
                info = i
                let made = try? await OffMain.run { try XppPackage.file(url, i.text("BundleIconFile")).map { try LabImage.icon($0, edge: 192) } }
                if let made, !Task.isCancelled { icon = UIImage(cgImage: made) }                       // gói không có biểu tượng: chỉ hiện chữ
            case .failure(let e): failure = e.localizedDescription
            }
        }
    }
}

/// Các mục đang chờ chọn thư mục đích.
struct Placement: Identifiable {
    enum Mode: String { case move, copy, link }
    let id = UUID()
    let mode: Mode
    let items: [Entry]
    /// Đường dẫn các thư mục trong nhóm: không đưa vào chính nó hay hậu duệ (đặt liên kết cũng vậy: sẽ thành vòng). Tính một lần: nhóm có thể có hàng nghìn mục.
    let folders: Set<String>
    let parents: Set<String>

    init(mode: Mode, items: [Entry]) {
        self.mode = mode; self.items = items
        folders = Set(items.lazy.filter(\.folder).map(\.id.path))
        parents = Set(items.map { $0.id.deletingLastPathComponent().path })
    }
}

/// Đặt mật khẩu cho tệp ZIP sắp nén (AES-256). Gõ hai lần vì quên là mất.
private struct ZipPasswordSheet: View {
    let done: (String) -> Void
    @State private var first = ""
    @State private var second = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavStack {
            Form {
                Section {
                    SecureField(tr("Mật khẩu"), text: $first)
                    SecureField(tr("Nhập lại mật khẩu"), text: $second)
                    if !second.isEmpty && first != second { Text(tr("Hai lần nhập chưa khớp.")).foregroundColor(.red) }
                } footer: { Text(tr("Mã hoá AES-256. Tên tệp bên trong vẫn xem được; quên mật khẩu thì không mở lại được nội dung.")) }
            }
            .navigationTitle(tr("Nén có mật khẩu…"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy")) { dismiss() }.barItem() }
                ToolbarItem(placement: .confirmationAction) { Button(tr("Nén")) { dismiss(); done(first) }.barItem().disabled(first.isEmpty || first != second) }
            }
        }
    }
}

struct MovePicker: View {
    let placement: Placement
    let onPick: (URL) -> Void
    let onCancel: () -> Void
    var body: some View {
        NavStack {
            FolderBrowser(directory: Explorer.home, placement: placement, onPick: onPick)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy"), action: onCancel).barItem() }
                }
        }
    }
}

struct FolderBrowser: View {
    let directory: URL
    let placement: Placement
    let onPick: (URL) -> Void
    @State private var found: ExplorerListing.Folders?
    @State private var loadError: String?
    @State private var round = 0

    private func forbidden(_ dir: URL) -> Bool { ExplorerListing.within(dir.path, placement.folders) }
    private var title: String {
        switch placement.mode {
        case .move: return tr("Chuyển vào thư mục này")
        case .copy: return tr("Sao chép vào thư mục này")
        case .link: return tr("Đặt liên kết ở thư mục này")
        }
    }

    private func load() async {
        let dir = directory
        loadError = nil
        do { found = try await OffMain.run { try ExplorerListing.folders(in: dir) } }
        catch { if !Task.isCancelled { found = nil; loadError = error.localizedDescription } }
    }

    var body: some View {
        List {
            Button(title) { onPick(directory) }
                .disabled(forbidden(directory) || (placement.mode == .move && placement.parents == [directory.path]))
            if let loadError {
                Text(verbatim: loadError).foregroundColor(.red)
                Button(tr("Thử lại")) { round += 1 }
            }
            if let found {
                if found.unreadable > 0 {
                    Text(String(format: tr("Không đọc được thông tin của %ld mục — danh sách này thiếu chúng."), found.unreadable)).font(.footnote).foregroundColor(AppTheme.warn)
                }
                ForEach(found.urls, id: \.self) { sub in
                    NavigationLink {
                        FolderBrowser(directory: sub, placement: placement, onPick: onPick)
                    } label: {
                        Label(sub.lastPathComponent, systemImage: "folder.fill")
                    }.disabled(forbidden(sub))
                }
            } else if loadError == nil { ProgressView().accessibilityLabel(tr("Đang tải danh sách")) }
        }
        .navigationTitle(directory == Explorer.home ? tr("Chọn thư mục đích") : directory.lastPathComponent)
        .task(id: round) { await load() }
    }
}

/// "Mở bằng…" trong sheet: trình soạn thảo báo còn thay đổi chưa lưu thì vuốt xuống bị chặn và nút Đóng hỏi trước.
private struct OpenWithSheet<Content: View>: View {
    let file: URL
    let close: () -> Void
    @ViewBuilder let content: () -> Content
    @State private var dirty = false
    @State private var confirm = false

    var body: some View {
        let report: (Bool) -> Void = { dirty = $0 }
        NavigationView {
            content()
                .environment(\.reportDocumentDirty, report)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { if dirty { confirm = true } else { close() } }.barItem() }
                }
        }
        .navigationViewStyle(.stack)
        .interactiveDismissDisabled(dirty)
        .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"), isPresented: $confirm, titleVisibility: .visible) {
            Button(tr("Bỏ thay đổi"), role: .destructive) { DraftStore.shared.discard(file); close() }
            Button(tr("Hủy"), role: .cancel) {}
        }
    }
}

private struct ItemDetails: View {
    let item: Entry
    @State private var preview: DocumentTools.Excerpt?
    @State private var copied = false
    @State private var failure = ""
    private var readable: Bool { !item.folder && item.link == nil && TextDocument.accepts(item.id) }

    var body: some View {
        List {
            valueRow(tr("Tên"), value: item.name)
            valueRow(tr("Loại mục"), value: item.link != nil ? tr("Liên kết tượng trưng")
                     : (item.folder ? tr("Thư mục") : item.id.pathExtension.uppercased()))
            if case .inside(let rel, _)? = item.link { valueRow(tr("Đích"), value: rel.isEmpty ? "/" : rel.joined(separator: "/")) }
            if let size = item.size, !item.folder {
                valueRow(tr("Kích thước của mục"), value: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file) + (size > 999 ? " (\(size) byte)" : ""))
            }
            if let date = item.created {
                valueRow(tr("Ngày tạo"), value: date.formatted())
            }
            if let date = item.modified {
                valueRow(tr("Ngày thay đổi"), value: date.formatted())
            }
            if item.link == nil { Section { NavigationLink(tr("Quyền và chủ sở hữu")) { FileRights(path: item.id.path, folder: item.folder) } } }
            Section(tr("Đường dẫn")) {
                Text(verbatim: item.id.path).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                Button(copied ? tr("Đã sao chép.") : tr("Sao chép đường dẫn")) { UIPasteboard.general.string = item.id.path; copied = true }
            }
            if readable {
                Section(tr("Xem trước")) {
                    if !failure.isEmpty { Text(failure).foregroundColor(.red) }
                    else if let preview {
                        Text(verbatim: preview.text).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                        if preview.truncated { Text(tr("Chỉ hiện phần đầu của tệp — mở tệp để xem đủ.")).font(.footnote).foregroundColor(.secondary) }
                    } else { ProgressView() }
                }
            }
        }
        .navigationTitle(tr("Chi tiết mục"))
        .task(id: item.id) {
            guard readable else { return }
            let url = item.id
            do { preview = try await OffMain.run { try DocumentTools.excerpt(url) } }
            catch { if !Task.isCancelled { failure = error.localizedDescription } }
        }
    }
}

private extension View {
    func namePrompt(_ title: String, presented: Binding<Bool>, name: Binding<String>, field: String? = nil, problem: String = "", action: String = tr("Lưu"), save: @escaping () -> Void) -> some View {
        modifier(NamePrompt(title: title, presented: presented, name: name, field: field, problem: problem, action: action, save: save))
    }
}
/// Asks for one line of text. An alert; iOS 15 has no text field in an alert of SwiftUI: a sheet there.
private struct NamePrompt: ViewModifier {
    let title: String
    @Binding var presented: Bool
    @Binding var name: String
    let field: String?
    let problem: String
    let action: String
    let save: () -> Void
    @State private var accepted = false

    func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content.alert(title, isPresented: $presented) {
                TextField(field ?? tr("Tên"), text: $name).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(field == nil ? .default : .URL)
                Button(action, action: save)
                Button(tr("Hủy"), role: .cancel) {}
            } message: { if !problem.isEmpty { Text(problem) } }
        } else {
            // Saved once the sheet is gone: a question that follows (another extension) cannot be shown while it closes.
            content.sheet(isPresented: $presented, onDismiss: { if accepted { accepted = false; save() } }) {
                NameSheet(title: title, name: $name, field: field, problem: problem, action: action, close: { presented = false }, accept: { accepted = true; presented = false })
            }
        }
    }
}
private struct NameSheet: View {
    let title: String
    @Binding var name: String
    let field: String?
    let problem: String
    let action: String
    let close: () -> Void
    let accept: () -> Void
    @FocusState private var focused: Bool
    private var empty: Bool { name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var body: some View {
        NavStack {
            Form {
                Section {
                    TextField(field ?? tr("Tên"), text: $name).textInputAutocapitalization(.never).mocAutocorrectionDisabled().keyboardType(field == nil ? .default : .URL)
                        .focused($focused).submitLabel(.done).onSubmit { if !empty { accept() } }
                } footer: { if !problem.isEmpty { Text(problem).foregroundColor(.red) } }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy"), action: close).barItem() }
                ToolbarItem(placement: .confirmationAction) { Button(action, action: accept).barItem().disabled(empty) }
            }
            .task { if (try? await Task.sleep(nanoseconds: 550_000_000)) != nil { focused = true } }              // iOS 15 ignores it while the sheet still moves
        }
    }
}

/// Files copied or cut in one folder, waiting to be pasted in another.
@MainActor final class FileClipboard: ObservableObject {
    static let shared = FileClipboard()
    @Published var held: Placement?
}

private struct SharedFiles: Identifiable { let id = UUID(); let urls: [URL] }

/// Recent app events, newest last.
private struct JournalSheet: View {
    let lines: [String]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavStack {
            List {
                if lines.isEmpty { Text(tr("Chưa có")).foregroundColor(.secondary) }
                ForEach(lines.indices, id: \.self) { Text(lines[$0]) }
            }
            .navigationTitle(tr("Lịch sử"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { dismiss() }.barItem() } }
        }
    }
}

/// Icon of the action bar, grey while its action is not available.
private struct ToolIcon: View {
    let symbol: String
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        Image(systemName: symbol).font(.system(size: 21)).foregroundColor(enabled ? AppTheme.brand : Color(uiColor: .tertiaryLabel))
            .frame(maxWidth: .infinity, minHeight: 50).contentShape(Rectangle())
    }
}
