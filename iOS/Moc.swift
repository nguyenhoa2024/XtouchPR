import SwiftUI
import Security

struct Credentials: Codable {
    let device: String
    var key: String

    static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "MocLicense",
         kSecAttrAccount as String: "installation"]
    }

    static func load() throws -> Credentials {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &value)
        if status == errSecItemNotFound {
            let fresh = Credentials(device: UUID().uuidString, key: "")
            try fresh.save()
            return fresh
        }
        guard status == errSecSuccess, let data = value as? Data else { throw VaultError.failed }
        return try JSONDecoder().decode(Self.self, from: data)
    }

    func save() throws {
        let data = try JSONEncoder().encode(self)
        let attrs = [kSecValueData as String: data]
        var status = SecItemUpdate(Self.query as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            var q = Self.query
            q[kSecValueData as String] = data
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(q as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw VaultError.failed }
    }
}

enum VaultError: Error { case failed }

/// Bản khôi phục mã giấy phép sau khi gỡ gắn (R12-02/03): CHỈ trong Keychain máy này (cùng service MocLicense — được
/// clear.keychain bảo vệ), KHÔNG nằm trong Documents/Tệp/Web Control. Người dùng tự sao chép/điền/xoá khi cần.
enum RecoveryKey {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "MocLicense",
         kSecAttrAccount as String: "unbound-recovery"]
    }

    static func save(_ key: String) throws {
        let data = Data(key.utf8)
        var status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var q = query
            q[kSecValueData as String] = data
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(q as CFDictionary, nil)
        }
        guard status == errSecSuccess, load() == key else { throw VaultError.failed }   // đọc lại xác nhận
    }

    static func load() -> String? {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty else { return nil }
        return key
    }

    /// false = Keychain từ chối: mã vẫn còn được lưu.
    static func delete() -> Bool {
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

/// Where LicenseMemory lives: the Keychain of this device, next to the key it belongs to.
enum LicenseVault {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "MocLicense", kSecAttrAccount as String: "verified"]
    }
    static func load() -> LicenseMemory? {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data else { return nil }
        return try? JSONDecoder().decode(LicenseMemory.self, from: data)
    }
    /// Not kept = the next launch asks the server again.
    static func save(_ m: LicenseMemory) {
        guard let data = try? JSONEncoder().encode(m) else { return }
        guard SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary) == errSecItemNotFound else { return }
        var q = query
        q[kSecValueData as String] = data
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }
    static func forget() { SecItemDelete(query as CFDictionary) }
}

extension Credentials {
    /// Máy chủ đã gỡ gắn: chuyển mã sang bản khôi phục rồi xoá khỏi credential chính; từng bước có thể bị Keychain từ chối.
    func retire() -> LicensePolicy.UnbindStorage {
        guard (try? RecoveryKey.save(key)) != nil else { return LicensePolicy.unbindStorage(recoverySaved: false) }
        var empty = self
        empty.key = ""
        return LicensePolicy.unbindStorage(recoverySaved: true, cleared: (try? empty.save()) != nil)
    }
}

/// Started by `Launch` (iOS/RespringWatch.swift).
struct MocApp: App {
    // Đăng ký handler BGTaskScheduler PHẢI trước khi app xong khởi chạy -> làm trong init.
    // Tự bỏ qua an toàn nếu Info.plist chưa khai định danh (không crash).
    init() {
        _ = InstalledCopy.current                                                                    // the file as it is now
        HomeAccess.take = { moc_fs_take($0, AppScope.documents.path) == 1 }
        CrashMarkers.install(); BackgroundScheduler.shared.register()
        AppTheme.install()
        TextDocument.didSave = { DraftStore.shared.saved($0, as: $1) }
        DraftStore.notify = { text in Task { @MainActor in AppNotices.shared.fail(text) } }
        ServiceClient.shared.begin()
        Startup.shared.begin(rest: [
            { _ = InputHost.marker },
            { CompatSystem.allowOwnNotifications() },                                            // app.pop_banner of a script never meets the question of iOS
            { _ = DraftStore.shared.holds(AppScope.documents) },                                 // đọc danh mục bản nháp trước khi có màn hình nào cần
            { _ = mocSignedEntitlement("application-identifier"); moc_auto_warm() },              // the first script starts as fast as the later ones
            { if let why = RespringWatch.apply() { AutomationHost.shared.appendLog("⚠︎ " + tr("Tự vào Home sau respring") + ": " + why) } },
            {
                let home = AppScope.documents, old = AppScope.container
                if home != old, AppScope.hasFiles(old) { Task { @MainActor in AppNotices.shared.homeMoved(from: old, to: home) } }
            },
            { TempSweep.run(AppScope.documents) },                                               // halves of files from a process that ended while it wrote
        ])
    }
    var body: some Scene {
        WindowGroup {
            LicenseView()
                .overlay(alignment: .bottom) { NoticeStack(notices: AppNotices.shared) }
                .modifier(UpdatedAlert())
                // "Mở bằng XtouchPR" từ app khác: iOS chép tệp vào Documents/Inbox -> chuyển ra Documents (tên không trùng).
                .onOpenURL { url in AppNotices.shared.receive(url) }
        }
    }
}

private final class LicenseRequestDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// What iOS shows while the application starts (UILaunchScreen in project.yml), kept for the moment until the licence on this device has been read.
private struct LaunchCover: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            Image("LaunchLogo").accessibilityHidden(true)
        }
    }
}

/// App events (zip, rename, run…). iPad: a sidebar section; iPhone: inside the "More" tab.
private struct JournalScreen: View {
    @Binding var query: String
    @EnvironmentObject private var journal: Journal
    @State private var clearHistory = false

    var body: some View {
        List {
            Label(journal.running ? tr("Đang xử lý") : tr("Sẵn sàng"), systemImage: "clock")
            let matches = DocumentTools.history(journal.lines, matching: query)
            if matches.isEmpty {
                Text(query.isEmpty ? tr("Chưa có") : tr("Không có kết quả")).foregroundStyle(.secondary)
            }
            ForEach(matches.indices, id: \.self) { Text(matches[$0]) }
            let export = JournalExport.text(journal.lines)
            if !export.isEmpty {
                ShareTextButton(item: export) {
                    Label(tr("Chia sẻ nhật ký"), systemImage: "square.and.arrow.up")
                }
            }
            Button(tr("Xóa nhật ký"), role: .destructive) { clearHistory = true }
                .disabled(journal.lines.isEmpty)
                .confirmationDialog(tr("Xóa toàn bộ nhật ký?"), isPresented: $clearHistory, titleVisibility: .visible) {
                    Button(tr("Xóa"), role: .destructive) { journal.lines = []; query = "" }
                    Button(tr("Hủy"), role: .cancel) {}
                }
        }.navigationTitle(tr("Nhật ký"))
        .searchable(text: $query, prompt: tr("Tìm trong nhật ký"))
    }
}

struct LicenseView: View {
    #if targetEnvironment(simulator)
    let server = "http://127.0.0.1:8080"
    #else
    let server = (Bundle.main.object(forInfoDictionaryKey: "MocServerURL") as? String ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    #endif
    // Không cấu hình máy chủ license (MocServerURL rỗng) => mở khóa, dùng được ngay
    // không cần mã (như yêu cầu). KHÔNG dùng domain giả/placeholder làm sentinel.
    private var serverConfigured: Bool {
        !server.isEmpty
    }
    @State private var logQuery = ""
    @State private var explorerID = UUID()
    @State private var input = ""
    @State private var message = tr("Nhập mã để kích hoạt.")
    @State private var activationError = ""      // mã MỚI không dùng được trong khi giấy phép cũ vẫn chạy
    @State private var recoveryError = ""
    @State private var busy = false
    @State private var session = LicenseSession()
    private var awaitingNetwork: Bool { session.awaitingNetwork }
    private var active: Bool { session.active }
    private var expiry: Date { session.expiry }
    @State private var memory: LicenseMemory?      // last answer of the server
    @State private var opened = false              // `open` has looked at it
    @State private var asking = false              // quiet question on its way
    @State private var turn = LicenseTurn()        // raised by everything the user starts: a quiet answer that arrives later is dropped
    @State private var checkTick = 0   // tăng MỖI lần submit() hoàn tất, để reconcile chắc chắn kích hoạt
    @State private var confirmUnbind = false
    @State private var recoveryKey: String?
    @State private var phone: [String: String] = [:]
    @State private var confirmForget = false

    // Kept, not observed: an entry in the journal or an opened file must not build the whole application again.
    @State private var journal = Journal()
    @State private var detail = DetailRouter()
    @State private var section = AppSection.files
    @AppStorage("theme") private var theme = 0

    var body: some View {
        ZStack {                                     // not Group: its modifiers would start again with every change of the branch
            if active { shell.onAppear { Startup.shared.screenShown() } }
            else if serverConfigured && !opened { LaunchCover() }
            else { NavStack { licensePage }.onAppear { Startup.shared.screenShown() } }
        }
        .environmentObject(journal)
        .environmentObject(detail)
        .accentColor(AppTheme.brand)                 // not `tint`: switches stay green
        .preferredColorScheme(theme == 0 ? nil : (theme == 1 ? .light : .dark))
        .onAppear { AppTheme.wear(theme) }
        .onChange(of: theme) { AppTheme.wear($0) }
        .task {
            #if os(iOS)
            Startup.shared.later { MocIdle.apply() }
            Startup.shared.later { NetServices.shared.attach() }      // chạy/dừng theo máy chủ Web Control
            Startup.shared.later { VolumeKeys.shared.apply() }
            Startup.shared.later { if UserDefaults.standard.bool(forKey: "showTouchPose") { _ = moc_hid_show_pose(1) } }   // show_user_touch_pose
            #endif
            WebActivation.perform = { key, done in Task { @MainActor in done(await activateFromWeb(key)) } }
            if serverConfigured { await open() } else { openUnlocked() }
        }
        .task(id: opened) {                          // after `open`: only the licence page shows it
            guard opened || !serverConfigured, let kept = await Task.detached(operation: { RecoveryKey.load() }).value else { return }
            recoveryKey = kept
        }
        .task(id: active) {                          // an app that stays open for days: the only repeated look, however the licence became active
            while active, serverConfigured, !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 3_600_000_000_000) } catch { return }
                await refresh()
            }
        }
        .task(id: expiry) {
            let deadline = expiry
            guard deadline != .distantPast, deadline != .distantFuture else { return }
            while deadline > Date() {
                let seconds = max(0, min(86400, deadline.timeIntervalSinceNow))
                do { try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
                catch { return }
            }
            guard !Task.isCancelled, expiry == deadline, active else { return }
            session = LicenseSession()
            Scheduler.shared.eligibleUntil = .distantPast   // hết hạn -> chặn cả chạy nền
            message = tr("Giấy phép hết hạn.")
            // Perhaps prolonged meanwhile. Not awaited here: clearing the session has just changed `expiry`, the id of this very task, and a request made inside it would be cancelled with it.
            if serverConfigured { Task { await submit(false) } }
        }
        .onScenePhase { p in
            if p == .active {
                #if os(iOS)
                MocIdle.apply()          // tuỳ chọn "Giữ màn hình sáng" (no_idle) khi trở lại foreground
                #endif
                if serverConfigured {
                    reconcileScheduler()
                    if opened { Task { await refresh() } }
                } else {
                    openUnlocked()
                    reconcileScheduler()
                }
            } else {
                reconcileScheduler()   // leaving the screen: the timer stops, or the app stays awake for it
                // Vào nền khi đã xác minh: nhờ hệ thống đánh thức chạy lịch (nếu người dùng bật + đã cấu hình).
                if active && !awaitingNetwork { BackgroundScheduler.shared.scheduleIfNeeded() }
            }
        }
        // Chạy lịch CHỈ khi đã xác minh xong và đang foreground — cùng điều kiện cổng của UI
        // (active && !busy && !awaitingNetwork). Tránh chạy script trước khi xác minh xong hoặc khi mất mạng.
        .onChange(of: active) { now in
            if now { Startup.shared.later { moc_root_begin() } }                                    // a script that comes first starts it itself
            reconcileScheduler()
        }
        .onChange(of: awaitingNetwork) { _ in reconcileScheduler() }
        #if os(iOS)
        .onReceive(NotificationCenter.default.publisher(for: ServiceClient.settled)) { _ in reconcileScheduler() }      // no service after all: the schedule is this process's work
        #endif
        // Tín hiệu hoàn tất rõ ràng: đổi giá trị SAU MỖI lần submit xong, kể cả khi SwiftUI gộp
        // busy true->false (observer busy có thể không chạy). Reconcile ở đây đọc phase HIỆN THỜI.
        .onChange(of: checkTick) { _ in
            reconcileScheduler()
            #if os(iOS)
            ServiceClient.shared.send(["op": "licence"])        // the service reads what was just confirmed again, also when the date itself did not change
            #endif
            guard active && !awaitingNetwork else { return }
            Startup.shared.later {
                guard Scheduler.shared.isEligibleNow() else { return }       // refused meanwhile
                ServiceClient.order { there in if !there { WebControlServer.shared.restoreIfNeeded(); WebConsoleApi.startupIfNeeded() } }        // the service does both by itself
            }
        }
    }

    /// The application itself.
    @MainActor private var shell: some View {
        AdaptiveShell(selection: $section) {
            FilesTab(router: detail, listID: explorerID) {
                Explorer(goHome: { explorerID = UUID() }, directory: Explorer.scripts, expiry: expiry,
                         verified: active && !busy && !awaitingNetwork, awaitingNetwork: awaitingNetwork)
            } document: { item in
                FileViewer(viewer: item.viewer.flatMap(OpenWith.Viewer.init(rawValue:)) ?? OpenWith.viewer(for: item.url),
                           url: item.url, expiry: expiry, verified: active && !busy && !awaitingNetwork)
            }.modifier(ShellTab(section: .files))
            if DeviceClass.isPad {
                NavStack { studio }.modifier(ShellTab(section: .studio))
                NavStack { JournalScreen(query: $logQuery) }.modifier(ShellTab(section: .journal))
                NavStack { RemoteControl() }.modifier(ShellTab(section: .remote))
                NavStack { AutomationPanel() }.modifier(ShellTab(section: .automation))
                NavStack { SchedulerPanel() }.modifier(ShellTab(section: .schedule))
            }
            NavStack { MoreScreen(studio: { AnyView(studio) }, journal: { AnyView(JournalScreen(query: $logQuery)) }, license: { AnyView(licensePage) }) }.modifier(ShellTab(section: .settings))
        }
        .disabled(awaitingNetwork || busy)
        .safeAreaInset(edge: .top) {
            if awaitingNetwork {
                VStack {
                    Text(message)
                    Button(tr("Kiểm tra lại")) { Task { await submit(false) } }
                        .disabled(busy)
                }.padding().background(.regularMaterial)
            }
        }
    }

    private var studio: some View { Studio(expiry: expiry, verified: active && !busy && !awaitingNetwork) }

    /// "License & Device": also the first screen while the app is not activated.
    private var licensePage: some View {
        List {
            if serverConfigured { newLicense }
            Section(tr("Giấy phép hiện tại")) {
                valueRow(tr("Trạng thái")) { Text(active ? tr("Đã kích hoạt") : tr("Chưa kích hoạt")).foregroundColor(active ? AppTheme.chosen : .secondary) }
                if active && serverConfigured { valueRow(tr("Hết hạn"), value: expiry.formatted(date: .numeric, time: .shortened)) }
                Text(message).font(.subheadline).foregroundColor(.secondary)
                if serverConfigured { Button(tr("Kiểm tra lại")) { Task { await submit(false) } } }
                if active && serverConfigured && !awaitingNetwork { Button(tr("Gỡ gắn thiết bị này"), role: .destructive) { confirmUnbind = true } }
            }
            if let rk = recoveryKey { recovery(rk) }
            Section {
                valueRow(tr("Phiên bản"), value: AppDetails.version())
                valueRow(tr("Phiên bản iOS"), value: [UIDevice.current.systemVersion, phone["build"].map { "(\($0))" }].compactMap { $0 }.joined(separator: " "))
                valueRow(tr("Kiểu máy"), value: [phone["marketingName"], DeviceModel.identifier].compactMap { $0 }.joined(separator: " · "))
                valueRow(tr("Tên máy"), value: UIDevice.current.name)
                fact(tr("Số sê-ri"), "serial"); fact(tr("Địa chỉ MAC"), "wifiMac"); fact("UDID", "udid"); fact("ECID", "ecid")
            } header: { Text(tr("Thiết bị")) } footer: {
                if serverConfigured { Text(tr("Khi kích hoạt và kiểm tra giấy phép, ứng dụng gửi thông tin máy này (các dòng trên, MAC Bluetooth, số hiệu và màn hình) tới máy chủ giấy phép.")) }
            }
        }
        .listStyle(.grouped)
        .disabled(busy)
        .overlay { if busy { ProgressView().padding(20).background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: 12)) } }
        .navigationTitle(tr("Giấy phép & thiết bị"))
        .task { _ = await phoneFacts() }
        .confirmationDialog(tr("Gỡ gắn thiết bị này?"), isPresented: $confirmUnbind, titleVisibility: .visible) {
            Button(tr("Gỡ gắn"), role: .destructive) { Task { await unbind() } }
            Button(tr("Hủy"), role: .cancel) {}
        } message: { Text(tr("Trả lượt gắn của mã giấy phép cho thiết bị khác. Ứng dụng sẽ khoá tới khi kích hoạt lại; mã được giữ trong Keychain của máy này để bạn sao chép khi cần.")) }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if serverConfigured { Button(tr("Kích hoạt")) { Task { await submit(true) } }.barItem().disabled(input.isEmpty || busy) }
            }
        }
    }

    @ViewBuilder private func fact(_ title: String, _ key: String) -> some View {
        if let value = phone[key] {
            valueRow(title) { Text(value).font(.system(.footnote, design: .monospaced)).foregroundColor(.secondary).multilineTextAlignment(.trailing).textSelection(.enabled) }
        }
    }
    /// Asked once per start.
    @MainActor private func phoneFacts() async -> [String: String] {
        if phone.isEmpty {
            let name = UIDevice.current.name, size = UIScreen.main.nativeBounds.size, screen = "\(Int(size.width))×\(Int(size.height))"
            phone = await Task.detached { PhoneFacts.collect(name: name, model: DeviceModel.identifier, screen: screen, ask: WebControlServer.answer) }.value
        }
        return phone
    }

    private var newLicense: some View {
        Section {
            TextField("XTPR-XXXX-XXXX-XXXX-XXXX", text: $input)
                .font(.system(.body, design: .monospaced)).multilineTextAlignment(.center)
                .textInputAutocapitalization(.never).mocAutocorrectionDisabled()
                .submitLabel(.done).onSubmit { if !input.isEmpty { Task { await submit(true) } } }
                .frame(minHeight: 44).accessibilityLabel(tr("Mã giấy phép"))
            #if os(iOS)
            // Tự điền từ bộ nhớ tạm (bản gốc: autofill trường license). Chỉ đọc khi người dùng bấm.
            Button(tr("Dán mã từ bộ nhớ tạm")) {
                if let key = UIPasteboard.general.string.flatMap(LicensePolicy.pastedKey) { input = key; activationError = "" }
                else { activationError = tr("Bộ nhớ tạm không chứa mã giấy phép hợp lệ.") }
            }
            Button(tr("Quét mã QR")) {
                mocScanCode { got in
                    switch got {
                    case .success(let text): if let key = LicensePolicy.pastedKey(text) { input = key; activationError = "" } else { activationError = tr("Mã QR không chứa mã giấy phép hợp lệ.") }
                    case .failure(let e): if !e.message.isEmpty { activationError = e.message }
                    }
                }
            }
            #endif
            if !activationError.isEmpty { Text(activationError).foregroundColor(.red) }
        } header: { Text(tr("Giấy phép mới")) } footer: {
            Text(tr("Nhập mã rồi bấm “Kích hoạt” để gắn giấy phép với thiết bị này. Mã không có chữ I, O và số 0, 1; chữ thường và dấu cách được tự sửa."))
        }
    }

    private func recovery(_ rk: String) -> some View {
        Section {
            valueRow(tr("Mã"), value: LicensePolicy.maskedKey(rk))
            if serverConfigured { Button(tr("Điền vào ô kích hoạt")) { input = rk } }
            #if os(iOS)
            Button(tr("Sao chép mã")) {
                // Chỉ trên máy này (không đồng bộ Universal Clipboard), tự hết hạn sau 2 phút.
                UIPasteboard.general.setItems([["public.utf8-plain-text": rk]],
                                              options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                message = tr("Đã sao chép mã (tự xoá khỏi bộ nhớ tạm sau 2 phút).")
            }
            #endif
            Button(tr("Xoá bản lưu"), role: .destructive) { confirmForget = true }
                .confirmationDialog(tr("Xoá bản lưu mã giấy phép?"), isPresented: $confirmForget, titleVisibility: .visible) {
                    Button(tr("Xóa"), role: .destructive) { forgetRecovery() }
                    Button(tr("Hủy"), role: .cancel) {}
                }
            if !recoveryError.isEmpty { Text(recoveryError).foregroundColor(.red) }
        } header: { Text(tr("Mã đã gỡ gắn")) } footer: {
            Text(tr("Chỉ lưu trong Keychain của máy này — không nằm trong Tệp hay Web Control."))
        }
    }

    private func forgetRecovery() {
        recoveryError = ""
        Task {
            if await Task.detached(operation: { RecoveryKey.delete() }).value { recoveryKey = nil }
            else { recoveryError = tr("Keychain không cho xoá — mã vẫn còn được lưu trên máy này.") }
        }
    }

    // Scheduler runs only when verified, in the background only if the user wants that. Web Control follows its own rule (ServeStep, tests/netcore).
    @MainActor private func reconcileScheduler() {
        let may = active && !busy && !awaitingNetwork, behind = may && ScenePhaseNow.value != .active && Scheduler.shared.staysAwake
        if may && ScenePhaseNow.value == .active || behind { Scheduler.shared.start() } else { Scheduler.shared.stop() }
        #if os(iOS)
        if behind, ServiceClient.phase == .alone { BackgroundKeeper.shared.begin(.schedule) } else { BackgroundKeeper.shared.end(.schedule) }
        let phase = ScenePhaseNow.value, now: ServeStep.Phase = phase == .active ? .active : phase == .background ? .background : .inactive
        switch ServeStep.next(now, licensed: active, checking: busy, offline: awaitingNetwork) {
        case .resume: WebControlServer.shared.resume()
        case .keep: break
        case .suspend: WebControlServer.shared.suspend()
        case .stop: WebControlServer.shared.stop()
        }
        #endif
    }

    @MainActor private func openUnlocked() {
        session = .unlocked
        Scheduler.shared.eligibleUntil = .distantFuture   // không server -> luôn hợp lệ (gồm chạy nền)
        message = tr("Dùng không cần mã trên thiết bị này.")
    }

    /// Gỡ gắn thiết bị (như "Unbind License" của bản gốc): gọi POST /deactivate CÓ SẴN của License Server
    /// (license-server/dist/routes/apiV1.js — không đổi server). CHỈ khi server trả valid/ok mới xoá mã trong Keychain
    /// (giữ id thiết bị) và khoá app; lỗi mạng/máy chủ -> giữ nguyên trạng thái. Số lượt gỡ còn lại: server chưa cung cấp.
    /// Server đã nhận thì phiên trên máy KẾT THÚC NGAY, dù Keychain có dọn được hay không (dọn lỗi thì báo riêng).
    @MainActor func unbind() async {
        guard !busy, active else { return }
        busy = true
        turn.begin()
        Scheduler.shared.stop()
        var unbound = false
        defer {
            if unbound {
                AutomationHost.shared.requestStop()
                session = LicenseSession()
                Scheduler.shared.eligibleUntil = .distantPast
            }
            busy = false
            checkTick &+= 1
        }
        do {
            #if !targetEnvironment(simulator)
            guard server == "https://xtouchpr.purysever.com/api/v1/license" else {
                message = tr("Chưa cấu hình máy chủ."); return
            }
            #endif
            guard let url = URL(string: server + "/deactivate"), let host = url.host, !host.isEmpty else {
                message = tr("Chưa cấu hình máy chủ."); return
            }
            let credentials = try await Task.detached { try Credentials.load() }.value
            guard !credentials.key.isEmpty else { message = tr("Nhập mã để kích hoạt."); return }
            var request = URLRequest(url: url, timeoutInterval: 12)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(credentials)
            let (data, response) = try await URLSession.shared.data(for: request, delegate: LicenseRequestDelegate())
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard LicensePolicy.unbindAccepted(status: status, body: data) else {
                let reason = (status == 200 || status == 400)
                    ? (try? JSONDecoder().decode(LicenseReply.self, from: data))?.reason : nil
                message = reason.map { tr("Không gỡ gắn được: ") + tr(LicenseVerifier.message(for: $0)) }
                    ?? tr("Không gỡ gắn được: máy chủ không phản hồi hợp lệ.")
                return
            }
            unbound = true
            memory = nil
            await Task.detached { LicenseVault.forget() }.value
            // Bản gốc lưu thông tin ra tệp ("License info saved to"); ở đây giữ mã trong Keychain riêng (không lộ qua
            // Tệp/Web Control — R12-02) và CHỈ xoá khỏi credential chính khi bản khôi phục đã lưu chắc (R12-03).
            switch await Task.detached(operation: { credentials.retire() }).value {
            case .movedToRecovery:
                recoveryKey = credentials.key
                message = tr("Đã gỡ gắn thiết bị này. Mã giấy phép được giữ trong Keychain — xem mục \"Mã đã gỡ gắn\".")
            case .keptInMain:
                message = tr("Đã gỡ gắn trên máy chủ nhưng không lưu được bản sao riêng — mã vẫn được giữ trong Keychain của ứng dụng.")
            case .notCleared:
                recoveryKey = credentials.key
                message = tr("Đã gỡ gắn thiết bị này, nhưng Keychain không cho xoá bản mã cũ của ứng dụng. Mã cũng có ở mục \"Mã đã gỡ gắn\".")
            }
        } catch is VaultError {
            message = tr("Không truy cập được Keychain.")
        } catch {
            message = tr("Không gỡ gắn được: máy chủ không phản hồi hợp lệ.")
        }
    }

    /// Launch: with a remembered licence everything is usable at once, no network needed.
    @MainActor private func open() async {
        let found = await Task.detached { () -> (LicenseMemory?, LicenseSession?) in
            guard let m = LicenseVault.load(), let c = try? Credentials.load() else { return (nil, nil) }
            return (m, m.session(device: c.device, key: c.key, now: Date()))
        }.value
        opened = true
        guard let known = found.1 else { await submit(false); return }
        memory = found.0
        session = known
        Scheduler.shared.eligibleUntil = known.expiry
        message = tr("Có hiệu lực đến ") + known.expiry.formatted()
        checkTick &+= 1
        await refresh()
    }
    /// Once a day, unseen: nothing is locked meanwhile, no connection changes nothing.
    @MainActor private func refresh() async {
        guard active else { if !busy { await submit(false) }; return }
        guard !busy, !asking, memory?.due(now: Date(), app: AppDetails.version()) ?? true else { return }
        asking = true
        await submit(false, quiet: true)
        asking = false
    }

    /// quiet: the daily question behind an open licence.
    /// POST /bind_code of Web Control (iOS/WebActivation.swift): the key as if it were typed here and "Kích hoạt" pressed. The field on this page stays as it is.
    @MainActor private func activateFromWeb(_ key: String) async -> WebActivation.Outcome {
        guard serverConfigured else { return .init(message: tr("Chưa cấu hình máy chủ.")) }
        guard !busy else { return .init(message: tr("Không thể xác minh với máy chủ.")) }
        await submit(true, key: key)
        let ok = active && activationError.isEmpty && memory?.key == LicensePolicy.normalized(key)
        return .init(ok: ok, message: ok || activationError.isEmpty ? message : activationError, expires: !ok ? -1 : expiry == .distantFuture ? 0 : expiry.timeIntervalSince1970)
    }

    /// key: from Web Control instead of the field.
    @MainActor func submit(_ activate: Bool, quiet: Bool = false, key: String? = nil) async {
        guard serverConfigured else { openUnlocked(); return }        // không có máy chủ để hỏi: không bao giờ khoá phiên đang mở
        guard !busy else { return }
        if !quiet { busy = true; turn.begin(); activationError = "" }
        let mine = turn.number
        var late: Bool { quiet && !turn.accepts(mine) }
        // Đang có giấy phép hợp lệ mà thử mã khác: mã mới hỏng thì báo ở ô kích hoạt, trạng thái giấy phép đang dùng không đổi.
        var withdrawn = tr(LicenseVerifier.message(for: nil))                        // what a quiet question that ends the licence says
        func refuse(_ why: String) {
            if quiet { withdrawn = why; return }
            if activate && active && expiry > Date() { activationError = why + " " + tr("Giấy phép đang dùng được giữ nguyên.") } else { message = why }
        }
        // MỌI lần xác minh (thủ công "Kiểm tra lại"/"Kích hoạt" lẫn khi vào foreground) đều dừng lịch
        // trong lúc xác minh; checkTick ở defer sẽ reconcile lại sau khi xong.
        if !quiet { Scheduler.shared.stop() }
        var outcome = quiet ? LicenseSession.Outcome.unreachable : .refused
        defer {
            if !late {
                let next = session.after(outcome, activating: activate, now: Date())
                if quiet && !next.active { message = withdrawn }
                session = next
                // Cổng chạy nền: chỉ hợp lệ khi đã xác minh chắc (không awaitingNetwork) và license còn hạn.
                Scheduler.shared.eligibleUntil = next.usable ? next.expiry : .distantPast
                if !quiet { busy = false }
                checkTick &+= 1   // báo "đã xác minh xong" để reconcile scheduler dù SwiftUI gộp busy
            }
        }
        do {
            #if !targetEnvironment(simulator)
            guard server == "https://xtouchpr.purysever.com/api/v1/license" else {
                refuse(tr("Chưa cấu hình máy chủ.")); return
            }
            #endif
            guard let url = URL(string: server + (activate ? "/activate" : "/check")),
                  let host = url.host, !host.isEmpty else {
                refuse(tr("Chưa cấu hình máy chủ.")); return
            }
            let entered = LicensePolicy.normalized(key ?? input)
            let credentials = try await Task.detached { () -> Credentials in
                var c = try Credentials.load()
                if activate { c.key = entered }
                return c
            }.value
            guard !credentials.key.isEmpty else { refuse(tr("Nhập mã để kích hoạt.")); return }
            var request = URLRequest(url: url, timeoutInterval: 12)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let system = UIDevice.current.systemVersion, facts = await phoneFacts(), version = AppDetails.version()
            request.httpBody = try JSONEncoder().encode(LicenseQuestion(device: credentials.device, key: credentials.key, appVersion: version, osVersion: system, info: facts))
            let (data, response) = try await URLSession.shared.data(for: request, delegate: LicenseRequestDelegate())
            guard !late else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if (500...599).contains(status) { throw LicenseServiceError.unavailable }
            guard status == 200 || status == 400 else { throw URLError(.badServerResponse) }
            let result = try JSONDecoder().decode(LicenseReply.self, from: data)
            guard status == 200, result.valid, result.reason == nil || result.reason == "ok" else {
                let malformed = activate && ["invalid", "not_found"].contains(result.reason ?? "") && !LicensePolicy.looksIssued(entered)
                if LicensePolicy.withdrawn(status: status, valid: result.valid, reason: result.reason) {
                    if !activate { outcome = .refused; memory = nil; await Task.detached { LicenseVault.forget() }.value; guard !late else { return } }
                } else if !activate && active { outcome = .unreachable }
                refuse(malformed ? tr("Mã gõ chưa đúng. Mã có dạng XTPR-XXXX-XXXX-XXXX-XXXX, không có chữ I, O và số 0, 1.") : tr(LicenseVerifier.message(for: result.reason)))
                return
            }
            var keys: LicenseVerifier.Keys = [:]
            if result.signature != nil, let kid = result.kid {
                keys = await LicenseKeys.shared.lookup(kid, base: url.deletingLastPathComponent())
            }
            guard let until = LicenseVerifier.expiry(result, device: credentials.device,
                                                     keys: keys, now: Date().timeIntervalSince1970) else {
                refuse(tr(LicenseVerifier.message(for: nil)))
                return
            }
            if activate {
                // Kích hoạt lại bằng đúng mã đã gỡ gắn -> bản khôi phục không còn cần (Keychain không cho xoá thì mục đó ở lại để người dùng xoá tay).
                let used = recoveryKey == credentials.key
                let forgotten = try await Task.detached { () -> Bool in try credentials.save(); return used && RecoveryKey.delete() }.value
                if key == nil { input = "" }
                if forgotten { recoveryKey = nil }
            }
            guard !late else { return }                            // the keys of the server were asked for meanwhile
            let end = Date(timeIntervalSince1970: until)
            let known = LicenseMemory(device: credentials.device, key: credentials.key, expiry: end, checked: Date(), app: version)
            memory = known
            await Task.detached { LicenseVault.save(known) }.value
            guard !late else { return }
            message = tr("Có hiệu lực đến ") + end.formatted()
            outcome = .verified(end)
        } catch is VaultError {
            refuse(tr("Không truy cập được Keychain."))
        } catch {
            if LicensePolicy.preserveView(after: error, activating: activate, active: active, expiry: expiry, now: Date()) {
                outcome = .unreachable
                if !quiet { message = tr("Không có kết nối. Giấy phép đã xác nhận vẫn dùng được đến ") + expiry.formatted() }
            } else { refuse(tr("Không thể xác minh với máy chủ.")) }
        }
    }
}
