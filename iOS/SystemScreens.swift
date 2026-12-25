import SwiftUI
import UIKit

/// Installed applications, SpringBoard and device restart (iOS/SystemControl.c), with the reason when iOS refuses.
enum SystemControl {
    struct App: Identifiable, Equatable {
        let id: String, name: String, version: String, type: String, bundle: String, data: String
        let groups: [String: String]
    }
    static func apps() -> [App]? {
        autoreleasepool {
            guard let raw = moc_sys_apps() else { return nil }
            defer { free(raw) }
            return String(cString: raw).split(separator: "\n").compactMap { line in
                let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
                guard f.count == 7, !f[0].isEmpty else { return nil }
                var groups: [String: String] = [:]
                for g in f[6].split(separator: ";") { let p = g.split(separator: "=", maxSplits: 1); if p.count == 2 { groups[String(p[0])] = String(p[1]) } }
                return App(id: f[0], name: f[1].isEmpty ? f[0] : f[1], version: f[2], type: f[3], bundle: f[4], data: f[5], groups: groups)
            }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }
    static func reason(_ code: Int32) -> String {
        code == 0 ? "" : code == 1 ? tr("Phiên bản iOS này không có lệnh đó.") : tr("Hệ thống từ chối. Hãy cài bằng TrollStore để giữ đủ quyền.")
    }
}

/// "Application List": user applications first, search, copy the identifier, open.
struct AppListScreen: View {
    @State private var apps: [SystemControl.App]?
    @State private var failed = false
    @State private var query = ""
    @State private var system = false

    private var shown: [SystemControl.App] {
        (apps ?? []).filter { (system || $0.type == "User") && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) || $0.id.localizedCaseInsensitiveContains(query)) }
    }
    var body: some View {
        let shown = self.shown
        List {
            Toggle(tr("Hiện ứng dụng hệ thống"), isOn: $system)
            if failed { Text(tr("Không đọc được danh sách. Hãy cài bằng TrollStore để giữ đủ quyền.")).foregroundColor(.red) }
            else if apps == nil { ProgressView() }
            else if shown.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
            ForEach(shown) { app in row(app) }
        }
        .listStyle(.plain)
        .searchable(text: $query, prompt: tr("Tìm theo tên hoặc mã ứng dụng"))
        .navigationTitle(tr("Danh sách ứng dụng"))
        .task {
            guard apps == nil else { return }
            let got = await Task.detached(priority: .userInitiated) { SystemControl.apps() }.value
            apps = got ?? []; failed = got == nil
        }
    }
    @MainActor private func row(_ app: SystemControl.App) -> some View {
        Menu {
            Button { copy(app.id) } label: { Label(tr("Sao chép mã ứng dụng"), systemImage: "doc.on.doc") }
            if !app.bundle.isEmpty { Button { copy(app.bundle) } label: { Label(tr("Sao chép đường dẫn ứng dụng"), systemImage: "folder") } }
            if !app.data.isEmpty { Button { copy(app.data) } label: { Label(tr("Sao chép đường dẫn dữ liệu"), systemImage: "externaldrive") } }
            Button { open(app.id) } label: { Label(tr("Mở ứng dụng"), systemImage: "arrow.up.forward.app") }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack { Text(verbatim: app.name).foregroundColor(.primary); Spacer(); Text(verbatim: app.version).font(.footnote).foregroundColor(.secondary) }
                Text(verbatim: app.id).font(.system(size: 13, design: .monospaced)).foregroundColor(AppTheme.brand).lineLimit(1).truncationMode(.middle)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
    }
    @MainActor private func copy(_ text: String) { UIPasteboard.general.string = text; AppNotices.shared.say(tr("Đã sao chép.")) }
    /// The system may take a moment to answer.
    @MainActor private func open(_ id: String) {
        Task {
            let code = await Task.detached(priority: .userInitiated) { moc_sys_open_app(id) }.value
            if code != 0 { AppNotices.shared.fail(SystemControl.reason(code)) }
        }
    }
}

/// Volume buttons start, stop or offer the selected script while the app is open; while a script runs they also stop it above other applications.
@MainActor final class VolumeKeys: ObservableObject {
    static let shared = VolumeKeys()
    enum Action: Int, CaseIterable, Identifiable {
        case menu = 0, toggle = 1, none = 2
        var id: Int { rawValue }
        var title: String { self == .menu ? tr("Mở menu") : self == .toggle ? tr("Chạy hoặc dừng script") : tr("Không làm gì") }
    }
    nonisolated static let enabledKey = "volumeShortcut", pressUp = "clickVolumeUp", pressDown = "clickVolumeDown", holdUp = "holdVolumeUp", holdDown = "holdVolumeDown"
    nonisolated static var enabled: Bool { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
    /// A volume button ends the running script: no other button is needed over the pages of the script (WebStop).
    nonisolated static var canStop: Bool {
        let u = UserDefaults.standard
        guard u.object(forKey: enabledKey) as? Bool ?? true else { return false }
        return [(pressUp, Action.menu), (pressDown, .menu), (holdUp, .none), (holdDown, .none)].contains { (u.object(forKey: $0.0) as? Int ?? $0.1.rawValue) != Action.none.rawValue }
    }
    @Published private(set) var problem = ""
    private var gesture = VolumeGesture()

    nonisolated private static let line = DispatchQueue(label: "vn.moc.volume")          // starting asks another process
    private var follows = false, hidden = false, asking = false

    /// Follows the switch in Settings (default on, as the original) and the app: the buttons only count while it is on the screen or a script runs, and a listener is woken by every touch in every application.
    func apply() {
        if ServiceProcess.on { follows = true; hidden = !ServiceProcess.appShown; listen(); return }          // as long as it is shown the application listens itself, also behind an alert: not both
        if !follows {
            follows = true
            for name in [UIApplication.didEnterBackgroundNotification, UIApplication.willEnterForegroundNotification] {
                NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
                    let hidden = note.name == UIApplication.didEnterBackgroundNotification
                    Task { @MainActor in VolumeKeys.shared.hidden = hidden; VolumeKeys.shared.listen() }
                }
            }
        }
        hidden = AppState.behind
        listen()
    }
    /// A script started or ended.
    func scriptChanged() { if follows, hidden { listen() } }
    private func listen() {
        // One of the two processes listens: the application while it can be seen, else the service.
        let mine = ServiceProcess.on ? hidden : !hidden || AutomationHost.shared.running && !ServiceClient.linked
        let on = mine && Self.enabled
        if !on { gesture = VolumeGesture() }                            // the release of a button that is down now will not be seen
        Self.line.async {
            let code = on ? moc_hid_watch_volume { usage, down in Task { @MainActor in VolumeKeys.shared.changed(Int(usage), down != 0) } } : moc_hid_watch_volume(nil)
            Task { @MainActor in
                let text = code == 0 ? "" : tr("Hệ thống không cho đọc phím âm lượng. Hãy cài bằng TrollStore để giữ đủ quyền.")
                if VolumeKeys.shared.problem != text { VolumeKeys.shared.problem = text }
            }
        }
    }

    private func changed(_ button: Int, _ down: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        if let kind = gesture.change(button, down: down, at: now) { act(button, kind) }
        guard down else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + VolumeGesture.holdTime) {
            if let kind = self.gesture.tick(button, at: ProcessInfo.processInfo.systemUptime) { self.act(button, kind) }
        }
    }

    private func act(_ button: Int, _ kind: VolumeGesture.Kind) {
        // Without a confirmed licence the buttons only change the volume, like every other way to start a script. A script that runs can always be ended: a page of it may cover every other button.
        guard AutomationHost.shared.running || (ServiceProcess.on || AppState.active) && Scheduler.shared.isEligibleNow() else { return }
        if TouchRecorder.shared.on { TouchRecorder.shared.endAndTell(); return }
        let up = button == 0xE9, key = kind == .press ? (up ? Self.pressUp : Self.pressDown) : (up ? Self.holdUp : Self.holdDown)
        let fallback = kind == .press ? Action.menu : Action.none
        switch Action(rawValue: UserDefaults.standard.object(forKey: key) as? Int ?? fallback.rawValue) ?? fallback {
        case .menu: if AutomationHost.shared.running { offerStop() } else { menu() }          // a page of the script may cover the app: the box of the system lies above it
        case .toggle: toggle()
        case .none: break
        }
    }

    private func toggle() {
        let host = AutomationHost.shared
        if host.running { host.requestStop(); return }
        guard let url = host.selectedScriptURL else { AppNotices.shared.fail(tr("Chưa chọn script. Chạm vào một script trong “Script của tôi” để chọn.")); return }
        host.runFile(url) { ok, message in if !ok { AppNotices.shared.fail(message) } }
    }

    /// The menu above another application: drawn by the system.
    private func offerStop() {
        guard !asking else { return }
        asking = true
        let name = AutomationHost.shared.current, held = AutomationHost.shared.paused
        // It blocks until it is answered or the script has ended: not on one of the few threads of Swift tasks.
        DispatchQueue.global(qos: .userInitiated).async {
            let picked = SystemAlert.choose(title: "XtouchPR", message: name, buttons: [held ? tr("Tiếp tục") : tr("Tạm dừng"), tr("Dừng script"), tr("Hủy")], seconds: 15, stop: { !AutomationHost.shared.occupied })
            Task { @MainActor in
                VolumeKeys.shared.asking = false
                guard AutomationHost.shared.running else { return }
                if picked == 1 { AutomationHost.shared.setPaused(!held) } else if picked == 2 { AutomationHost.shared.requestStop() }
            }
        }
    }

    private func offerStart() {
        guard !asking else { return }
        asking = true
        let name = AutomationHost.shared.selectedScriptURL?.lastPathComponent, first = name == nil ? [] : [tr("Chạy script")]
        DispatchQueue.global(qos: .userInitiated).async {
            let picked = SystemAlert.choose(title: "XtouchPR", message: name ?? tr("Chưa chọn script"), buttons: first + [tr("Ghi thao tác"), tr("Hủy")], seconds: 15, stop: { AutomationHost.shared.occupied })
            Task { @MainActor in
                VolumeKeys.shared.asking = false
                guard !AutomationHost.shared.running, picked > 0 else { return }
                if picked == 1, name != nil { VolumeKeys.shared.toggle() } else if picked == first.count + 1, let why = TouchRecorder.shared.begin() { AppNotices.shared.fail(why) }
            }
        }
    }
    private func menu() {
        if ServiceProcess.on { offerStart(); return }
        guard let top = topViewController(), !(top is UIAlertController) else { return }
        let host = AutomationHost.shared, name = host.selectedScriptURL?.lastPathComponent ?? tr("Chưa chọn script")
        let box = UIAlertController(title: "XtouchPR", message: name, preferredStyle: .alert)
        if host.running || host.selectedScriptURL != nil { box.addAction(UIAlertAction(title: host.running ? tr("Dừng script") : tr("Chạy script"), style: .default) { _ in self.toggle() }) }
        if !host.running { box.addAction(UIAlertAction(title: tr("Ghi thao tác"), style: .default) { _ in if let why = TouchRecorder.shared.begin() { AppNotices.shared.fail(why) } }) }
        box.addAction(UIAlertAction(title: tr("Hủy"), style: .cancel))
        top.present(box, animated: true)
    }
}

/// "Shortcut Config".
struct ShortcutScreen: View {
    @ObservedObject private var keys = VolumeKeys.shared
    @AppStorage(VolumeKeys.enabledKey) private var enabled = true
    @AppStorage(VolumeKeys.pressUp) private var pressUp = VolumeKeys.Action.menu.rawValue
    @AppStorage(VolumeKeys.pressDown) private var pressDown = VolumeKeys.Action.menu.rawValue
    @AppStorage(VolumeKeys.holdUp) private var holdUp = VolumeKeys.Action.none.rawValue
    @AppStorage(VolumeKeys.holdDown) private var holdDown = VolumeKeys.Action.none.rawValue

    var body: some View {
        List {
            Section {
                Toggle(isOn: $enabled) { MoreRow(title: tr("Bật phím tắt"), symbol: "switch.2") }.frame(minHeight: 48)
                if !keys.problem.isEmpty { Text(keys.problem).font(.footnote).foregroundColor(.red) }
            } footer: { Text(tr("Phím âm lượng chạy, dừng hoặc mở menu của script đã chọn ở mọi ứng dụng, kể cả khi đã đóng XtouchPR.")) }
            Section(tr("Phím âm lượng")) {
                choice(tr("Nhấn “Âm lượng +”"), $pressUp)
                choice(tr("Nhấn “Âm lượng −”"), $pressDown)
                choice(tr("Nhấn giữ “Âm lượng +”"), $holdUp)
                choice(tr("Nhấn giữ “Âm lượng −”"), $holdDown)
            }
            .disabled(!enabled)
        }
        .listStyle(.grouped)
        .navigationTitle(tr("Phím tắt"))
        .onChange(of: enabled) { _ in keys.apply() }
    }
    private func choice(_ title: String, _ value: Binding<Int>) -> some View {
        HStack {                                                        // the menu style hides the title of a picker on iOS 15
            Text(title)
            Spacer()
            Picker(title, selection: value) { ForEach(VolumeKeys.Action.allCases) { Text($0.title).tag($0.rawValue) } }.pickerStyle(.menu).labelsHidden()
        }
        .frame(minHeight: 44)
    }
}
