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
@main
struct MocApp: App {
    // Đăng ký handler BGTaskScheduler PHẢI trước khi app xong khởi chạy -> làm trong init.
    // Tự bỏ qua an toàn nếu Info.plist chưa khai định danh (không crash).
    init() { CrashMarkers.install(); BackgroundScheduler.shared.register() }
    var body: some Scene { WindowGroup { LicenseView() } }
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
        guard let host = URL(string: server)?.host, !host.isEmpty else { return false }
        return true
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
    @Environment(\.scenePhase) private var phase

    @StateObject private var journal = Journal()
    @AppStorage("theme") private var theme = 0

    var body: some View {
        Group {
            if active {
                TabView {
                    NavStack {
                        Explorer(goHome: { explorerID = UUID() }, directory: Explorer.home, expiry: expiry,
                                 verified: active && !busy && !awaitingNetwork, awaitingNetwork: awaitingNetwork)
                    }.id(explorerID).tabItem { Label(tr("Tệp"), systemImage: "folder") }
                    NavStack {
                        Studio(expiry: expiry, verified: active && !busy && !awaitingNetwork)
                    }.tabItem { Label(tr("Lua và OCR"), systemImage: "text.viewfinder") }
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
                    }.tabItem { Label(tr("Nhật ký"), systemImage: "list.bullet.rectangle") }
                    NavStack {
                        RemoteControl()
                    }.tabItem { Label(tr("Điều khiển"), systemImage: "antenna.radiowaves.left.and.right") }
                    NavStack {
                        AutomationPanel()
                    }.tabItem { Label(tr("Tự động hóa"), systemImage: "wand.and.rays") }
                    NavStack {
                        SchedulerPanel()
                    }.tabItem { Label(tr("Lập lịch"), systemImage: "calendar.badge.clock") }
                    settings.tabItem { Label(tr("Cài đặt"), systemImage: "gearshape") }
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
        .preferredColorScheme(theme == 0 ? nil : (theme == 1 ? .light : .dark))
        .task { if serverConfigured { await submit(false) } else { openUnlocked() } }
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
                    }
                }
                Section(tr("Thông tin")) {
                    valueRow(tr("Ứng dụng"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "XtouchPR")
                    valueRow(tr("Phiên bản"), value: AppDetails.version())
                    NavigationLink(tr("Giấy phép thư viện")) { LibraryCredits() }
                    Text(tr("Nhận dạng chữ trong ảnh và chạy Lua ngay trên thiết bị."))
                }
                Section(tr("Trạng thái giấy phép")) {
                    Label(message, systemImage: active ? "checkmark.seal.fill" : "key")
                        .foregroundColor(active ? .green : .primary)
                    Button(tr("Kiểm tra lại")) { Task { await submit(false) } }
                }
                Section(tr("Kích hoạt trên thiết bị này")) {
                    SecureField(tr("Mã giấy phép"), text: $input)
                        .textInputAutocapitalization(.never).mocAutocorrectionDisabled()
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
            var credentials = try Credentials.load()
            if activate { credentials.key = input.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard !credentials.key.isEmpty else { message = tr("Nhập mã để kích hoạt."); return }
            guard let url = URL(string: server + (activate ? "/activate" : "/check")),
                  let host = url.host, !host.isEmpty else {
                message = tr("Chưa cấu hình máy chủ."); return
            }
            #if !targetEnvironment(simulator)
            guard url.scheme?.lowercased() == "https" else { throw URLError(.unsupportedURL) }
            #endif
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
            if activate { try credentials.save(); input = "" }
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
