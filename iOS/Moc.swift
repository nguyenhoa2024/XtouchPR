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

extension Credentials {
    /// Máy chủ đã gỡ gắn: chuyển mã sang bản khôi phục rồi xoá khỏi credential chính; từng bước có thể bị Keychain từ chối.
    func retire() -> LicensePolicy.UnbindStorage {
        guard (try? RecoveryKey.save(key)) != nil else { return LicensePolicy.unbindStorage(recoverySaved: false) }
        var empty = self
        empty.key = ""
        return LicensePolicy.unbindStorage(recoverySaved: true, cleared: (try? empty.save()) != nil)
    }
}

@main
struct MocApp: App {
    // Đăng ký handler BGTaskScheduler PHẢI trước khi app xong khởi chạy -> làm trong init.
    // Tự bỏ qua an toàn nếu Info.plist chưa khai định danh (không crash).
    init() {
        CrashMarkers.install(); BackgroundScheduler.shared.register()
        TextDocument.didSave = { DraftStore.shared.saved($0, as: $1) }
        DraftStore.shared.onTrouble = { text in Task { @MainActor in AppNotices.shared.fail(text) } }
        Task.detached(priority: .utility) {
            let home = AppScope.documents, old = AppScope.container
            if home != old, AppScope.hasFiles(old) { await AppNotices.shared.homeMoved(from: old, to: home) }
        }
        Task.detached(priority: .utility) { _ = DraftStore.shared.holds(AppScope.documents) }        // đọc danh mục bản nháp trước khi có màn hình nào cần
    }
    var body: some Scene {
        WindowGroup {
            LicenseView()
                .overlay(alignment: .bottom) { NoticeStack(notices: AppNotices.shared) }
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
    @State private var clearHistory = false
    @State private var explorerID = UUID()
    @State private var input = ""
    @State private var showKey = false
    @State private var message = tr("Nhập mã để kích hoạt.")
    @State private var activationError = ""      // mã MỚI không dùng được trong khi giấy phép cũ vẫn chạy
    @State private var recoveryError = ""
    @State private var busy = false
    @State private var session = LicenseSession()
    private var awaitingNetwork: Bool { session.awaitingNetwork }
    private var active: Bool { session.active }
    private var expiry: Date { session.expiry }
    @State private var checkTick = 0   // tăng MỖI lần submit() hoàn tất, để reconcile chắc chắn kích hoạt
    @State private var confirmUnbind = false
    @State private var recoveryKey: String?
    @State private var confirmForget = false
    @Environment(\.scenePhase) private var phase

    @StateObject private var journal = Journal()
    @StateObject private var detail = DetailRouter()
    @State private var section = AppSection.files
    @AppStorage("theme") private var theme = 0

    var body: some View {
        Group {
            if active {
                AdaptiveShell(selection: $section) {
                    FilesTab(router: detail, listID: explorerID) {
                        Explorer(goHome: { explorerID = UUID() }, directory: Explorer.home, expiry: expiry,
                                 verified: active && !busy && !awaitingNetwork, awaitingNetwork: awaitingNetwork)
                    } document: { item in
                        FileViewer(viewer: item.viewer.flatMap(OpenWith.Viewer.init(rawValue:)) ?? OpenWith.viewer(for: item.url),
                                   url: item.url, expiry: expiry, verified: active && !busy && !awaitingNetwork)
                    }.modifier(ShellTab(section: .files))
                    NavStack {
                        Studio(expiry: expiry, verified: active && !busy && !awaitingNetwork)
                    }.modifier(ShellTab(section: .studio))
                    if DeviceClass.isPad { NavStack { journalScreen }.modifier(ShellTab(section: .journal)) }
                    if DeviceClass.isPad { NavStack { RemoteControl() }.modifier(ShellTab(section: .remote)) }
                    NavStack { AutomationPanel() }.modifier(ShellTab(section: .automation))
                    if DeviceClass.isPad { NavStack { SchedulerPanel() }.modifier(ShellTab(section: .schedule)) }
                    settings.modifier(ShellTab(section: .settings))
                    if !DeviceClass.isPad { NavStack { moreScreen }.modifier(ShellTab(section: .more)) }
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
            } else { settings }
        }
        .environmentObject(journal)
        .environmentObject(detail)
        .preferredColorScheme(theme == 0 ? nil : (theme == 1 ? .light : .dark))
        .task {
            #if os(iOS)
            MocIdle.apply()
            NetServices.shared.attach()      // chạy/dừng theo máy chủ Web Control
            if UserDefaults.standard.bool(forKey: "showTouchPose") { _ = moc_hid_show_pose(1) }   // show_user_touch_pose
            #endif
            if !serverConfigured { openUnlocked() }
            recoveryKey = await Task.detached { RecoveryKey.load() }.value
            if serverConfigured { await submit(false) }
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
        }
        .onChange(of: phase) { p in
            if p == .active {
                #if os(iOS)
                MocIdle.apply()          // tuỳ chọn "Giữ màn hình sáng" (no_idle) khi trở lại foreground
                #endif
                if serverConfigured {
                    // Chưa xác minh xong thì KHÔNG chạy lịch: dừng ngay. KHÔNG reconcile trong Task
                    // (self.phase bị chụp cũ sau await -> có thể đã vào nền). submit lật busy true->false,
                    // nên observer onChange(of: busy) sẽ reconcile với phase HIỆN THỜI.
                    Scheduler.shared.stop()
                    Task { await submit(false) }
                } else {
                    openUnlocked()
                    reconcileScheduler()
                }
            } else {
                reconcileScheduler()   // rời foreground -> dừng Timer foreground
                // Vào nền khi đã xác minh: nhờ hệ thống đánh thức chạy lịch (nếu người dùng bật + đã cấu hình).
                if active && !awaitingNetwork { BackgroundScheduler.shared.scheduleIfNeeded() }
            }
        }
        // Chạy lịch CHỈ khi đã xác minh xong và đang foreground — cùng điều kiện cổng của UI
        // (active && !busy && !awaitingNetwork). Tránh chạy script trước khi xác minh xong hoặc khi mất mạng.
        .onChange(of: active) { _ in reconcileScheduler() }
        .onChange(of: awaitingNetwork) { _ in reconcileScheduler() }
        // Tín hiệu hoàn tất rõ ràng: đổi giá trị SAU MỖI lần submit xong, kể cả khi SwiftUI gộp
        // busy true->false (observer busy có thể không chạy). Reconcile ở đây đọc phase HIỆN THỜI.
        .onChange(of: checkTick) { _ in reconcileScheduler() }
    }

    /// App events (zip, rename, run…). iPad: a sidebar section; iPhone: inside the "More" tab.
    private var journalScreen: some View {
        List {
            Label(journal.running ? tr("Đang xử lý") : tr("Sẵn sàng"), systemImage: "clock")
            let matches = DocumentTools.history(journal.lines, matching: logQuery)
            if matches.isEmpty {
                Text(logQuery.isEmpty ? tr("Chưa có") : tr("Không có kết quả")).foregroundStyle(.secondary)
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
                    Button(tr("Xóa"), role: .destructive) { journal.lines = []; logQuery = "" }
                    Button(tr("Hủy"), role: .cancel) {}
                }
        }.navigationTitle(tr("Nhật ký"))
        .searchable(text: $logQuery, prompt: tr("Tìm trong nhật ký"))
    }

    /// iPhone shows at most 5 tabs; the system "More" list would stack two navigation bars.
    private var moreScreen: some View {
        List {
            NavigationLink { SchedulerPanel() } label: { Label(tr(AppSection.schedule.titleKey), systemImage: AppSection.schedule.symbol) }
            NavigationLink { RemoteControl() } label: { Label(tr(AppSection.remote.titleKey), systemImage: AppSection.remote.symbol) }
            NavigationLink { journalScreen } label: { Label(tr(AppSection.journal.titleKey), systemImage: AppSection.journal.symbol) }
        }.navigationTitle(tr(AppSection.more.titleKey))
    }

    private var settings: some View {
        NavStack {
            Form {
                if active { Preferences() }
                if active {
                    Section(tr("Điều khiển")) {
                        NavigationLink { WebControlPanel() } label: {
                            Label(tr("Web Control"), systemImage: "network")
                        }
                        #if os(iOS)
                        NavigationLink { NetServicesPanel() } label: {
                            Label(tr("Dịch vụ mạng"), systemImage: "antenna.radiowaves.left.and.right")
                        }
                        #endif
                    }
                }
                Section(tr("Thông tin")) {
                    valueRow(tr("Ứng dụng"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "XtouchPR")
                    valueRow(tr("Phiên bản"), value: AppDetails.version())
                    NavigationLink(tr("Giấy phép thư viện")) { LibraryCredits() }
                    #if os(iOS)
                    NavigationLink { PermissionsView() } label: {
                        Label(tr("Quyền truy cập"), systemImage: "lock.shield")
                    }
                    #endif
                    Text(tr("Nhận dạng chữ trong ảnh và chạy Lua ngay trên thiết bị."))
                }
                Section(tr("Trạng thái giấy phép")) {
                    Label(message, systemImage: active ? "checkmark.seal.fill" : "key")
                        .foregroundColor(active ? .green : .primary)
                    if serverConfigured { Button(tr("Kiểm tra lại")) { Task { await submit(false) } } }
                }
                if active && serverConfigured && !awaitingNetwork {
                    Section {
                        Button(tr("Gỡ gắn thiết bị này"), role: .destructive) { confirmUnbind = true }
                    } footer: {
                        Text(tr("Trả lượt gắn của mã giấy phép cho thiết bị khác. Ứng dụng sẽ khoá tới khi kích hoạt lại; mã được giữ trong Keychain của máy này để bạn sao chép khi cần."))
                    }
                    .confirmationDialog(tr("Gỡ gắn thiết bị này?"), isPresented: $confirmUnbind, titleVisibility: .visible) {
                        Button(tr("Gỡ gắn"), role: .destructive) { Task { await unbind() } }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
                }
                if let rk = recoveryKey {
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
                        if !recoveryError.isEmpty { Text(recoveryError).foregroundColor(.red) }
                    } header: { Text(tr("Mã đã gỡ gắn")) } footer: {
                        Text(tr("Chỉ lưu trong Keychain của máy này — không nằm trong Tệp hay Web Control."))
                    }
                    .confirmationDialog(tr("Xoá bản lưu mã giấy phép?"), isPresented: $confirmForget, titleVisibility: .visible) {
                        Button(tr("Xóa"), role: .destructive) { forgetRecovery() }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
                }
                if serverConfigured { activation }
                if busy { ProgressView() }
            }
            .disabled(busy)
            .navigationTitle(active ? tr("Cài đặt") : tr("Kích hoạt XtouchPR"))
        }
    }

    /// Không cấu hình máy chủ thì không có gì để kích hoạt: cả mục này không hiện.
    private var activation: some View {
        Section(tr("Kích hoạt trên thiết bị này")) {
            Group {
                if showKey { TextField(tr("Mã giấy phép"), text: $input) } else { SecureField(tr("Mã giấy phép"), text: $input) }
            }
            .textInputAutocapitalization(.never).mocAutocorrectionDisabled()
            Toggle(tr("Hiện mã"), isOn: $showKey)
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
            Button(tr("Kích hoạt")) { Task { await submit(true) } }
                .disabled(input.isEmpty)
            if !activationError.isEmpty { Text(activationError).foregroundColor(.red) }
        }
    }

    private func forgetRecovery() {
        recoveryError = ""
        Task {
            if await Task.detached(operation: { RecoveryKey.delete() }).value { recoveryKey = nil }
            else { recoveryError = tr("Keychain không cho xoá — mã vẫn còn được lưu trên máy này.") }
        }
    }

    // Scheduler runs only when verified AND in the foreground. Web Control follows its own rule (ServeStep, tests/netcore).
    @MainActor private func reconcileScheduler() {
        if phase == .active && active && !busy && !awaitingNetwork { Scheduler.shared.start() } else { Scheduler.shared.stop() }
        #if os(iOS)
        let now: ServeStep.Phase = phase == .active ? .active : phase == .background ? .background : .inactive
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

    @MainActor func submit(_ activate: Bool) async {
        guard serverConfigured else { openUnlocked(); return }        // không có máy chủ để hỏi: không bao giờ khoá phiên đang mở
        guard !busy else { return }
        busy = true
        activationError = ""
        // Đang có giấy phép hợp lệ mà thử mã khác: mã mới hỏng thì báo ở ô kích hoạt, trạng thái giấy phép đang dùng không đổi.
        func refuse(_ why: String) {
            if activate && active && expiry > Date() { activationError = why + " " + tr("Giấy phép đang dùng được giữ nguyên.") } else { message = why }
        }
        // MỌI lần xác minh (thủ công "Kiểm tra lại"/"Kích hoạt" lẫn khi vào foreground) đều dừng lịch
        // trong lúc xác minh; checkTick ở defer sẽ reconcile lại sau khi xong.
        Scheduler.shared.stop()
        var outcome = LicenseSession.Outcome.refused
        defer {
            let next = session.after(outcome, activating: activate, now: Date())
            session = next
            // Cổng chạy nền: chỉ hợp lệ khi đã xác minh chắc (không awaitingNetwork) và license còn hạn.
            Scheduler.shared.eligibleUntil = next.usable ? next.expiry : .distantPast
            busy = false
            checkTick &+= 1   // báo "đã xác minh xong" để reconcile scheduler dù SwiftUI gộp busy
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
            let entered = LicensePolicy.normalized(input)
            let credentials = try await Task.detached { () -> Credentials in
                var c = try Credentials.load()
                if activate { c.key = entered }
                return c
            }.value
            guard !credentials.key.isEmpty else { refuse(tr("Nhập mã để kích hoạt.")); return }
            var request = URLRequest(url: url, timeoutInterval: 12)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(credentials)
            let (data, response) = try await URLSession.shared.data(for: request, delegate: LicenseRequestDelegate())
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if (500...599).contains(status) { throw LicenseServiceError.unavailable }
            guard status == 200 || status == 400 else { throw URLError(.badServerResponse) }
            let result = try JSONDecoder().decode(LicenseReply.self, from: data)
            guard status == 200, result.valid, result.reason == nil || result.reason == "ok" else {
                let malformed = activate && ["invalid", "not_found"].contains(result.reason ?? "") && !LicensePolicy.looksIssued(entered)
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
                input = ""
                if forgotten { recoveryKey = nil }
            }
            let end = Date(timeIntervalSince1970: until)
            message = tr("Có hiệu lực đến ") + end.formatted()
            outcome = .verified(end)
        } catch is VaultError {
            refuse(tr("Không truy cập được Keychain."))
        } catch {
            if LicensePolicy.preserveView(after: error, activating: activate, active: active, expiry: expiry, now: Date()) {
                outcome = .unreachable
                message = tr("Mất kết nối. Hãy xác minh lại để tiếp tục.")
            } else { refuse(tr("Không thể xác minh với máy chủ.")) }
        }
    }
}
