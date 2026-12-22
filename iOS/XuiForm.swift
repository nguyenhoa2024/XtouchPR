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

    func show(bundle: URL, file: String) {
        let root = AnyView(XuiScreen(bundle: bundle, file: file) { [weak self] in self?.dismiss() }.id(UUID()))
        if let host, host.presentingViewController != nil, !host.isBeingDismissed { host.rootView = root; return }
        guard let top = topViewController(), top.viewIfLoaded?.window != nil, !top.isBeingDismissed else {
            AutomationHost.shared.appendLog("⛔︎ xui.show: " + tr("Ứng dụng chưa sẵn sàng để mở giao diện")); return
        }
        let vc = UIHostingController(rootView: root)
        vc.modalPresentationStyle = UIDevice.current.userInterfaceIdiom == .pad ? .formSheet : .pageSheet
        host = vc
        top.present(vc, animated: true)
    }
    func dismiss() { host?.dismiss(animated: true); host = nil }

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
    guard let op, let arg, let bundle else { return }
    let what = String(cString: op), text = String(cString: arg), path = String(cString: bundle)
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
                case .success(let d): self.document = d; self.failure = nil; self.values = read; self.locals = [:]      // chỉ số ô có thể đã đổi chủ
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
        switch XuiRules.action(c) {
        case .reload: NotificationCenter.default.post(name: .xuiReload, object: nil)
        case .null: set(c, nil)
        case .open(let s):
            guard let u = URL(string: s) else { note = tr("URL không hợp lệ (cần http/https)."); return }
            UIApplication.shared.open(u) { ok in if !ok { self.note = String(format: tr("Không mở được %@."), s) } }
        case .script(let s): launch(s)
        case .scan:
            DispatchQueue.global(qos: .userInitiated).async {
                var out = [CChar](repeating: 0, count: 8192), err = [CChar](repeating: 0, count: 256)
                let ok = moc_host_code_scanner(1, &out, out.count, &err, err.count) == 0
                let text = String(cString: ok ? out : err)
                DispatchQueue.main.async { if ok { self.set(c, .string(text)) } else { self.note = text } }
            }
        case .mail(let m): XuiMail.compose(m, bundle: bundle) { self.note = $0 }
        case .command: note = tr("iOS không cho ứng dụng chạy lệnh hệ thống (RunCommand).")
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
            if url == nil, let rel = PathBytes.inside(path, Explorer.home.path) { url = WebApiCompat.selectedScript(rel, root: Explorer.home) }
        }
        guard let url else { note = String(format: tr("Không thấy script %@."), path); return }
        AutomationHost.shared.runFile(url, bundle: inside ? bundle : nil) { ok, message in if !ok { self.note = message } }
    }
}

private enum XuiMail {
    private final class Delegate: NSObject, MFMailComposeViewControllerDelegate {
        func mailComposeController(_ c: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) { c.dismiss(animated: true) }
    }
    private static let delegate = Delegate()

    static func compose(_ m: XuiRules.Mail, bundle: URL, fail: (String) -> Void) {
        guard MFMailComposeViewController.canSendMail(), let top = topViewController() else { fail(tr("Máy chưa cài tài khoản thư.")); return }
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = delegate
        vc.setSubject(m.subject); vc.setToRecipients(m.to); vc.setCcRecipients(m.cc); vc.setBccRecipients(m.bcc)
        for a in m.attachments {
            guard let url = XppPackage.file(bundle, a) ?? PathBytes.inside(a, Explorer.home.path).flatMap({ WebApiCompat.selectedScript($0, root: Explorer.home) }),
                  let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { fail(String(format: tr("Không đọc được tệp đính kèm %@."), a)); return }
            vc.addAttachmentData(data, mimeType: "application/octet-stream", fileName: url.lastPathComponent)
        }
        top.present(vc, animated: true)
    }
}

// MARK: - khung trang

extension XuiTheme {
    func tint(_ keys: String...) -> Color? { color(keys).map { Color(.sRGB, red: $0.r, green: $0.g, blue: $0.b, opacity: $0.a) } }
}

/// Màn hình gốc (có thanh điều hướng + nút Đóng).
struct XuiScreen: View {
    let bundle: URL
    let file: String
    let close: () -> Void
    var body: some View {
        NavStack {
            XuiPageView(bundle: bundle, file: file)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng"), action: close) } }
        }
    }
}

struct XuiPageView: View {
    let inherited: XuiTheme
    @StateObject private var page: XuiPage

    init(bundle: URL, file: String, theme: XuiTheme = XuiTheme()) {
        inherited = theme
        _page = StateObject(wrappedValue: XuiPage(bundle: bundle, file: file))
    }
    private var theme: XuiTheme { page.document.map { inherited.merged($0.theme) } ?? inherited }

    var body: some View {
        content
            .navigationTitle(page.document?.title ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // `if` phải nằm TRONG ToolbarItem: điều kiện ở mức toolbar chỉ có từ iOS 16.
                ToolbarItem(placement: .principal) { Text(page.document?.title ?? "").font(.headline).foregroundColor(theme.tint("navigationTitleColor")) }
            }
            .modifier(XuiChrome(theme: theme))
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

/// Nền trang và thanh điều hướng (iOS 16 mới cho đổi bằng SwiftUI; iOS 15 giữ màu hệ thống).
private struct XuiChrome: ViewModifier {
    let theme: XuiTheme
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content
                .scrollContentBackground(theme.tint("backgroundColor") == nil && theme.backgroundImage == nil ? .automatic : .hidden)
                .background { background }
                .toolbarBackground(theme.tint("navigationBarColor") ?? .clear, for: .navigationBar)
                .toolbarBackground(theme.tint("navigationBarColor") == nil ? .automatic : .visible, for: .navigationBar)
        } else { content }
    }
    @ViewBuilder private var background: some View {
        if let p = theme.backgroundImage, let i = UIImage(contentsOfFile: p) { Image(uiImage: i).resizable().scaledToFill().ignoresSafeArea() }
        else if let c = theme.tint("backgroundColor") { c.ignoresSafeArea() }
    }
}

// MARK: - các ô

private struct XuiIcon: View {
    let path: String?
    var body: some View {
        if let path, let i = UIImage(contentsOfFile: path) {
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
            Toggle(isOn: Binding(get: { XuiRules.isOn(cell, page.value(cell)) }, set: { page.set(cell, XuiRules.switched(cell, on: $0)) })) { XuiTitle(cell: cell, theme: theme) }
                .tint(theme.tint("onTintColor", "tintColor")).disabled(cell.readonly)
        case .Button?:
            let a = xuiAlignment(cell.text("alignment"))
            Button { page.perform(cell) } label: {
                HStack(spacing: 12) { XuiIcon(path: cell.icon); Text(cell.label).multilineTextAlignment(a.text) }.frame(maxWidth: .infinity, alignment: a.frame)
            }
            .foregroundColor(theme.tint("labelColor", "tintColor") ?? .accentColor).disabled(cell.readonly)
        case .TextField?: XuiTextField(page: page, cell: cell, theme: theme)
        case .Radio?: XuiTags(page: page, cell: cell, theme: theme, chosen: page.value(cell).map { [$0] } ?? []) { page.set(cell, $0.value) }
        case .Checkbox?: XuiTags(page: page, cell: cell, theme: theme, chosen: stored, pick: toggle)
        case .Segment?:
            Picker(cell.label, selection: Binding(get: { index }, set: { i in if let o = cell.options.first(where: { $0.id == i }) { page.set(cell, o.value) } })) {
                ForEach(cell.options) { Text($0.title).tag($0.id) }
            }.pickerStyle(.segmented).labelsHidden().disabled(cell.readonly)
        case .Option?, .MultipleOption?, .OrderedOption?: XuiOptionRow(page: page, cell: cell, theme: theme)
        case .EditableList?:
            NavigationLink { XuiListEditor(page: page, cell: cell) } label: { summary(String(stored.count)) }
        case .Slider?: XuiSlider(page: page, cell: cell, theme: theme)
        case .Stepper?: stepper
        case .DateTime?: XuiDateRow(page: page, cell: cell)
        case .TitleValue?: XuiValueRow(page: page, cell: cell) { summary(page.value(cell)?.text ?? "") }
        case .StaticText?:
            let a = xuiAlignment(cell.text("alignment"))
            let text = Text(cell.label).multilineTextAlignment(a.text).foregroundColor(theme.tint("labelColor") ?? .secondary).frame(maxWidth: .infinity, alignment: a.frame)
            if cell.flag("selectable") { text.textSelection(.enabled) } else { text }
        case .Textarea?:
            NavigationLink { XuiTextArea(page: page, cell: cell, theme: theme) } label: { summary(page.value(cell)?.text ?? "") }
        case .Image?, .AnimatedImage?: XuiPicture(path: cell["pathFull"]?.string, source: cell.text("path"), height: cell.height.map { CGFloat($0) })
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
                HStack(spacing: 18) { Button(action: down) { Image(systemName: "minus") }; Button(action: up) { Image(systemName: "plus") } }.buttonStyle(.borderless).padding(.leading, 8)
            }
        }.disabled(cell.readonly)
    }

    private var about: some View {
        VStack(spacing: 8) {
            if let p = cell["iconFull"]?.string ?? cell["imagePathFull"]?.string, let i = UIImage(contentsOfFile: p) {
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
        case .interface(let f): NavigationLink { XuiPageView(bundle: page.bundle, file: f, theme: theme) } label: { title }
        case .file(let f):
            if let u = XppPackage.file(page.bundle, f) {
                NavigationLink { FileViewer(viewer: OpenWith.defaultViewer(u), url: u, expiry: Scheduler.shared.eligibleUntil, verified: Scheduler.shared.eligibleUntil > Date()) } label: { title }
            } else { Button { page.note = String(format: tr("Gói thiếu tệp %@."), f) } label: { title } }
        case .web(let u):
            Button { web = true } label: { HStack { title; Spacer(); Image(systemName: "safari").foregroundColor(.secondary) }.contentShape(Rectangle()) }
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
                        .background(RoundedRectangle(cornerRadius: 8).fill(on ? theme.tint("tagSelectedBackgroundColor", "tintColor") ?? .accentColor : theme.tint("tagBackgroundColor") ?? Color.secondary.opacity(0.14)))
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
                    NavStack { XuiOptionList(page: page, cell: cell).toolbar { ToolbarItem(placement: .confirmationAction) { Button(tr("Xong")) { open = false } } } }
                        .frame(minWidth: 320, minHeight: 360)
                }
        } else { NavigationLink { XuiOptionList(page: page, cell: cell) } label: { label } }
    }
}

/// Trang chọn của Option / MultipleOption / OrderedOption (OrderedOption: kéo để đổi thứ tự mục đã chọn).
private struct XuiOptionList: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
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
        .navigationTitle(cell.label).navigationBarTitleDisplayMode(.inline)
    }
    @ViewBuilder private var footer: some View { if !cell.text("footerText").isEmpty { Text(cell.text("footerText")) } }

    private func row(_ o: XuiOption) -> some View {
        Button { pick(o) } label: {
            HStack(spacing: 12) {
                XuiIcon(path: o.icon)
                Text(o.title).foregroundColor(.primary)
                Spacer()
                if chosen.contains(o.value) { Image(systemName: "checkmark").foregroundColor(.accentColor) }
            }.contentShape(Rectangle())
        }.buttonStyle(.borderless)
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
    @State private var editing: Int?                                    // -1 = thêm mới
    @State private var before: [String] = []                            // danh sách lúc mở hộp sửa: script có thể đổi trong lúc đó
    @State private var draft = ""
    private var items: [String] { (page.value(cell)?.array ?? []).map(\.text) }
    private func save(_ v: [String]) { page.set(cell, .array(v.map { .string($0) })) }

    var body: some View {
        List {
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { i, s in
                    Button { draft = s; before = items; editing = i } label: { Text(s).foregroundColor(.primary).frame(maxWidth: .infinity, alignment: .leading) }
                }
                .onDelete { at in var v = items; v.remove(atOffsets: at); save(v) }
                .onMove { from, to in var v = items; v.move(fromOffsets: from, toOffset: to); save(v) }
                if items.count < (cell.count("maxCount") ?? .max) {
                    Button { draft = ""; before = items; editing = -1 } label: { Label(tr("Thêm mục"), systemImage: "plus") }
                }
            } footer: { if !cell.text("footerText").isEmpty { Text(cell.text("footerText")) } }
        }
        .disabled(cell.readonly)
        .toolbar { EditButton() }
        .navigationTitle(cell.label).navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            NavStack {
                Form {
                    Section { TextField(tr("Nội dung"), text: $draft).textInputAutocapitalization(.never).mocAutocorrectionDisabled() } footer: {
                        VStack(alignment: .leading, spacing: 6) {
                            if !cell.text("itemFooterText").isEmpty { Text(cell.text("itemFooterText")) }
                            if let p = XuiRules.problem(cell, draft), !draft.isEmpty { Text(p).foregroundColor(.red) }
                        }
                    }
                }
                .navigationTitle(editing == -1 ? tr("Thêm mục") : tr("Sửa mục")).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy")) { editing = nil } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(tr("Lưu")) {
                            let at = editing
                            editing = nil
                            guard let v = XuiRules.replaced(cell, now: items, before: before, at: at ?? -1, with: draft) else {
                                page.note = tr("Danh sách vừa bị script thay đổi — hãy mở lại mục cần sửa."); return
                            }
                            save(v)
                        }.disabled(XuiRules.problem(cell, draft) != nil)
                    }
                }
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
        HStack {
            Slider(value: Binding(get: { min(max(now, r.lowerBound), r.upperBound) }, set: { drag = XuiRules.snap(cell, $0).number ?? $0 }),
                   in: r.lowerBound < r.upperBound ? r : r.lowerBound...(r.lowerBound + 1)) { moving in
                if !moving, let d = drag { page.set(cell, XuiRules.snap(cell, d)); drag = nil }
            }.tint(theme.tint("tintColor"))
            if cell.flag("showValue") { Text(XuiValue.format(now)).monospacedDigit().frame(minWidth: 44, alignment: .trailing) }
        }.disabled(cell.readonly || r.lowerBound >= r.upperBound)
    }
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

private struct XuiTextField: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var text = ""
    @State private var asking = false
    @State private var draft = ""
    @FocusState private var focused: Bool
    @State private var base = ""                                        // giá trị lúc bắt đầu gõ: chỉ ghi khi người dùng thật sự sửa
    private var asks: Bool { !cell.text("prompt").isEmpty || !cell.text("message").isEmpty }
    private var stored: String { page.value(cell)?.text ?? "" }

    var body: some View {
        HStack(spacing: 12) {
            XuiTitle(cell: cell, theme: theme)
            if asks {
                Button { draft = stored; asking = true } label: {
                    Text(stored.isEmpty ? cell.text("placeholder") : cell.flag("isSecure") ? "••••••" : stored).lineLimit(1)
                        .foregroundColor(stored.isEmpty ? theme.tint("placeholderColor") ?? .secondary : theme.tint("textColor") ?? .primary)
                        .frame(maxWidth: .infinity, alignment: xuiAlignment(cell.text("alignment")).frame).contentShape(Rectangle())
                }.buttonStyle(.plain)
            } else {
                field($text).focused($focused).multilineTextAlignment(xuiAlignment(cell.text("alignment")).text).foregroundColor(theme.tint("textColor") ?? .primary)
                    .onSubmit(commit)
                if clears { Button { text = ""; commit() } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) }.buttonStyle(.borderless).accessibilityLabel(tr("Xóa")) }
            }
        }
        .disabled(cell.readonly)
        .onAppear { text = stored; base = stored }
        .onChange(of: stored) { v in if !focused || text == base { text = v; base = v } }
        .onChange(of: focused) { on in if on { base = stored; text = stored } else { commit() } }
        .onDisappear(perform: commit)
        .alert(cell.text("prompt"), isPresented: $asking) {
            field($draft)
            Button(cell["okTitle"]?.string ?? tr("Lưu")) { save(draft) }
            Button(cell["cancelTitle"]?.string ?? tr("Hủy"), role: .cancel) {}
        } message: { Text(cell.text("message")) }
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
            if cell.flag("isSecure") { SecureField(cell.text("placeholder"), text: s) } else { TextField(cell.text("placeholder"), text: s) }
        }.keyboardType(xuiKeyboard(cell.text("keyboard"))).textInputAutocapitalization(.never).mocAutocorrectionDisabled()
    }
    /// Không sửa gì -> nhận giá trị mới nhất (script có thể vừa đổi), không ghi ngược giá trị cũ.
    private func commit() {
        guard !asks else { return }
        if text == base { text = stored; base = stored } else { base = text; save(text) }
    }
    private func save(_ s: String) {
        if let p = XuiRules.problem(cell, s) { page.note = p; text = stored; return }
        page.set(cell, .string(s))
    }
}

private struct XuiTextArea: View {
    @ObservedObject var page: XuiPage
    let cell: XuiCell
    let theme: XuiTheme
    @State private var text = ""
    @State private var ready = false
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
            .disabled(cell.readonly)
            .safeAreaInset(edge: .bottom) { if let p = XuiRules.problem(cell, text) { Text(p).font(.footnote).foregroundColor(.red).padding(8) } }
            .navigationTitle(cell.label).navigationBarTitleDisplayMode(.inline)
            .onAppear { if !ready { text = page.value(cell)?.text ?? ""; ready = true } }
            .onDisappear {
                guard ready, text != page.value(cell)?.text ?? "" else { return }
                if let p = XuiRules.problem(cell, text) { page.note = p } else { page.set(cell, .string(text)) }
            }
    }
}

/// Ảnh tĩnh/động trong gói hoặc http(s). Bề rộng theo tỉ lệ; chiều cao từ `height`.
private struct XuiPicture: View {
    let path: String?
    let source: String
    let height: CGFloat?
    @State private var data: Data?
    @State private var failed = false
    var body: some View {
        Group {
            if let data { XuiAnimated(data: data) }
            else if failed { Label(String(format: tr("Không mở được %@."), source), systemImage: "photo").font(.footnote).foregroundColor(.secondary) }
            else { ProgressView() }
        }
        .frame(maxWidth: .infinity).frame(height: height ?? 160)
        .task(id: source) { await load() }
    }
    private func load() async {
        do {
            if let path {
                data = try await Task.detached { () -> Data in
                    let d = try Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
                    guard d.count <= 32 << 20 else { throw CocoaError(.fileReadTooLarge) }
                    return d
                }.value
            } else if case .web(let u) = XuiRules.target(source) {
                let (d, r) = try await URLSession.shared.data(for: URLRequest(url: u, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 20))
                guard (r as? HTTPURLResponse)?.statusCode == 200, d.count <= 32 << 20 else { throw CocoaError(.fileReadUnknown) }
                data = d
            } else { failed = true }
        } catch { if !(error is CancellationError) { failed = true } }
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
    private func show(_ v: UIImageView) {
        v.tag = data.hashValue
        let mark = v.tag
        guard let s = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(s) > 1 else { v.image = UIImage(data: data); return }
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
                Text(path.isEmpty ? tr("Chưa chọn") : (path as NSString).lastPathComponent).foregroundColor(theme.tint("valueColor") ?? .secondary).lineLimit(1)
                if !cell.text("footerText").isEmpty { Text(cell.text("footerText")).font(.caption).foregroundColor(.secondary) }
            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(cell.readonly).modifier(XuiClear(page: page, cell: cell))
        .sheet(isPresented: $picking) {
            NavStack {
                XuiFilePicker(start: start, extensions: (cell["allowedExtensions"]?.array ?? []).compactMap(\.string), wantsFile: cell.flag("isFile", true),
                              pick: { page.set(cell, .string($0.path)); picking = false }, cancel: { picking = false })
            }
        }
    }
    /// initialPath tương đối gói; trống/không có -> thư mục gói.
    private var start: URL {
        let rel = cell.text("initialPath")
        guard !rel.isEmpty, !rel.hasPrefix("/"), !PathBytes.split(rel).contains("..") else { return page.bundle }
        let u = page.bundle.appendingPathComponent(rel, isDirectory: true)
        var dir: ObjCBool = false
        return FileManager.default.fileExists(atPath: u.path, isDirectory: &dir) && dir.boolValue ? u : page.bundle
    }
}

/// Chọn tệp/thư mục trong Documents, mở đầu ở thư mục gói.
struct XuiFilePicker: View {
    @State var start: URL
    var extensions: [String] = []
    var wantsFile = true
    let pick: (URL) -> Void
    let cancel: () -> Void
    @State private var items: [(url: URL, dir: Bool)] = []
    private var allowed: [String] { extensions.map { $0.hasPrefix(".") ? String($0.dropFirst()) : $0 } }
    private var top: Bool { PathBytes.inside(start.resolvingSymlinksInPath().path, Explorer.home.resolvingSymlinksInPath().path) == nil }

    var body: some View {
        List {
            if !top { Button { start = start.deletingLastPathComponent() } label: { Label(tr("Thư mục cha"), systemImage: "arrow.turn.left.up") } }
            ForEach(items, id: \.url) { i in
                Button { if i.dir { start = i.url } else { pick(i.url) } } label: { Label(i.url.lastPathComponent, systemImage: i.dir ? "folder.fill" : "doc") }
            }
        }
        .navigationTitle(top ? tr("Tệp của tôi") : start.lastPathComponent).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy"), action: cancel) }
            ToolbarItem(placement: .confirmationAction) { if !wantsFile { Button(tr("Chọn thư mục này")) { pick(start) } } }
        }
        .onAppear(perform: load).onChange(of: start) { _ in load() }
    }
    private func load() {
        let found = (try? FileManager.default.contentsOfDirectory(at: start, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey], options: [.skipsHiddenFiles])) ?? []
        items = found.compactMap { u in
            let v = try? u.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey])
            if v?.isDirectory == true { return (u, true) }
            guard wantsFile, v?.isRegularFile == true, allowed.isEmpty || allowed.contains(where: { PathBytes.hasExtension(u.lastPathComponent, $0) }) else { return nil }
            return (u, false)
        }.sorted { ($0.dir ? 0 : 1, $0.url.lastPathComponent.lowercased()) < ($1.dir ? 0 : 1, $1.url.lastPathComponent.lowercased()) }
    }
}
#endif
