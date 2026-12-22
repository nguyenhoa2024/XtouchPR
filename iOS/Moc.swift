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

    static func delete() { SecItemDelete(query as CFDictionary) }
}

/// Nhận tệp mở từ app khác (CFBundleDocumentTypes). Chỉ xử lý file URL; bản sao nằm ngoài Documents
/// (Inbox hoặc security-scoped) được chép vào Documents với tên không trùng. Không chạy tệp tự động.
enum IncomingDocument {
    static func accept(_ url: URL) {
        guard url.isFileURL else { return }
        let fm = FileManager.default
        let home = Explorer.home
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        var target = home.appendingPathComponent(url.lastPathComponent)
        var n = 1
        while fm.fileExists(atPath: target.path) {
            n += 1
            target = home.appendingPathComponent(ext.isEmpty ? "\(base) \(n)" : "\(base) \(n).\(ext)")
        }
        let inbox = home.appendingPathComponent("Inbox", isDirectory: true).standardizedFileURL.path
        do {
            if PathBytes.inside(url.standardizedFileURL.path, inbox) != nil { try fm.moveItem(at: url, to: target) }
            else { try fm.copyItem(at: url, to: target) }
        } catch {
            AutomationHost.shared.appendLog("⛔︎ " + error.localizedDescription)
        }
    }
}
@main
struct MocApp: App {
    // Đăng ký handler BGTaskScheduler PHẢI trước khi app xong khởi chạy -> làm trong init.
    // Tự bỏ qua an toàn nếu Info.plist chưa khai định danh (không crash).
    init() { CrashMarkers.install(); BackgroundScheduler.shared.register() }
    var body: some Scene {
        WindowGroup {
            LicenseView()
                // "Mở bằng XtouchPR" từ app khác: iOS chép tệp vào Documents/Inbox -> chuyển ra Documents (tên không trùng).
                .onOpenURL { url in IncomingDocument.accept(url) }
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
    @State private var message = tr("Nhập mã để kích hoạt.")
    @State private var busy = false
    @State private var awaitingNetwork = false
    @State private var active = false
    @State private var expiry = Date.distantPast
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
                    NavStack {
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
                    }.modifier(ShellTab(section: .journal))
                    NavStack {
                        RemoteControl()
                    }.modifier(ShellTab(section: .remote))
                    NavStack {
                        AutomationPanel()
                    }.modifier(ShellTab(section: .automation))
                    NavStack {
                        SchedulerPanel()
                    }.modifier(ShellTab(section: .schedule))
                    settings.modifier(ShellTab(section: .settings))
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
            recoveryKey = RecoveryKey.load()
            if serverConfigured { await submit(false) } else { openUnlocked() }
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
            active = false
            expiry = .distantPast
            awaitingNetwork = false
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
                    Button(tr("Kiểm tra lại")) { Task { await submit(false) } }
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
                        Button(tr("Điền vào ô kích hoạt")) { input = rk }
                        #if os(iOS)
                        Button(tr("Sao chép mã")) {
                            // Chỉ trên máy này (không đồng bộ Universal Clipboard), tự hết hạn sau 2 phút.
                            UIPasteboard.general.setItems([["public.utf8-plain-text": rk]],
                                                          options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                            message = tr("Đã sao chép mã (tự xoá khỏi bộ nhớ tạm sau 2 phút).")
                        }
                        #endif
                        Button(tr("Xoá bản lưu"), role: .destructive) { confirmForget = true }
                    } header: { Text(tr("Mã đã gỡ gắn")) } footer: {
                        Text(tr("Chỉ lưu trong Keychain của máy này — không nằm trong Tệp hay Web Control."))
                    }
                    .confirmationDialog(tr("Xoá bản lưu mã giấy phép?"), isPresented: $confirmForget, titleVisibility: .visible) {
                        Button(tr("Xóa"), role: .destructive) { RecoveryKey.delete(); recoveryKey = nil }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
                }
                Section(tr("Kích hoạt trên thiết bị này")) {
                    SecureField(tr("Mã giấy phép"), text: $input)
                        .textInputAutocapitalization(.never).mocAutocorrectionDisabled()
                    #if os(iOS)
                    // Tự điền từ bộ nhớ tạm (bản gốc: autofill trường license). Chỉ đọc khi người dùng bấm.
                    Button(tr("Dán mã từ bộ nhớ tạm")) {
                        if let key = UIPasteboard.general.string.flatMap(LicensePolicy.pastedKey) { input = key }
                        else { message = tr("Bộ nhớ tạm không chứa mã giấy phép hợp lệ.") }
                    }
                    Button(tr("Quét mã QR")) {
                        mocScanCode { got in
                            switch got {
                            case .success(let text): if let key = LicensePolicy.pastedKey(text) { input = key } else { message = tr("Mã QR không chứa mã giấy phép hợp lệ.") }
                            case .failure(let e): message = e.message
                            }
                        }
                    }
                    #endif
                    Button(tr("Kích hoạt")) { Task { await submit(true) } }
                        .disabled(input.isEmpty)
                }
                if busy { ProgressView() }
            }
            .disabled(busy)
            .navigationTitle(active ? tr("Cài đặt") : tr("Kích hoạt XtouchPR"))
        }
    }

    // Bật/tắt scheduler dựa trên trạng thái đã xác minh VÀ app đang foreground.
    // Khi không còn hợp lệ/foreground: dừng cả Web Control (không phục vụ khi chưa xác minh/ở nền).
    @MainActor private func reconcileScheduler() {
        if phase == .active && active && !busy && !awaitingNetwork {
            Scheduler.shared.start()
        } else {
            Scheduler.shared.stop()
            #if os(iOS)
            WebControlServer.shared.stop()
            #endif
        }
    }

    @MainActor private func openUnlocked() {
        expiry = .distantFuture
        awaitingNetwork = false
        active = true
        Scheduler.shared.eligibleUntil = .distantFuture   // không server -> luôn hợp lệ (gồm chạy nền)
        message = tr("Dùng không cần mã trên thiết bị này.")
    }

    /// Gỡ gắn thiết bị (như "Unbind License" của bản gốc): gọi POST /deactivate CÓ SẴN của License Server
    /// (license-server/dist/routes/apiV1.js — không đổi server). CHỈ khi server trả valid/ok mới xoá mã trong Keychain
    /// (giữ id thiết bị) và khoá app; lỗi mạng/máy chủ -> giữ nguyên trạng thái. Số lượt gỡ còn lại: server chưa cung cấp.
    @MainActor func unbind() async {
        guard !busy, active else { return }
        busy = true
        Scheduler.shared.stop()
        var unbound = false
        defer {
            if unbound {
                AutomationHost.shared.requestStop()
                active = false
                awaitingNetwork = false
                expiry = .distantPast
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
            var credentials = try Credentials.load()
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
            // Bản gốc lưu thông tin ra tệp ("License info saved to"); ở đây giữ mã trong Keychain riêng (không lộ qua
            // Tệp/Web Control — R12-02) và CHỈ xoá khỏi credential chính khi bản khôi phục đã lưu chắc (R12-03).
            let key = credentials.key
            switch LicensePolicy.unbindStorage(recoverySaved: (try? RecoveryKey.save(key)) != nil) {
            case .movedToRecovery:
                credentials.key = ""
                try credentials.save()
                recoveryKey = key
                message = tr("Đã gỡ gắn thiết bị này. Mã giấy phép được giữ trong Keychain — xem mục \"Mã đã gỡ gắn\".")
            case .keptInMain:
                message = tr("Đã gỡ gắn trên máy chủ nhưng không lưu được bản sao riêng — mã vẫn được giữ trong Keychain của ứng dụng.")
            }
            unbound = true
        } catch is VaultError {
            message = tr("Không truy cập được Keychain.")
        } catch {
            message = tr("Không gỡ gắn được: máy chủ không phản hồi hợp lệ.")
        }
    }

    @MainActor func submit(_ activate: Bool) async {
        guard !busy else { return }
        busy = true
        // MỌI lần xác minh (thủ công "Kiểm tra lại"/"Kích hoạt" lẫn khi vào foreground) đều dừng lịch
        // trong lúc xác minh; checkTick ở defer sẽ reconcile lại sau khi xong.
        Scheduler.shared.stop()
        var success = false
        var preserve = false
        defer {
            active = (success || preserve) && expiry > Date()
            awaitingNetwork = active && preserve
            if !active { expiry = .distantPast }
            // Cổng chạy nền: chỉ hợp lệ khi đã xác minh chắc (không awaitingNetwork) và license còn hạn.
            Scheduler.shared.eligibleUntil = (active && !awaitingNetwork) ? expiry : .distantPast
            busy = false
            checkTick &+= 1   // báo "đã xác minh xong" để reconcile scheduler dù SwiftUI gộp busy
        }
        do {
            #if !targetEnvironment(simulator)
            guard server == "https://xtouchpr.purysever.com/api/v1/license" else {
                message = tr("Chưa cấu hình máy chủ."); return
            }
            #endif
            guard let url = URL(string: server + (activate ? "/activate" : "/check")),
                  let host = url.host, !host.isEmpty else {
                message = tr("Chưa cấu hình máy chủ."); return
            }
            var credentials = try Credentials.load()
            if activate { credentials.key = input.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard !credentials.key.isEmpty else { message = tr("Nhập mã để kích hoạt."); return }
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
                message = tr(LicenseVerifier.message(for: result.reason))
                return
            }
            var keys: LicenseVerifier.Keys = [:]
            if result.signature != nil, let kid = result.kid {
                keys = await LicenseKeys.shared.lookup(kid, base: url.deletingLastPathComponent())
            }
            guard let until = LicenseVerifier.expiry(result, device: credentials.device,
                                                     keys: keys, now: Date().timeIntervalSince1970) else {
                message = tr(LicenseVerifier.message(for: nil))
                return
            }
            if activate {
                try credentials.save(); input = ""
                // Kích hoạt lại bằng đúng mã đã gỡ gắn -> bản khôi phục không còn cần.
                if recoveryKey == credentials.key { RecoveryKey.delete(); recoveryKey = nil }
            }
            message = tr("Có hiệu lực đến ") + Date(timeIntervalSince1970: until).formatted()
            expiry = Date(timeIntervalSince1970: until)
            success = true
        } catch is VaultError {
            message = tr("Không truy cập được Keychain.")
        } catch {
            preserve = LicensePolicy.preserveView(after: error, activating: activate,
                                                  active: active, expiry: expiry, now: Date())
            message = preserve ? tr("Mất kết nối. Hãy xác minh lại để tiếp tục.") : tr("Không thể xác minh với máy chủ.")
        }
    }
}
