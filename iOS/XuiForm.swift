#if os(iOS)
import SwiftUI
import UIKit
import ImageIO
import MessageUI
import SafariServices

/// Giao diện cấu hình XUI: dựng form SwiftUI từ `XuiDocument` (iOS/XuiModel.swift). Ô, thuộc tính, hành động theo tài liệu công khai
/// https://xxtouch.app/docs/XUI/ — bảng đối chiếu: docs/XPP-XUI-SPEC.md. Quy tắc giá trị/kho nằm ở XuiModel (test Linux: tests/xui); tệp này chỉ dựng
/// hình nên CẦN Xcode + thiết bị để kiểm (docs/DEVICE-TEST-MATRIX.md).

extension Notification.Name {
    static let xuiChanged = Notification.Name("moc.xui.changed")        // object: tên phân vùng
    static let xuiReload = Notification.Name("moc.xui.reload")
}

// MARK: - mở/đóng từ script (xui.show/dismiss/reload) và từ trình quản lý tệp

/// Mọi hàm gọi trên main.
final class XuiPresenter {
    static let shared = XuiPresenter()
    private weak var host: UIHostingController<AnyView>?
    private var turn = 0                                        // latest show/dismiss command; retries of an older one are dropped

    func show(bundle: URL, file: String) { turn += 1; open(bundle: bundle, file: file, turn: turn, tries: 0) }
    private func open(bundle: URL, file: String, turn mine: Int, tries: Int) {
        guard mine == turn else { return }
        let root = AnyView(XuiScreen(bundle: bundle, file: file) { [weak self] in self?.dismiss() }.id(UUID()))
        if let host, host.presentingViewController != nil, !host.isBeingDismissed { host.rootView = root; return }
        guard let top = topViewController(), top.viewIfLoaded?.window != nil, !top.isBeingDismissed, !top.isBeingPresented else {
            // The previous page (or another box) is still closing: wait for it, 3 seconds at most.
            if tries < 15 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self.open(bundle: bundle, file: file, turn: mine, tries: tries + 1) }; return }
            AutomationHost.shared.appendLog("⛔︎ xui.show: " + tr("Ứng dụng chưa sẵn sàng để mở giao diện")); return
        }
        let vc = UIHostingController(rootView: root)
        vc.modalPresentationStyle = UIDevice.current.userInterfaceIdiom == .pad ? .formSheet : .pageSheet
        host = vc
        top.present(vc, animated: true)
    }
    /// Closes the page AND its children (file picker, Safari…): dismiss on the page itself would only close the child.
    func dismiss() {
        turn += 1
        host?.presentingViewController?.dismiss(animated: true)
        host = nil
    }

    /// Lỗi của xui.*: "hiện trong ứng dụng" — nhật ký + hộp báo khi hiện được.
    func fail(_ message: String) {
        AutomationHost.shared.appendLog("⛔︎ " + message)
        guard let top = topViewController(), !(top is UIAlertController), top.viewIfLoaded?.window != nil, !top.isBeingDismissed else { return }
        let a = UIAlertController(title: tr("Giao diện cấu hình"), message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: tr("Đóng"), style: .cancel))
        top.present(a, animated: true)
    }
}

@_cdecl("moc_host_xui")
func moc_host_xui(_ op: UnsafePointer<CChar>?, _ arg: UnsafePointer<CChar>?, _ bundle: UnsafePointer<CChar>?) {
    guard let op, let arg, let bundle, !EngineProcess.alone else { return }
    let what = String(cString: op), text = String(cString: arg), path = String(cString: bundle)
    if ServiceProcess.on {                                                       // the pages are in the application
        let m: [String: Any] = ["do": what, "arg": text, "bundle": path]
        if what == "show", !Thread.isMainThread { _ = ServiceProcess.call("xui", m, front: true, stop: { moc_host_should_stop() != 0 }) } else { ServiceProcess.order("xui", m) }
        if what == "error" { AutomationHost.shared.appendLog("⛔︎ " + text) }
        return
    }
    showXui(what, text, path)
}
func showXui(_ what: String, _ text: String, _ path: String) {
    DispatchQueue.main.async {
        switch what {
        case "show":
            if path.isEmpty { XuiPresenter.shared.fail("xui.show: " + tr("chỉ dùng được trong gói XPP")) }
            else { XuiPresenter.shared.show(bundle: URL(fileURLWithPath: path, isDirectory: true), file: text) }
        case "dismiss": XuiPresenter.shared.dismiss()
        case "reload": NotificationCenter.default.post(name: .xuiReload, object: nil)
        case "changed": NotificationCenter.default.post(name: .xuiChanged, object: text)
        case "error": XuiPresenter.shared.fail(text)
        default: break
        }
    }
}

// MARK: - trạng thái một trang

final class XuiPage: ObservableObject {
    /// Dựng tài liệu + đọc/ghi kho: nối tiếp, ngoài main.
    private static let queue = DispatchQueue(label: "moc.xui", qos: .userInitiated)
    let bundle: URL, file: String
    private let store = XuiStore(root: Explorer.home)
    @Published private(set) var document: XuiDocument?
    @Published private(set) var failure: String?
    @Published var note: String?
    @Published private var values: [String: [String: XuiValue]] = [:]
    @Published private var locals: [Int: XuiValue] = [:]               // ô không gắn defaults/key: chỉ giữ khi trang còn mở
    private var writing = 0
    private var checks: [String: Int] = [:]

    /// Kiểm nội dung chạy ngoài main nên có thể xong lệch thứ tự: chỉ lượt gửi mới nhất của một khoá được lưu hay báo lỗi.
    @MainActor func submit(_ c: XuiCell, _ s: String, quiet: Bool = false, refused: () -> Void = {}) async -> Bool {
        let id = Self.id(c), turn = (checks[id] ?? 0) + 1
        checks[id] = turn
        let p = await Task.detached(priority: .userInitiated) { XuiRules.problem(c, s) }.value
        guard checks[id] == turn else { return false }
        if let p { if !quiet { note = p }; refused(); return false }
        set(c, .string(s))
        return true
    }
    /// Like `submit` for callers that cannot await; `settle` knows to wait.
    @MainActor func send(_ c: XuiCell, _ s: String, quiet: Bool = false, saved: @escaping () -> Void = {}, refused: @escaping () -> Void = {}) {
        checking += 1
        Task { @MainActor in
            defer { checking -= 1 }
            if await submit(c, s, quiet: quiet, refused: refused) { saved() }
        }
    }
    private var checking = 0
    /// Cell identity: its storage key if any (cells may share one), otherwise its index.
    static func id(_ c: XuiCell) -> String { c.slot.map { $0.defaults + "\u{0}" + $0.key } ?? "#\(c.id)" }
    /// Cell being edited: call to save the current text now.
    var editing: (() -> Void)?
    /// Text rejected when leaving a Textarea: kept so reopening the cell continues the edit.
    var rejected: [String: String] = [:]
    /// Ends editing and waits for pending checks and writes (3 seconds at most): a button that runs a script must see the values on screen.
    @MainActor private func settle() async {
        editing?()
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        for _ in 0 ..< 150 where checking > 0 || writing > 0 { try? await Task.sleep(nanoseconds: 20_000_000) }
    }
    /// Document load count: pictures re-read their file after xui.reload().
    @Published private(set) var generation = 0

    init(bundle: URL, file: String) { self.bundle = bundle; self.file = file }

    private static func partitions(_ d: XuiDocument) -> Set<String> { Set(d.sections.flatMap(\.cells).compactMap { $0.slot?.defaults }) }

    func load() {
        let bundle = bundle, file = file, store = store
        Self.queue.async {
            let made = Result { try XppPackage.document(bundle, file, home: Explorer.home, languages: Array(Locale.preferredLanguages.prefix(8))) }
            var read: [String: [String: XuiValue]] = [:]
            if case .success(let d) = made { for p in Self.partitions(d) { read[p] = store.read(p) } }
            DispatchQueue.main.async {
                switch made {
                case .success(let d): self.document = d; self.failure = nil; self.values = read; self.locals = [:]; self.generation += 1      // cell indexes may belong to other cells now
                case .failure(let e): self.document = nil; self.failure = e.localizedDescription
                }
            }
        }
    }

    /// Đọc lại kho (script hoặc trang khác vừa đổi). Đang có lần ghi chờ -> bỏ, lần ghi đó sẽ tự báo đổi.
    func refresh() {
        guard let document else { return }
        let parts = Self.partitions(document), store = store
        Self.queue.async {
            let read = Dictionary(uniqueKeysWithValues: parts.map { ($0, store.read($0)) })
            DispatchQueue.main.async { if self.writing == 0 { self.values = read } }
        }
    }

    func value(_ c: XuiCell) -> XuiValue? {
        XuiRules.current(c, stored: c.slot.map { values[$0.defaults]?[$0.key] } ?? locals[c.id])
    }
    func isStored(_ c: XuiCell) -> Bool { c.slot.map { values[$0.defaults]?[$0.key] != nil } ?? false }

    /// Lưu giá trị (nil = xoá khoá).
    func set(_ c: XuiCell, _ v: XuiValue?) {
        guard !c.readonly else { return }
        guard let s = c.slot else { locals[c.id] = v; return }
        values[s.defaults, default: [:]][s.key] = v
        writing += 1
        let store = store
        Self.queue.async {
            let ok = store.update(s.defaults, [s.key: v])
            DispatchQueue.main.async {
                self.writing -= 1
                if !ok { self.note = String(format: tr("Không lưu được cấu hình “%@”."), s.defaults) }
                NotificationCenter.default.post(name: .xuiChanged, object: s.defaults)
            }
        }
    }

    func perform(_ c: XuiCell) {
        guard !c.readonly else { return }
        Task { @MainActor in await settle(); act(c) }
    }
    @MainActor private func act(_ c: XuiCell) {
        switch XuiRules.action(c) {
        case .reload: NotificationCenter.default.post(name: .xuiReload, object: nil)
        case .null: set(c, nil)
        case .open(let s):
            guard let u = XuiRules.web(s) else { note = tr("URL không hợp lệ (cần http/https)."); return }
            UIApplication.shared.open(u) { ok in if !ok { self.note = String(format: tr("Không mở được %@."), s) } }
        case .script(let s): launch(s)
        case .scan:
            mocScanCode { got in
                switch got {
                case .success(let text): self.set(c, .string(text))
                case .failure(let e): if !e.message.isEmpty { self.note = e.message }
                }
            }
        case .mail(let m): Task { @MainActor in XuiMail.compose(m, bundle: bundle) { self.note = $0 } }
        case .command(let s):
            guard Scheduler.shared.eligibleUntil > Date() else { note = tr("Chưa xác minh giấy phép."); return }
            AutomationHost.shared.run(XuiRules.commandScript(s, c), label: c.label.isEmpty ? "RunCommand" : c.label, context: .init(script: nil, bundle: bundle.path)) { ok, message in
                if ok { NotificationCenter.default.post(name: .xuiChanged, object: c.slot?.defaults) } else { self.note = message }
            }
        case .missing(let k): note = String(format: tr("Nút thiếu tham số “%@”."), k)
        case .unknown(let a): note = String(format: tr("Không có hành động “%@”."), a)
        }
    }

    /// LaunchScript: đường dẫn trong gói, hoặc trong Documents (tương đối thư mục script / tuyệt đối). Tài liệu không nói gốc tương đối — UNVERIFIED.
    private func launch(_ path: String) {
        Task { @MainActor in
            guard Scheduler.shared.eligibleUntil > Date() else { note = tr("Chưa xác minh giấy phép."); return }
            start(path)
        }
    }
    private func start(_ path: String) {
        var url = XppPackage.file(bundle, path), inside = true
        if url == nil {
            inside = false
            url = WebApiCompat.selectedScript("lua/scripts/" + path, root: Explorer.home)
            if url == nil, let rel = PathBytes.underHome(path, Explorer.home.path) { url = WebApiCompat.selectedScript(rel, root: Explorer.home) }
        }
        guard let url else { note = String(format: tr("Không thấy script %@."), path); return }
        AutomationHost.shared.runFile(url, bundle: inside ? bundle : nil) { ok, message in if !ok { self.note = message } }
    }
}

/// Kiểm nội dung ngoài main, 0,2 giây sau lần gõ cuối; kết quả của nội dung cũ bị bỏ.
@MainActor private final class XuiCheck: ObservableObject {
    @Published private(set) var problem: String?
    @Published private(set) var checked: String?
    private var task: Task<Void, Never>?
    func run(_ cell: XuiCell, _ text: String) {
        task?.cancel()
        task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            let p = await Task.detached(priority: .userInitiated) { XuiRules.problem(cell, text) }.value
            guard !Task.isCancelled else { return }
            self?.problem = p; self?.checked = text
        }
    }
    func passed(_ text: String) -> Bool { problem == nil && checked.map { $0.utf8.elementsEqual(text.utf8) } == true }
}

/// Hộp nhập một dòng bằng UIAlertController: ô nhập trong `.alert` của SwiftUI chỉ có từ iOS 16.
@MainActor private func xuiAsk(_ cell: XuiCell, text: String, fail: (String) -> Void, done: @escaping (String) -> Void) {
    guard let top = topViewController() else { fail(tr("Không hiện được hộp nhập — hãy thử lại.")); return }
    let a = UIAlertController(title: cell.text("prompt"), message: cell.text("message"), preferredStyle: .alert)
    a.addTextField { f in
        f.text = text; f.placeholder = cell.text("placeholder"); f.isSecureTextEntry = cell.flag("isSecure"); f.keyboardType = xuiKeyboard(cell.text("keyboard"))
        f.autocapitalizationType = .none; f.autocorrectionType = .no; f.clearButtonMode = .whileEditing
    }
    a.addAction(UIAlertAction(title: cell["cancelTitle"]?.string ?? tr("Hủy"), style: .cancel))
    a.addAction(UIAlertAction(title: cell["okTitle"]?.string ?? tr("Lưu"), style: .default) { [weak a] _ in done(a?.textFields?.first?.text ?? "") })
    top.present(a, animated: true)
}

@MainActor private enum XuiMail {
    private final class Delegate: NSObject, MFMailComposeViewControllerDelegate {
        var report: ((String) -> Void)?
        func mailComposeController(_ c: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            let failed = result == .failed || error != nil, text = error?.localizedDescription, tell = report
            report = nil
            c.dismiss(animated: true) { if failed { tell?(text ?? tr("Không gửi được thư.")) } }
        }
    }
    private static let delegate = Delegate()

    static func compose(_ m: XuiRules.Mail, bundle: URL, fail: @escaping (String) -> Void) {
        guard MFMailComposeViewController.canSendMail() else { fail(tr("Máy chưa cài tài khoản thư.")); return }
        Task {
            let got = await Task.detached(priority: .userInitiated) { Result { try files(m.attachments, bundle) } }.value
            switch got {
            case .failure(let e): fail(e.localizedDescription)
            case .success(let list):
                guard let top = topViewController() else { fail(tr("Không mở được khung soạn thư — hãy thử lại.")); return }
                let vc = MFMailComposeViewController()
                delegate.report = fail
                vc.mailComposeDelegate = delegate
                vc.setSubject(m.subject); vc.setToRecipients(m.to); vc.setCcRecipients(m.cc); vc.setBccRecipients(m.bcc)
                for f in list { vc.addAttachmentData(f.data, mimeType: "application/octet-stream", fileName: f.name) }
                top.present(vc, animated: true)
            }
        }
    }
    /// Đọc ngoài main; cộng dung lượng TRƯỚC khi đọc. Trần 20 MB: hộp thư thường chặn trên 25 MB, và dữ liệu nằm trọn trong bộ nhớ tới khi gửi xong.
    nonisolated private static func files(_ paths: [String], _ bundle: URL) throws -> [(name: String, data: Data)] {
        var urls: [URL] = [], total = 0
        for a in paths {
            guard let url = XppPackage.file(bundle, a) ?? PathBytes.inside(a, Explorer.home.path).flatMap({ WebApiCompat.selectedScript($0, root: Explorer.home) }),
                  let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { throw XppPackage.Failure(message: String(format: tr("Không đọc được tệp đính kèm %@."), a)) }
            total += size; urls.append(url)
            guard total <= 20 << 20 else { throw XppPackage.Failure(message: String(format: tr("Tệp đính kèm vượt quá %d MB."), 20)) }
        }
        return try urls.map { u in
            guard let d = try? Data(contentsOf: u) else { throw XppPackage.Failure(message: String(format: tr("Không đọc được tệp đính kèm %@."), u.lastPathComponent)) }
            return (u.lastPathComponent, d)
        }
    }
}

// MARK: - khung trang

extension XuiTheme {
    func tint(_ keys: String...) -> Color? { color(keys).map { Color(.sRGB, red: $0.r, green: $0.g, blue: $0.b, opacity: $0.a) } }
    func ui(_ keys: String...) -> UIColor? { color(keys).map { UIColor(red: $0.r, green: $0.g, blue: $0.b, alpha: $0.a) } }
    /// Text and buttons in the bar: `navigationTitleColor`; otherwise white, or black on a light `navigationBarColor`.
    var barText: UIColor {
        if let c = ui("navigationTitleColor") { return c }
        guard let b = color("navigationBarColor") else { return .white }
        return 0.299 * b.r + 0.587 * b.g + 0.114 * b.b > 0.62 ? .black : .white
    }
}

/// Màn hình gốc (có thanh điều hướng + nút Đóng).
struct XuiScreen: View {
    let bundle: URL
    let file: String
    let close: () -> Void
    var body: some View {
        NavStack(branded: false) {
            XuiPageView(bundle: bundle, file: file, close: close)
        }
    }
}

struct XuiPageView: View {
    let inherited: XuiTheme
    @StateObject private var page: XuiPage

    let close: (() -> Void)?

    init(bundle: URL, file: String, theme: XuiTheme = XuiTheme(), close: (() -> Void)? = nil) {
        inherited = theme; self.close = close
        _page = StateObject(wrappedValue: XuiPage(bundle: bundle, file: file))
    }
    private var theme: XuiTheme { page.document.map { inherited.merged($0.theme) } ?? inherited }

    var body: some View {
        content
            .modifier(XuiBarTitle(title: page.document?.title ?? "", theme: theme))
            .toolbar {
                // `if` phải nằm TRONG ToolbarItem: điều kiện ở mức toolbar chỉ có từ iOS 16.
                ToolbarItem(placement: .cancellationAction) { if let close { Button(tr("Đóng"), action: close).foregroundColor(Color(uiColor: theme.barText)) } }
            }
            .modifier(XuiChrome(theme: theme))
            .background(XuiBarTint(color: theme.barText).frame(width: 0, height: 0))
            .tint(theme.tint("tintColor"))
            .onAppear { if page.document == nil { page.load() } else { page.refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: .xuiChanged)) { _ in page.refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .xuiReload)) { _ in page.load() }
            .alert(tr("Giao diện cấu hình"), isPresented: Binding(get: { page.note != nil }, set: { if !$0 { page.note = nil } })) {
                Button(tr("Đóng"), role: .cancel) {}
            } message: { Text(page.note ?? "") }
    }

    @ViewBuilder private var content: some View {
        if let d = page.document {
            if theme.plain { list(d).listStyle(.plain) } else { list(d).listStyle(.insetGrouped) }
        } else if let e = page.failure {
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundColor(.orange)
                Text(e).multilineTextAlignment(.center).textSelection(.enabled)
                Button(tr("Thử lại")) { page.load() }
            }.padding().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
    }

    private func list(_ d: XuiDocument) -> some View {
        List {
            if !d.header.isEmpty || !d.subheader.isEmpty {
                VStack(spacing: 6) {
                    if !d.header.isEmpty { Text(d.header).font(.title2.bold()).foregroundColor(theme.tint("headerTextColor") ?? .primary) }
                    if !d.subheader.isEmpty { Text(d.subheader).font(.subheadline).foregroundColor(theme.tint("subheaderTextColor") ?? .secondary) }
                }
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                .listRowBackground(theme.tint("headerBackgroundColor") ?? Color.clear)
                .listRowSeparator(.hidden)
            }
            ForEach(d.sections) { s in
                let t = theme.merged(s.head.theme)
                Section {
                    ForEach(s.cells) { c in
                        XuiRow(page: page, cell: c, theme: theme.merged(c.theme))
                            .frame(minHeight: c.kind == .Image || c.kind == .AnimatedImage ? nil : c.height.map { CGFloat($0) })
                            .listRowBackground(c.theme.tint("backgroundColor") ?? theme.merged(c.theme).tint("cellBackgroundColor"))
                            .listRowSeparatorTint(theme.tint("separatorColor"))
                    }
                } header: {
                    if !s.head.label.isEmpty { Text(s.head.label).foregroundColor(t.tint("groupHeaderTextColor")).background(t.tint("groupHeaderBackgroundColor") ?? .clear) }
                } footer: {
                    let f = s.head.text("footerText")
                    if !f.isEmpty { Text(f).foregroundColor(t.tint("groupFooterTextColor", "footerTextColor")).background(t.tint("groupFooterBackgroundColor", "footerBackgroundColor") ?? .clear) }
                }
            }
        }
    }
}

/// Title in the colour that can be read on the bar of the package; the one of the system is always white here.
private struct XuiBarTitle: ViewModifier {
    let title: String
    let theme: XuiTheme
    func body(content: Content) -> some View {
        content.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .principal) { Text(title).font(.headline).lineLimit(1).foregroundColor(Color(uiColor: theme.barText)) } }
    }
}

/// Page background and navigation bar. SwiftUI on iOS 16+, UIKit on iOS 15 (XuiLegacyChrome).
private struct XuiChrome: ViewModifier {
    let theme: XuiTheme
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content
                .scrollContentBackground(theme.tint("backgroundColor") == nil && theme.backgroundImage == nil ? .automatic : .hidden)
                .background { background }
                .toolbarBackground(theme.tint("navigationBarColor") ?? .clear, for: .navigationBar)
                .toolbarBackground(theme.tint("navigationBarColor") == nil ? .automatic : .visible, for: .navigationBar)
        } else if theme.tint("backgroundColor", "navigationBarColor") != nil || theme.backgroundImage != nil {
            content.background { background }.background(XuiLegacyChrome(bar: theme.ui("navigationBarColor"), clear: theme.tint("backgroundColor") != nil || theme.backgroundImage != nil).frame(width: 0, height: 0))
        } else { content }
    }
    @ViewBuilder private var background: some View {
        if let p = theme.backgroundImage, let i = XuiPictures.image(p) { Image(uiImage: i).resizable().scaledToFill().ignoresSafeArea() }
        else if let c = theme.tint("backgroundColor") { c.ignoresSafeArea() }
    }
}

/// Back button of the bar this page sits in.
private struct XuiBarTint: UIViewControllerRepresentable {
    let color: UIColor
    final class Probe: UIViewController {
        var color = UIColor.white
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); apply() }
        func apply() { navigationController?.navigationBar.tintColor = color }
    }
    func makeUIViewController(context: Context) -> Probe { let p = Probe(); p.view.isUserInteractionEnabled = false; return p }
    func updateUIViewController(_ p: Probe, context: Context) { p.color = color; p.apply() }
}

/// iOS 15: `List` is an opaque UITableView and SwiftUI cannot colour the bar. An empty controller inside the page finds its page and uses public API;
/// system colours if not found.
private struct XuiLegacyChrome: UIViewControllerRepresentable {
    let bar: UIColor?
    let clear: Bool
    final class Probe: UIViewController {
        var bar: UIColor?, clear = false
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); apply() }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); apply() }
        func apply() {
            guard let page = parent else { return }
            if let bar, page.navigationItem.standardAppearance?.backgroundColor != bar {
                let a = UINavigationBarAppearance()
                a.configureWithOpaqueBackground()
                a.backgroundColor = bar
                page.navigationItem.standardAppearance = a; page.navigationItem.scrollEdgeAppearance = a; page.navigationItem.compactAppearance = a
            }
            if clear, let list = table(page.view, 0) { list.backgroundView = nil; list.backgroundColor = .clear }
        }
        private func table(_ v: UIView, _ depth: Int) -> UITableView? {
            if let t = v as? UITableView { return t }
            guard depth < 12 else { return nil }
            for s in v.subviews { if let t = table(s, depth + 1) { return t } }
            return nil
        }
    }
    func makeUIViewController(context: Context) -> Probe { let p = Probe(); p.view.isUserInteractionEnabled = false; return p }
    func updateUIViewController(_ p: Probe, context: Context) { p.bar = bar; p.clear = clear; p.apply() }
}

// MARK: - các ô

/// Row that opens a subpage. SwiftUI only draws the system arrow: with `disclosureIndicatorColor` the real link is hidden and the arrow drawn; VoiceOver still reads the real link.
private struct XuiNav<Page: View, Title: View>: View {
    let theme: XuiTheme
    @ViewBuilder let page: () -> Page
    @ViewBuilder let title: () -> Title
    var body: some View {
        if let c = theme.tint("disclosureIndicatorColor") {
            ZStack {
                NavigationLink(destination: page) { EmptyView() }.opacity(0)
                HStack(spacing: 8) { title().frame(maxWidth: .infinity, alignment: .leading); Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundColor(c) }
            }.accessibilityRepresentation { NavigationLink(destination: page, label: title) }
        } else { NavigationLink(destination: page, label: title) }
    }
}

/// Colour while pressed: `highlightedColor`, else `selectedColor`. UNVERIFIED: the docs only name them.
private struct XuiPress: ViewModifier {
    let theme: XuiTheme
    private struct Style: ButtonStyle {
        let color: Color
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.contentShape(Rectangle()).background((configuration.isPressed ? color : .clear).padding(.horizontal, -20).padding(.vertical, -11))
        }
    }
    @ViewBuilder func body(content: Content) -> some View {
        if let c = theme.tint("highlightedColor", "selectedColor") { content.buttonStyle(Style(color: c)) } else { content }
    }
}

/// UISwitch: SwiftUI cannot colour the off state and the knob.
private struct XuiSwitch: UIViewRepresentable {
    let on: Bool
    let theme: XuiTheme
    let label: String
    let changed: (Bool) -> Void
    final class Knob: UISwitch { override func layoutSubviews() { super.layoutSubviews(); layer.cornerRadius = bounds.height / 2 } }
    final class Coordinator: NSObject {
        var changed: (Bool) -> Void = { _ in }
        @objc func flip(_ s: UISwitch) { changed(s.isOn) }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> Knob {
        let v = Knob()
        v.addTarget(context.coordinator, action: #selector(Coordinator.flip(_:)), for: .valueChanged)
        v.setContentHuggingPriority(.required, for: .horizontal); v.setContentHuggingPriority(.required, for: .vertical)
        return v
    }
    func updateUIView(_ v: Knob, context: Context) {
        context.coordinator.changed = changed
        v.onTintColor = theme.ui("onTintColor", "tintColor"); v.thumbTintColor = theme.ui("thumbTintColor"); v.backgroundColor = theme.ui("offTintColor")
        v.isEnabled = context.environment.isEnabled
        v.accessibilityLabel = label
        if v.isOn != on { v.setOn(on, animated: true) }
    }
}

/// UISlider: SwiftUI cannot colour the knob.
private struct XuiTrack: UIViewRepresentable {
    let value: Double
    let range: ClosedRange<Double>
    let theme: XuiTheme
    let label: String
    let moved: (Double) -> Void
    let ended: () -> Void
    final class Coordinator: NSObject {
        var moved: (Double) -> Void = { _ in }, ended: () -> Void = {}
        @objc func move(_ s: UISlider) { moved(Double(s.value)); if !s.isTracking { ended() } }         // VoiceOver changes the value without a drag
        @objc func end(_ s: UISlider) { ended() }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UISlider {
        let v = UISlider()
        v.addTarget(context.coordinator, action: #selector(Coordinator.move(_:)), for: .valueChanged)
        v.addTarget(context.coordinator, action: #selector(Coordinator.end(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        return v
    }
    func updateUIView(_ v: UISlider, context: Context) {
        context.coordinator.moved = moved; context.coordinator.ended = ended
        v.minimumValue = Float(range.lowerBound); v.maximumValue = Float(range.upperBound)
        v.minimumTrackTintColor = theme.ui("tintColor"); v.thumbTintColor = theme.ui("thumbColor")
        v.isEnabled = context.environment.isEnabled
        v.accessibilityLabel = label
        if !v.isTracking { v.value = Float(value) }
    }
}

/// Pictures of rows and of the background: read again only when the file has changed, not each time a row is drawn.
private enum XuiPictures {
    private static let kept: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 120; c.totalCostLimit = 32 << 20; return c }()
    static func image(_ path: String) -> UIImage? {
        var s = stat()
        guard stat(path, &s) == 0 else { return UIImage(contentsOfFile: path) }      // UIKit also finds name@2x.png for a name without a file of its own
        #if os(Linux)
        let t = s.st_mtim
        #else
        let t = s.st_mtimespec
        #endif
        let key = "\(t.tv_sec).\(t.tv_nsec) \(s.st_size) \(path)" as NSString
        if let i = kept.object(forKey: key) { return i }
        guard let i = UIImage(contentsOfFile: path) else { return nil }
        kept.setObject(i, forKey: key, cost: Int(i.size.width * i.scale * i.size.height * i.scale) * 4)
        return i
    }
}

private struct XuiIcon: View {
    let path: String?
    var body: some View {
        if let path, let i = XuiPictures.image(path) {
            Image(uiImage: i).resizable().scaledToFit().frame(width: 28, height: 28).clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}

private func xuiAlignment(_ s: String) -> (frame: Alignment, text: TextAlignment) {
    switch s.lowercased() {
    case "center": return (.center, .center)
    case "right": return (.trailing, .trailing)
    default: return (.leading, .leading)                               // Natural/Justified: theo hướng chữ
    }
}

private struct XuiTitle: View {
    let cell: XuiCell
    let theme: XuiTheme
    var body: some View {
        HStack(spacing: 12) {
            XuiIcon(path: cell.icon)
            if !cell.label.isEmpty { Text(cell.label).foregroundColor(theme.tint("labelColor") ?? .primary) }
        }
    }
}

private struct XuiRow: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    private var stored: [XuiValue] { page.value(cell)?.array ?? [] }

    var body: some View {
        switch cell.kind {
        case .Group?: EmptyView()
        case .Link?: XuiLink(page: page, cell: cell, theme: theme)
        case .Switch?:
            if theme.tint("offTintColor", "thumbTintColor") != nil {
                HStack { XuiTitle(cell: cell, theme: theme); Spacer(minLength: 12); XuiSwitch(on: XuiRules.isOn(cell, page.value(cell)), theme: theme, label: cell.label) { page.set(cell, XuiRules.switched(cell, on: $0)) }.fixedSize() }.disabled(cell.readonly)
            } else {
                Toggle(isOn: Binding(get: { XuiRules.isOn(cell, page.value(cell)) }, set: { page.set(cell, XuiRules.switched(cell, on: $0)) })) { XuiTitle(cell: cell, theme: theme) }
                    .tint(theme.tint("onTintColor", "tintColor")).disabled(cell.readonly)
            }
        case .Button?:
            let a = xuiAlignment(cell.text("alignment"))
            Button { page.perform(cell) } label: {
                HStack(spacing: 12) { XuiIcon(path: cell.icon); Text(cell.label).multilineTextAlignment(a.text) }.frame(maxWidth: .infinity, alignment: a.frame)
            }
            .modifier(XuiPress(theme: theme)).foregroundColor(theme.tint("labelColor", "tintColor") ?? .accentColor).disabled(cell.readonly)
        case .TextField?: XuiTextField(page: page, cell: cell, theme: theme)
        case .Radio?: XuiTags(page: page, cell: cell, theme: theme, chosen: page.value(cell).map { [$0] } ?? []) { page.set(cell, $0.value) }
        case .Checkbox?: XuiTags(page: page, cell: cell, theme: theme, chosen: stored, pick: toggle)
        case .Segment?:
            Picker(cell.label, selection: Binding(get: { index }, set: { i in if let o = cell.options.first(where: { $0.id == i }) { page.set(cell, o.value) } })) {
                ForEach(cell.options) { Text($0.title).tag($0.id) }
            }.pickerStyle(.segmented).labelsHidden().disabled(cell.readonly)
        case .Option?, .MultipleOption?, .OrderedOption?: XuiOptionRow(page: page, cell: cell, theme: theme)
        case .EditableList?:
            XuiNav(theme: theme) { XuiListEditor(page: page, cell: cell, theme: theme) } title: { summary(String(stored.count)) }
        case .Slider?: XuiSlider(page: page, cell: cell, theme: theme)
        case .Stepper?: stepper
        case .DateTime?: XuiDateRow(page: page, cell: cell)
        case .TitleValue?: XuiValueRow(page: page, cell: cell) { summary(page.value(cell)?.text ?? "") }
        case .StaticText?:
            let a = xuiAlignment(cell.text("alignment"))
            let text = Text(cell.label).multilineTextAlignment(a.text).foregroundColor(theme.tint("labelColor") ?? .secondary).frame(maxWidth: .infinity, alignment: a.frame)
            if cell.flag("selectable") { text.textSelection(.enabled) } else { text }
        case .Textarea?:
            XuiNav(theme: theme) { XuiTextArea(page: page, cell: cell, theme: theme) } title: { summary(page.value(cell)?.text ?? "") }
        case .Image?, .AnimatedImage?: XuiPicture(path: cell["pathFull"]?.string, source: cell.text("path"), version: page.generation, height: cell.height.map { CGFloat($0) })
        case .File?: XuiFileRow(page: page, cell: cell, theme: theme)
        case .About?: about
        case nil:
            Label(String(format: tr("Ô “%@” không có trong tài liệu XUI — không hiển thị được."), cell.name), systemImage: "questionmark.square.dashed").font(.footnote).foregroundColor(.secondary)
        }
    }

    private var index: Int { let v = page.value(cell); return cell.options.first { $0.value == v }?.id ?? -1 }

    private func toggle(_ o: XuiOption) {
        switch XuiRules.toggle(cell, stored, o) {
        case .set(let v): page.set(cell, .array(v))
        case .tooMany(let n): page.note = String(format: tr("Chỉ chọn được tối đa %d mục."), n)
        case .tooFew(let n): page.note = String(format: tr("Phải chọn ít nhất %d mục."), n)
        }
    }

    private func summary(_ value: String) -> some View {
        HStack {
            XuiTitle(cell: cell, theme: theme)
            Spacer(minLength: 12)
            Text(value).lineLimit(1).truncationMode(.middle).foregroundColor(theme.tint("valueColor") ?? .secondary)
        }.contentShape(Rectangle())
    }

    @ViewBuilder private var stepper: some View {
        let v = page.value(cell), n = v?.number ?? XuiRules.range(cell).lowerBound
        let shown = cell.flag("isInteger") ? String(Int(max(-9e15, min(9e15, n.rounded())))) : XuiValue.format(n)
        let up = { page.set(cell, XuiRules.stepped(cell, page.value(cell), up: true)) }, down = { page.set(cell, XuiRules.stepped(cell, page.value(cell), up: false)) }
        HStack {
            XuiTitle(cell: cell, theme: theme)
            Spacer()
            Text(shown).monospacedDigit().foregroundColor(theme.tint("valueColor") ?? .secondary)
            if cell.flag("autoRepeat", true) {
                Stepper(cell.label, onIncrement: up, onDecrement: down).labelsHidden()
            } else {
                HStack(spacing: 4) {
                    Button(action: down) { Image(systemName: "minus").frame(width: 44, height: 44).contentShape(Rectangle()) }.accessibilityLabel(String(format: tr("Giảm %@"), cell.label))
                    Button(action: up) { Image(systemName: "plus").frame(width: 44, height: 44).contentShape(Rectangle()) }.accessibilityLabel(String(format: tr("Tăng %@"), cell.label))
                }.buttonStyle(.borderless).accessibilityValue(shown)
            }
        }.disabled(cell.readonly)
    }

    private var about: some View {
        VStack(spacing: 8) {
            if let p = cell["iconFull"]?.string ?? cell["imagePathFull"]?.string, let i = XuiPictures.image(p) {
                Image(uiImage: i).resizable().scaledToFit().frame(width: 80, height: 80).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text(cell.label).font(.title3.bold()).foregroundColor(theme.tint("tintColor") ?? .primary)
            Text(cell.text("value")).font(.subheadline).foregroundColor(theme.tint("labelColor") ?? .secondary)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 10)
    }
}

/// TitleValue: chỉ hiện giá trị; có `snippet` thì chạm để chạy hàng đợi bộ chọn và lưu kết quả.
private struct XuiValueRow<Content: View>: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    @ViewBuilder let label: () -> Content
    @State private var running = false
    var body: some View {
        let snippet = cell.text("snippet")
        Group {
            if snippet.isEmpty || cell.readonly { label() }
            else {
                Button { running = true } label: { label() }.buttonStyle(.plain)
                    .sheet(isPresented: $running) { SnippetScreen(source: .init(bundle: page.bundle, file: snippet)) { page.set(cell, $0) } }
            }
        }.modifier(XuiClear(page: page, cell: cell))
    }
}

/// Vuốt trái để xoá giá trị đã lưu (TitleValue, File).
private struct XuiClear: ViewModifier {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    func body(content: Content) -> some View {
        content.swipeActions(edge: .trailing) {
            if page.isStored(cell), !cell.readonly { Button(tr("Xóa"), role: .destructive) { page.set(cell, nil) } }
        }
    }
}

private struct XuiLink: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var web: Bool = false
    var body: some View {
        let title = XuiTitle(cell: cell, theme: theme)
        switch XuiRules.target(cell.text("url")) {
        case _ where cell.readonly: title                               // tài liệu: ô chỉ đọc không mở trang con
        case .interface(let f): XuiNav(theme: theme) { XuiPageView(bundle: page.bundle, file: f, theme: theme) } title: { title }
        case .file(let f):
            if let u = cell["urlFull"]?.string.map({ URL(fileURLWithPath: $0) }) ?? XppPackage.file(page.bundle, f) {
                XuiNav(theme: theme) { FileViewer(viewer: OpenWith.viewer(for: u), url: u, expiry: Scheduler.shared.eligibleUntil, verified: Scheduler.shared.eligibleUntil > Date()) } title: { title }
            } else { Button { page.note = String(format: tr("Gói thiếu tệp %@."), f) } label: { title } }
        case .web(let u):
            Button { web = true } label: { HStack { title; Spacer(); Image(systemName: "safari").foregroundColor(theme.tint("disclosureIndicatorColor") ?? .secondary) }.contentShape(Rectangle()) }
                .buttonStyle(.plain).sheet(isPresented: $web) { XuiSafari(url: u).ignoresSafeArea() }
        case .bad: Button { page.note = String(format: tr("Liên kết không hợp lệ: %@"), cell.text("url")) } label: { title }
        }
    }
}

private struct XuiSafari: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}

private struct XuiTags: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    let chosen: [XuiValue]
    let pick: (XuiOption) -> Void
    var body: some View {
        let n = XuiRules.perLine(cell, pad: UIDevice.current.userInterfaceIdiom == .pad)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: n), spacing: 8) {
            ForEach(cell.options) { o in
                let on = chosen.contains(o.value)
                Button { pick(o) } label: {
                    Text(o.title).font(.subheadline).lineLimit(2).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 34).padding(.horizontal, 6)
                        .foregroundColor(on ? theme.tint("tagSelectedTextColor") ?? .white : theme.tint("tagTextColor") ?? .primary)
                        .background(RoundedRectangle(cornerRadius: 8).fill(on ? theme.tint("tagSelectedBackgroundColor", "selectedColor", "tintColor") ?? AppTheme.fill : theme.tint("tagBackgroundColor") ?? Color.secondary.opacity(0.14)))
                }
                .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
            }
        }.padding(.vertical, 4).disabled(cell.readonly)
    }
}

private struct XuiOptionRow: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var open = false
    private var shown: String {
        let v = page.value(cell)
        if cell.kind == .Option { return cell.options.first { $0.value == v }.map { $0.short ?? $0.title } ?? "" }
        let all = (v?.array ?? []).compactMap { x in cell.options.first { $0.value == x }?.title }
        return all.count > 2 ? String(format: tr("%d mục"), all.count) : all.joined(separator: ", ")
    }
    private var label: some View {
        HStack {
            XuiTitle(cell: cell, theme: theme)
            Spacer(minLength: 12)
            Text(shown).lineLimit(1).foregroundColor(theme.tint("valueColor") ?? .secondary)
        }.contentShape(Rectangle())
    }
    var body: some View {
        if cell.readonly { label }
        else if cell.flag("popoverMode") {
            Button { open = true } label: { label }.buttonStyle(.plain)
                .popover(isPresented: $open) {
                    NavStack(branded: false) { XuiOptionList(page: page, cell: cell, theme: theme).toolbar { ToolbarItem(placement: .confirmationAction) { Button(tr("Xong")) { open = false }.barItem() } } }
                        .frame(minWidth: 320, minHeight: 360)
                }
        } else { XuiNav(theme: theme) { XuiOptionList(page: page, cell: cell, theme: theme) } title: { label } }
    }
}

/// Trang chọn của Option / MultipleOption / OrderedOption (OrderedOption: kéo để đổi thứ tự mục đã chọn).
private struct XuiOptionList: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme                                                 // documented: subpages that are not .xui use the cell's theme
    @Environment(\.dismiss) private var dismiss
    private var ordered: Bool { cell.kind == .OrderedOption }
    private var chosen: [XuiValue] { cell.kind == .Option ? page.value(cell).map { [$0] } ?? [] : page.value(cell)?.array ?? [] }

    var body: some View {
        List {
            if ordered {
                Section(tr("Đã chọn")) {
                    let picked = chosen.compactMap { v in cell.options.first { $0.value == v } }
                    ForEach(picked) { row($0) }.onMove { from, to in
                        var v = chosen
                        v.move(fromOffsets: from, toOffset: to)
                        page.set(cell, .array(v))
                    }
                }
                Section {
                    ForEach(cell.options.filter { !chosen.contains($0.value) }) { row($0) }
                } header: { Text(tr("Chưa chọn")) } footer: { footer }
            } else {
                Section { ForEach(cell.options) { row($0) } } footer: { footer }
            }
        }
        .environment(\.editMode, .constant(ordered ? .active : .inactive))
        .modifier(XuiBarTitle(title: cell.label, theme: theme))
        .modifier(XuiChrome(theme: theme)).tint(theme.tint("tintColor"))
    }
    @ViewBuilder private var footer: some View { if !cell.text("footerText").isEmpty { Text(cell.text("footerText")).foregroundColor(theme.tint("footerTextColor")) } }

    private func row(_ o: XuiOption) -> some View {
        Button { pick(o) } label: {
            HStack(spacing: 12) {
                XuiIcon(path: o.icon)
                Text(o.title).foregroundColor(theme.tint("labelColor") ?? .primary)
                Spacer()
                if chosen.contains(o.value) { Image(systemName: "checkmark").foregroundColor(theme.tint("selectedColor", "tintColor") ?? .accentColor) }
            }.contentShape(Rectangle())
        }
        .buttonStyle(.borderless).modifier(XuiPress(theme: theme)).listRowBackground(theme.tint("cellBackgroundColor")).listRowSeparatorTint(theme.tint("separatorColor"))
        .accessibilityAddTraits(chosen.contains(o.value) ? .isSelected : [])
    }
    private func pick(_ o: XuiOption) {
        if cell.kind == .Option { page.set(cell, o.value); dismiss(); return }
        switch XuiRules.toggle(cell, chosen, o) {
        case .set(let v): page.set(cell, .array(v))
        case .tooMany(let n): page.note = String(format: tr("Chỉ chọn được tối đa %d mục."), n)
        case .tooFew(let n): page.note = String(format: tr("Phải chọn ít nhất %d mục."), n)
        }
    }
}

private struct XuiListEditor: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var editing: Int?                                    // -1 = thêm mới
    @State private var before: [String] = []                            // danh sách lúc mở hộp sửa: script có thể đổi trong lúc đó
    @State private var draft = ""
    @StateObject private var check = XuiCheck()
    private var items: [String] { (page.value(cell)?.array ?? []).map(\.text) }
    private func save(_ v: [String]) { page.set(cell, .array(v.map { .string($0) })) }

    var body: some View {
        List {
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { i, s in
                    Button { draft = s; before = items; editing = i } label: { Text(s).foregroundColor(theme.tint("textColor", "labelColor") ?? .primary).frame(maxWidth: .infinity, alignment: .leading) }
                        .modifier(XuiPress(theme: theme))
                }
                .onDelete { at in var v = items; v.remove(atOffsets: at); save(v) }
                .onMove { from, to in var v = items; v.move(fromOffsets: from, toOffset: to); save(v) }
                if items.count < (cell.count("maxCount") ?? .max) {
                    Button { draft = ""; before = items; editing = -1 } label: { Label(tr("Thêm mục"), systemImage: "plus") }
                }
            } footer: { if !cell.text("footerText").isEmpty { Text(cell.text("footerText")).foregroundColor(theme.tint("footerTextColor")) } }
            .listRowBackground(theme.tint("cellBackgroundColor")).listRowSeparatorTint(theme.tint("separatorColor"))
        }
        .disabled(cell.readonly)
        .toolbar { EditButton().foregroundColor(Color(uiColor: theme.barText)) }                 // this page wears the colours of the package
        .modifier(XuiBarTitle(title: cell.label, theme: theme))
        .modifier(XuiChrome(theme: theme)).tint(theme.tint("tintColor"))
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            NavStack(branded: false) {
                Form {
                    Section {
                        TextField(tr("Nội dung"), text: $draft, prompt: xuiPrompt(tr("Nội dung"), theme)).textInputAutocapitalization(.never).mocAutocorrectionDisabled()
                            .foregroundColor(theme.tint("textColor") ?? .primary).tint(theme.tint("caretColor", "tintColor"))
                    } footer: {
                        VStack(alignment: .leading, spacing: 6) {
                            if !cell.text("itemFooterText").isEmpty { Text(cell.text("itemFooterText")) }
                            if let p = check.problem, !draft.isEmpty { Text(p).foregroundColor(theme.tint("dangerColor") ?? .red) }
                            else if check.passed(draft), !cell.text("validationRegex").isEmpty { Label(tr("Hợp lệ"), systemImage: "checkmark.circle").foregroundColor(theme.tint("successColor") ?? AppTheme.good) }
                            if let w = XuiRules.warning(cell) { Text(w).foregroundColor(theme.tint("warningColor") ?? AppTheme.warn) }
                        }
                    }
                }
                .navigationTitle(editing == -1 ? tr("Thêm mục") : tr("Sửa mục")).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy")) { editing = nil }.barItem() }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(tr("Lưu")) {
                            let at = editing
                            editing = nil
                            guard let v = XuiRules.replaced(cell, now: items, before: before, at: at ?? -1, with: draft) else {
                                page.note = tr("Danh sách vừa bị script thay đổi — hãy mở lại mục cần sửa."); return
                            }
                            save(v)
                        }.barItem().disabled(!check.passed(draft))
                    }
                }
                .onAppear { check.run(cell, draft) }
                .onChange(of: TextDocument.Bytes(draft)) { check.run(cell, $0.text) }
            }
        }
    }
}

private struct XuiSlider: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var drag: Double?                                    // đang kéo: chưa ghi kho
    var body: some View {
        let r = XuiRules.range(cell), now = drag ?? page.value(cell)?.number ?? r.lowerBound
        let span = r.lowerBound < r.upperBound ? r : r.lowerBound...(r.lowerBound + 1), shown = min(max(now, r.lowerBound), r.upperBound)
        HStack {
            if theme.tint("thumbColor") != nil {
                XuiTrack(value: shown, range: span, theme: theme, label: cell.label, moved: { drag = XuiRules.snap(cell, min(max($0, r.lowerBound), r.upperBound)).number ?? $0 }, ended: finish)
            } else {
                Slider(value: Binding(get: { shown }, set: { drag = XuiRules.snap(cell, $0).number ?? $0 }), in: span) { if !$0 { finish() } }.tint(theme.tint("tintColor"))
            }
            if cell.flag("showValue") { Text(XuiValue.format(now)).monospacedDigit().frame(minWidth: 44, alignment: .trailing) }
        }.disabled(cell.readonly || r.lowerBound >= r.upperBound)
    }
    private func finish() { if let d = drag { page.set(cell, XuiRules.snap(cell, d)); drag = nil } }
}

/// UIDatePicker: DatePicker của SwiftUI không có bước phút và chế độ khoảng thời gian.
private struct XuiDateRow: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    var body: some View { XuiDatePicker(cell: cell, value: page.value(cell)) { page.set(cell, $0) }.frame(maxWidth: .infinity).disabled(cell.readonly) }
}
private struct XuiDatePicker: UIViewRepresentable {
    let cell: XuiCell
    let value: XuiValue?
    let changed: (XuiValue) -> Void
    final class Coordinator: NSObject {
        var parent: XuiDatePicker
        init(_ p: XuiDatePicker) { parent = p }
        @objc func pick(_ p: UIDatePicker) {
            let interval = XuiRules.mode(parent.cell) == .interval
            parent.changed(interval ? .int(Int(p.countDownDuration)) : XuiRules.stored(parent.cell, p.date))
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> UIDatePicker {
        let p = UIDatePicker()
        switch XuiRules.mode(cell) {
        case .datetime: p.datePickerMode = .dateAndTime
        case .date: p.datePickerMode = .date
        case .time: p.datePickerMode = .time
        case .interval: p.datePickerMode = .countDownTimer
        }
        p.preferredDatePickerStyle = .wheels
        let step = cell.count("minuteInterval") ?? 1                    // UIKit: ước của 60, tối đa 30
        p.minuteInterval = (1...30).contains(step) && 60 % step == 0 ? step : 1
        if XuiRules.mode(cell) != .interval { let r = XuiRules.dateRange(cell); p.minimumDate = r.lowerBound; p.maximumDate = r.upperBound }
        p.addTarget(context.coordinator, action: #selector(Coordinator.pick(_:)), for: .valueChanged)
        return p
    }
    func updateUIView(_ p: UIDatePicker, context: Context) {
        context.coordinator.parent = self
        if XuiRules.mode(cell) == .interval {
            let s = min(max(value?.number ?? 60, 60), 86_340)
            if abs(p.countDownDuration - s) >= 60 { p.countDownDuration = s }
        } else if let d = XuiRules.date(cell, value), abs(d.timeIntervalSince(p.date)) >= 1 { p.date = d }
    }
}

private func xuiKeyboard(_ s: String) -> UIKeyboardType {
    switch s.lowercased() {
    case "alphabet", "asciicapable": return .asciiCapable
    case "numbersandpunctuation": return .numbersAndPunctuation
    case "url": return .URL
    case "numberpad": return .numberPad
    case "phonepad": return .phonePad
    case "namephonepad": return .namePhonePad
    case "emailaddress": return .emailAddress
    case "decimalpad": return .decimalPad
    default: return .default
    }
}

/// Placeholder in `placeholderColor`; system colour when unset.
private func xuiPrompt(_ s: String, _ theme: XuiTheme) -> Text? { theme.tint("placeholderColor").map { Text(s).foregroundColor($0) } }

private struct XuiTextField: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var text = ""
    @FocusState private var focused: Bool
    @State private var base = ""                                        // giá trị lúc bắt đầu gõ: chỉ ghi khi người dùng thật sự sửa
    private var asks: Bool { !cell.text("prompt").isEmpty || !cell.text("message").isEmpty }
    private var stored: String { page.value(cell)?.text ?? "" }

    var body: some View {
        HStack(spacing: 12) {
            XuiTitle(cell: cell, theme: theme)
            if asks {
                Button { xuiAsk(cell, text: stored, fail: { page.note = $0 }, done: save) } label: {
                    Text(stored.isEmpty ? cell.text("placeholder") : cell.flag("isSecure") ? "••••••" : stored).lineLimit(1)
                        .foregroundColor(stored.isEmpty ? theme.tint("placeholderColor") ?? .secondary : theme.tint("textColor") ?? .primary)
                        .frame(maxWidth: .infinity, alignment: xuiAlignment(cell.text("alignment")).frame).contentShape(Rectangle())
                }.buttonStyle(.plain)
            } else {
                field($text).focused($focused).toolbar { ToolbarItemGroup(placement: .keyboard) { if focused { Spacer(); Button(tr("Xong")) { focused = false } } } }        // the number pad has no Return key
                    .multilineTextAlignment(xuiAlignment(cell.text("alignment")).text).foregroundColor(theme.tint("textColor") ?? .primary)
                    .onSubmit(commit)
                if clears { Button { text = ""; commit() } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) }.buttonStyle(.borderless).accessibilityLabel(tr("Xóa")) }
            }
        }
        .disabled(cell.readonly)
        .onAppear { text = stored; base = stored }
        .onChange(of: TextDocument.Bytes(stored)) { v in if !focused || TextDocument.same(text, base) { text = v.text; base = v.text } }
        .onChange(of: focused) { on in if on { base = stored; text = stored; page.editing = commit } else { page.editing = nil; commit() } }
        // Pause while typing: save if valid so scripts started elsewhere see it. Invalid text stays silent until editing ends.
        .task(id: TextDocument.Bytes(text)) {
            guard focused, !asks, !TextDocument.same(text, base), (try? await Task.sleep(nanoseconds: 600_000_000)) != nil, focused else { return }
            let s = text
            page.send(cell, s, quiet: true, saved: { base = s })
        }
        .onDisappear(perform: commit)
    }

    private var clears: Bool {
        guard !text.isEmpty else { return false }
        switch cell.text("clearButtonMode").lowercased() {
        case "always": return true
        case "whileediting": return focused
        case "unlessediting": return !focused
        default: return false
        }
    }
    @ViewBuilder private func field(_ s: Binding<String>) -> some View {
        Group {
            let hint = cell.text("placeholder"), prompt = xuiPrompt(hint, theme)
            if cell.flag("isSecure") { SecureField(hint, text: s, prompt: prompt) } else { TextField(hint, text: s, prompt: prompt) }
        }.tint(theme.tint("caretColor", "tintColor")).keyboardType(xuiKeyboard(cell.text("keyboard"))).textInputAutocapitalization(.never).mocAutocorrectionDisabled()
    }
    /// Không sửa gì -> nhận giá trị mới nhất (script có thể vừa đổi), không ghi ngược giá trị cũ.
    private func commit() {
        guard !asks else { return }
        if TextDocument.same(text, base) { text = stored; base = stored } else { base = text; save(text) }
    }
    private func save(_ s: String) {
        let cell = cell, page = page
        page.send(cell, s, refused: { if TextDocument.same(text, s) { text = stored; base = stored } })
    }
}

private struct XuiTextArea: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var text = ""
    @State private var ready = false
    @State private var base = ""                                        // giá trị lúc mở; script đổi khi chưa sửa gì thì hiện theo giá trị mới
    @StateObject private var check = XuiCheck()
    @FocusState private var typing: Bool
    private var stored: String { page.value(cell)?.text ?? "" }
    private var capital: TextInputAutocapitalization {
        switch cell.text("autoCapitalization").lowercased() {
        case "sentences": return .sentences
        case "words": return .words
        case "allcharacters": return .characters
        default: return .never
        }
    }
    var body: some View {
        TextEditor(text: $text).padding(.horizontal, 8).keyboardType(xuiKeyboard(cell.text("keyboard"))).textInputAutocapitalization(capital)
            .mocAutocorrectionDisabled(cell.text("autoCorrection").lowercased() == "no").foregroundColor(theme.tint("textColor") ?? .primary)
            .tint(theme.tint("caretColor", "tintColor")).modifier(XuiChrome(theme: theme))
            .focused($typing).toolbar { ToolbarItemGroup(placement: .keyboard) { if typing { Spacer(); Button(tr("Xong")) { typing = false } } } }           // Return makes a new line
            .disabled(cell.readonly)
            .safeAreaInset(edge: .bottom) {
                if let p = check.problem { Text(p).font(.footnote).foregroundColor(theme.tint("dangerColor") ?? .red).padding(8) }
                else if let w = XuiRules.warning(cell) { Text(w).font(.footnote).foregroundColor(theme.tint("warningColor") ?? AppTheme.warn).padding(8) }
            }
            .modifier(XuiBarTitle(title: cell.label, theme: theme))
            .onAppear { if !ready { base = stored; text = page.rejected[XuiPage.id(cell)] ?? stored; ready = true; if !TextDocument.same(text, base) { check.run(cell, text) } } }
            .onChange(of: TextDocument.Bytes(text)) { if ready { check.run(cell, $0.text) } }
            .onChange(of: TextDocument.Bytes(stored)) { v in if TextDocument.same(text, base) { text = v.text; base = v.text } }
            .onDisappear(perform: commit)
    }
    /// Rời màn hình: chỉ ghi khi người dùng đã sửa. Giá trị vừa bị nơi khác đổi thì giữ bản người dùng sửa và nói rõ.
    private func commit() {
        guard ready, !cell.readonly, !TextDocument.same(text, base) else { return }
        let cell = cell, page = page, value = text, moved = !TextDocument.same(stored, base)
        base = text
        page.rejected[XuiPage.id(cell)] = nil
        page.send(cell, value, saved: { if moved { page.note = String(format: tr("“%@” vừa bị script đổi; đã lưu bản bạn sửa."), cell.label) } },
                  refused: { page.rejected[XuiPage.id(cell)] = value; page.note = (page.note.map { $0 + "\n" } ?? "") + tr("Chưa lưu. Nội dung vừa gõ vẫn còn: mở lại ô này để sửa.") })
    }
}

/// Ảnh tĩnh/động trong gói hoặc http(s). Bề rộng theo tỉ lệ; chiều cao từ `height`.
private struct XuiPicture: View {
    let path: String?
    let source: String
    let version: Int                                                    // bumped on every reload: a file with the same name may have changed
    let height: CGFloat?
    private struct Key: Equatable { let source: String, version: Int }
    private enum Content { case still(UIImage), moving(Data) }
    @State private var content: Content?
    @State private var failed = false
    @Environment(\.displayScale) private var scale
    var body: some View {
        Group {
            switch content {
            case .still(let i): Image(uiImage: i).resizable().scaledToFit()
            case .moving(let d): XuiAnimated(data: d)
            case nil:
                if failed { Label(String(format: tr("Không mở được %@."), source), systemImage: "photo").font(.footnote).foregroundColor(.secondary) } else { ProgressView() }
            }
        }
        .frame(maxWidth: .infinity).frame(height: height ?? 160)
        .task(id: Key(source: source, version: version)) { await load() }
    }
    private static let web = BoundedHTTP(.default)
    private func load() async {
        let side = max(UIScreen.main.bounds.width, UIScreen.main.bounds.height) * scale
        do {
            let raw: Data
            if let path {
                raw = try await Task.detached { () -> Data in
                    let u = URL(fileURLWithPath: path)
                    guard try u.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? .max <= 32 << 20 else { throw CocoaError(.fileReadTooLarge) }
                    return try Data(contentsOf: u, options: .mappedIfSafe)
                }.value
            } else if case .web(let u) = XuiRules.target(source) {
                let reply = try await Self.web.load(URLRequest(url: u, cachePolicy: version > 1 ? .reloadRevalidatingCacheData : .returnCacheDataElseLoad, timeoutInterval: 20), limit: 32 << 20)
                guard reply.status == 200 else { throw CocoaError(.fileReadUnknown) }
                raw = reply.body
            } else { content = nil; failed = true; return }
            let made = try await Task.detached(priority: .userInitiated) { try XuiPicture.decode(raw, side: side) }.value
            if !Task.isCancelled { content = made; failed = false }
        } catch { if !(error is CancellationError), !Task.isCancelled { content = nil; failed = true } }
    }
    /// Ảnh tĩnh: giải mã thẳng ở cỡ màn hình. Ảnh động: chỉ phát khi mỗi khung vừa phải (≤ 4 triệu điểm), quá thì hiện khung đầu.
    nonisolated private static func decode(_ d: Data, side: CGFloat) throws -> Content {
        guard let s = CGImageSourceCreateWithData(d as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
        let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any]
        let pixels = ((p?[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue ?? 0) * ((p?[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue ?? 0)
        if CGImageSourceGetCount(s) > 1, pixels > 0, pixels <= 4_000_000 { return .moving(d) }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceShouldCacheImmediately: true,
                                        kCGImageSourceThumbnailMaxPixelSize: side]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(s, 0, options as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
        return .still(UIImage(cgImage: cg))
    }
}
private struct XuiAnimated: UIViewRepresentable {
    let data: Data
    func makeUIView(context: Context) -> UIImageView {
        let v = UIImageView()
        v.contentMode = .scaleAspectFit
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal); v.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        show(v)
        return v
    }
    func updateUIView(_ v: UIImageView, context: Context) { if v.tag != data.hashValue { show(v) } }
    static func dismantleUIView(_ v: UIImageView, coordinator: ()) { v.tag = 0 }
    private func show(_ v: UIImageView) {
        v.tag = data.hashValue
        let mark = v.tag
        // Hệ thống giải mã từng khung khi tới lượt (không giữ mọi khung trong bộ nhớ); dừng khi view mất hoặc đổi ảnh.
        CGAnimateImageDataWithBlock(data as CFData, nil) { [weak v] _, image, stop in
            guard let v, v.tag == mark else { stop.pointee = true; return }
            v.image = UIImage(cgImage: image)
        }
    }
}

private struct XuiFileRow: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var picking = false
    var body: some View {
        let path = page.value(cell)?.string ?? ""
        Button { picking = true } label: {
            VStack(alignment: .leading, spacing: 4) {
                if !cell.label.isEmpty { XuiTitle(cell: cell, theme: theme) }
                Text(path.isEmpty ? tr("Chưa chọn") : (path as NSString).lastPathComponent).foregroundColor(theme.tint("labelColor") ?? .secondary).lineLimit(1)
                if !cell.text("footerText").isEmpty { Text(cell.text("footerText")).font(.caption).foregroundColor(theme.tint("valueColor") ?? .secondary) }
            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(cell.readonly).modifier(XuiClear(page: page, cell: cell))
        .sheet(isPresented: $picking) {
            NavStack(branded: false) {
                XuiFilePicker(start: start, otherwise: page.bundle, extensions: (cell["allowedExtensions"]?.array ?? []).compactMap(\.string), wantsFile: cell.flag("isFile", true),
                              pick: { page.set(cell, .string($0.path)); picking = false }, cancel: { picking = false })
            }
        }
    }
    /// initialPath tương đối gói; trống/không có -> thư mục gói.
    private var start: URL {
        let rel = cell.text("initialPath")
        guard !rel.isEmpty, !rel.hasPrefix("/"), !PathBytes.split(rel).contains("..") else { return page.bundle }
        return page.bundle.appendingPathComponent(rel, isDirectory: true)
    }
}

/// Chọn tệp/thư mục trong Documents, mở đầu ở thư mục gói.
struct XuiFilePicker: View {
    @State var start: URL
    var otherwise: URL?                                            // where it begins when `start` is no folder
    var extensions: [String] = []
    var wantsFile = true
    let pick: (URL) -> Void
    let cancel: () -> Void
    private struct Item: Identifiable { let url: URL, dir: Bool; var id: URL { url } }
    @State private var items: [Item]?
    @State private var problem: String?
    @State private var top = true                                  // nothing above it to go to; known with the list
    private var allowed: [String] { extensions.map { $0.hasPrefix(".") ? String($0.dropFirst()) : $0 } }

    var body: some View {
        List {
            if !top { Button { start = start.deletingLastPathComponent() } label: { Label(tr("Thư mục cha"), systemImage: "arrow.turn.left.up") } }
            if let problem { Text(problem).foregroundColor(.red) }
            else if items == nil { ProgressView() }
            else if items?.isEmpty == true { Text(tr("Thư mục trống")).foregroundColor(.secondary) }
            ForEach(items ?? []) { i in
                Button { if i.dir { start = i.url } else { pick(i.url) } } label: { Label(i.url.lastPathComponent, systemImage: i.dir ? "folder.fill" : "doc") }
            }
        }
        .navigationTitle(top ? tr("Tệp của tôi") : start.lastPathComponent).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy"), action: cancel).barItem() }
            ToolbarItem(placement: .confirmationAction) { if !wantsFile { Button(tr("Chọn thư mục này")) { pick(start) }.barItem() } }
        }
        .task(id: start) { await load() }
    }
    private func load() async {
        items = nil; problem = nil
        let start = start, wantsFile = wantsFile, allowed = allowed, otherwise = otherwise, home = Explorer.home
        let (folder, last) = await Task.detached(priority: .userInitiated) { () -> (Bool, Bool) in
            var dir: ObjCBool = false
            return (FileManager.default.fileExists(atPath: start.path, isDirectory: &dir) && dir.boolValue, PathBytes.inside(start.resolvingSymlinksInPath().path, home.resolvingSymlinksInPath().path) == nil)
        }.value
        guard !Task.isCancelled else { return }
        if !folder, let otherwise, otherwise != start { self.start = otherwise; return }
        top = last
        let got = await Task.detached(priority: .userInitiated) { () -> Result<[Item], Error> in
            Result {
                try FileManager.default.contentsOfDirectory(at: start, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey], options: [.skipsHiddenFiles]).compactMap { u -> (Item, String)? in
                    let v = try? u.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey]), name = u.lastPathComponent
                    if v?.isDirectory == true { return (Item(url: u, dir: true), name.lowercased()) }
                    guard wantsFile, v?.isRegularFile == true, allowed.isEmpty || allowed.contains(where: { PathBytes.hasExtension(name, $0) }) else { return nil }
                    return (Item(url: u, dir: false), name.lowercased())
                }.sorted { ($0.0.dir ? 0 : 1, $0.1) < ($1.0.dir ? 0 : 1, $1.1) }.map(\.0)
            }
        }.value
        guard !Task.isCancelled else { return }
        switch got { case .success(let v): items = v; case .failure(let e): problem = e.localizedDescription }
    }
}
#endif
