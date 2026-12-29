import SwiftUI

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

/// What iOS shows while the application starts (iOS/LaunchScreen.storyboard), kept for the moment until the licence on this device has been read.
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
    @State private var logQuery = ""
    @State private var explorerID = UUID()
    @State private var input = ""
    @State private var message = tr("Nhập mã để kích hoạt.")
    @State private var activationError = ""      // mã MỚI không dùng được trong khi giấy phép cũ vẫn chạy
    @State private var recoveryError = ""
    @State private var busy = false
    @State private var session = LicenseSession()
    private var active: Bool { session.active }
    private var expiry: Date { session.expiry }
    @State private var opened = false              // `open` has looked at the licence of this phone
    @State private var asking = false              // quiet question on its way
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
            else if !opened { LaunchCover() }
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
            await open()
        }
        .task(id: opened) {                          // after `open`: only the licence page shows it
            guard opened, let kept = await Task.detached(operation: { RecoveryKey.load() }).value else { return }
            recoveryKey = kept
        }
        .task(id: active) {                          // an app that stays open for days: the only repeated look, however the licence became active
            while active, !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 3_600_000_000_000) } catch { return }
                await refresh()
            }
        }
        .task {                                      // what the service was told meanwhile
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 20_000_000_000) } catch { return }
                if opened, !busy, !asking { look() }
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
            look()
            // Perhaps prolonged meanwhile. Not awaited here: a changed `expiry` is the id of this very task, and a request made inside it would be cancelled with it.
            Task { await submit(false) }
        }
        .onScenePhase { p in
            if p == .active {
                #if os(iOS)
                MocIdle.apply()          // tuỳ chọn "Giữ màn hình sáng" (no_idle) khi trở lại foreground
                #endif
                if opened, !busy { look() }                    // the service may have asked meanwhile, or the time without the server is over
                reconcileScheduler()
                if opened { Task { await refresh() } }
            } else {
                reconcileScheduler()   // leaving the screen: the timer stops, or the app stays awake for it
                // Vào nền khi đã xác minh: nhờ hệ thống đánh thức chạy lịch (nếu người dùng bật + đã cấu hình).
                if active { BackgroundScheduler.shared.scheduleIfNeeded() }
            }
        }
        // Chạy lịch CHỈ khi đã xác minh xong và đang foreground — cùng điều kiện cổng của UI
        // (active && !busy). Tránh chạy script trước khi xác minh xong hoặc khi mất mạng.
        .onChange(of: active) { now in
            if now { Startup.shared.later { moc_root_begin() } }                                    // a script that comes first starts it itself
            reconcileScheduler()
        }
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
            guard active else { return }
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
                         verified: active && !busy, awaitingNetwork: false)
            } document: { item in
                FileViewer(viewer: item.viewer.flatMap(OpenWith.Viewer.init(rawValue:)) ?? OpenWith.viewer(for: item.url),
                           url: item.url, expiry: expiry, verified: active && !busy)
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
        .disabled(busy)
    }

    private var studio: some View { Studio(expiry: expiry, verified: active && !busy) }

    /// "License & Device": also the first screen while the app is not activated.
    private var licensePage: some View {
        List {
            newLicense
            Section(tr("Giấy phép hiện tại")) {
                valueRow(tr("Trạng thái")) { Text(active ? tr("Đã kích hoạt") : tr("Chưa kích hoạt")).foregroundColor(active ? AppTheme.chosen : .secondary) }
                if active {
                    valueRow(tr("Hết hạn"), value: session.end?.formatted(date: .numeric, time: .shortened) ?? tr("Vĩnh viễn"))
                    valueRow(tr("Dùng không cần mạng đến"), value: expiry.formatted(date: .numeric, time: .shortened))
                }
                Text(message).font(.subheadline).foregroundColor(.secondary)
                Button(tr("Kiểm tra lại")) { Task { await submit(false) } }
                if active { Button(tr("Gỡ gắn thiết bị này"), role: .destructive) { confirmUnbind = true } }
            }
            if let rk = recoveryKey { recovery(rk) }
            Section {
                valueRow(tr("Phiên bản"), value: AppDetails.version())
                valueRow(tr("Phiên bản iOS"), value: [UIDevice.current.systemVersion, phone["build"].map { "(\($0))" }].compactMap { $0 }.joined(separator: " "))
                valueRow(tr("Kiểu máy"), value: [phone["marketingName"], DeviceModel.identifier].compactMap { $0 }.joined(separator: " · "))
                valueRow(tr("Tên máy"), value: UIDevice.current.name)
                fact(tr("Số sê-ri"), "serial"); fact(tr("Địa chỉ MAC"), "wifiMac"); fact("UDID", "udid"); fact("ECID", "ecid")
            } header: { Text(tr("Thiết bị")) } footer: {
                Text(tr("Khi kích hoạt và kiểm tra giấy phép, ứng dụng gửi tên máy, kiểu máy, số hiệu, phiên bản iOS, số sê-ri, UDID và kích thước màn hình tới máy chủ giấy phép. Ứng dụng tự kiểm tra lại mỗi ngày khi có mạng."))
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
                Button(tr("Kích hoạt")) { Task { await submit(true) } }.barItem().disabled(input.isEmpty || busy)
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
        if phone.isEmpty { phone = await PhoneFacts.now() }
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
        guard let key = recoveryKey else { return }
        Task {
            if await Task.detached(operation: { RecoveryKey.delete(key) }).value { recoveryKey = await Task.detached { RecoveryKey.load() }.value }
            else { recoveryError = tr("Keychain không cho xoá — mã vẫn còn được lưu trên máy này.") }
        }
    }

    // Scheduler runs only when verified, in the background only if the user wants that. Web Control follows its own rule (ServeStep, tests/netcore).
    @MainActor private func reconcileScheduler() {
        let may = active && !busy, behind = may && ScenePhaseNow.value != .active && Scheduler.shared.staysAwake
        if may && ScenePhaseNow.value == .active || behind { Scheduler.shared.start() } else { Scheduler.shared.stop() }
        #if os(iOS)
        if behind, ServiceClient.phase == .alone { BackgroundKeeper.shared.begin(.schedule) } else { BackgroundKeeper.shared.end(.schedule) }
        let phase = ScenePhaseNow.value, now: ServeStep.Phase = phase == .active ? .active : phase == .background ? .background : .inactive
        switch ServeStep.next(now, licensed: active, checking: busy, offline: false) {
        case .resume: WebControlServer.shared.resume()
        case .keep: break
        case .suspend: WebControlServer.shared.suspend()
        case .stop: WebControlServer.shared.stop()
        }
        #endif
    }

    /// Takes over what the signed answer in the Keychain allows now.
    @MainActor private func look() {
        LicenseGuard.changed()
        let state = LicenseGuard.state, now = LicenseSession(state)
        guard now != session else { return }
        session = now
        message = now.active ? validity() : tr(LicenseRules.message(for: state))
    }
    private func validity() -> String { session.end.map { tr("Có hiệu lực đến ") + $0.formatted() } ?? tr("Giấy phép vĩnh viễn đang có hiệu lực.") }

    /// Gỡ gắn thiết bị (như "Unbind License" của bản gốc). CHỈ khi máy chủ trả lời có chữ ký là đã gỡ mới xoá mã trong Keychain (giữ id thiết bị) và khoá app; lỗi mạng/máy chủ -> giữ nguyên trạng thái.
    /// Server đã nhận thì phiên trên máy KẾT THÚC NGAY, dù Keychain có dọn được hay không (dọn lỗi thì báo riêng).
    @MainActor func unbind() async {
        guard !busy, active else { return }
        busy = true
        Scheduler.shared.stop()
        defer { busy = false; checkTick &+= 1 }
        do {
            let credentials = try await Task.detached { try LicenseVault().credentials(create: false) }.value
            switch try await LicenseLine.ask(.deactivate) {
            case .ok: break
            case .refused(let why): message = tr("Không gỡ gắn được: ") + tr(LicenseRules.message(for: why)); return
            case .unreachable, .late: message = tr("Không gỡ gắn được: máy chủ không phản hồi hợp lệ."); return
            }
            AutomationHost.shared.requestStop()
            session = LicenseSession()
            guard let credentials = credentials else { return }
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
        } catch { message = tr("Không truy cập được Keychain.") }
    }

    /// Launch: with a signed answer that still counts everything is usable at once, no network needed.
    @MainActor private func open() async {
        let state = await Task.detached { () -> LicenseState in LicenseVault.forgetOld(); LicenseGuard.note(); return LicenseGuard.state }.value
        opened = true
        session = LicenseSession(state)
        guard active else { message = tr(LicenseRules.message(for: state)); await submit(false); return }
        message = validity()
        checkTick &+= 1
        await refresh()
    }
    /// Once a day, unseen: nothing is locked meanwhile, no connection changes nothing.
    @MainActor private func refresh() async {
        guard active else { if !busy { await submit(false) }; return }
        guard !busy, !asking else { return }
        let due = await Task.detached { () -> Bool in LicenseGuard.note(); return LicenseLine.due }.value
        guard !busy, !asking else { return }
        look()
        guard due || !active else { return }
        asking = true
        await submit(false, quiet: true)
        asking = false
    }

    /// POST /bind_code of Web Control (iOS/WebActivation.swift): the key as if it were typed here and "Kích hoạt" pressed. The field on this page stays as it is.
    @MainActor private func activateFromWeb(_ key: String) async -> WebActivation.Outcome {
        guard !busy else { return .init(message: tr("Không thể xác minh với máy chủ.")) }
        let ok = await submit(true, key: key)
        return .init(ok: ok, message: ok || activationError.isEmpty ? message : activationError, expires: !ok ? -1 : session.end?.timeIntervalSince1970 ?? 0)
    }

    /// quiet: the daily question behind an open licence. key: from Web Control instead of the field. True: the server confirmed the licence.
    @discardableResult @MainActor func submit(_ activate: Bool, quiet: Bool = false, key: String? = nil) async -> Bool {
        guard !busy else { return false }
        if !quiet { busy = true; activationError = "" }
        // Đang có giấy phép hợp lệ mà thử mã khác: mã mới hỏng thì báo ở ô kích hoạt, trạng thái giấy phép đang dùng không đổi.
        func refuse(_ why: String) {
            if activate && active { activationError = why + " " + tr("Giấy phép đang dùng được giữ nguyên.") } else { message = why }
        }
        // MỌI lần xác minh (thủ công "Kiểm tra lại"/"Kích hoạt" lẫn khi vào foreground) đều dừng lịch
        // trong lúc xác minh; checkTick ở defer sẽ reconcile lại sau khi xong.
        if !quiet { Scheduler.shared.stop() }
        defer { if !quiet { busy = false }; checkTick &+= 1 }
        let entered = LicensePolicy.normalized(key ?? input)
        if activate, entered.isEmpty { refuse(tr("Nhập mã để kích hoạt.")); return false }
        do {
            let facts = await phoneFacts().filter { PhoneFacts.sent.contains($0.key) }
            let outcome = try await LicenseLine.ask(activate ? .activate : .check, key: activate ? entered : nil, facts: facts)
            let state = await Task.detached { () -> LicenseState in LicenseGuard.changed(); return LicenseGuard.state }.value
            if quiet, busy { return false }                       // the user has started something else: that one tells
            session = LicenseSession(state)
            switch outcome {
            case .ok:
                if activate {
                    // Kích hoạt lại bằng đúng mã đã gỡ gắn -> bản khôi phục không còn cần (Keychain không cho xoá thì mục đó ở lại để người dùng xoá tay).
                    let used = recoveryKey == entered
                    if key == nil { input = "" }
                    if used, await Task.detached(operation: { RecoveryKey.delete(entered) }).value { recoveryKey = await Task.detached(operation: { RecoveryKey.load() }).value }
                }
                message = active ? validity() : tr(LicenseRules.message(for: state))
                return active
            case .refused(let why):
                let malformed = activate && ["invalid", "not_found"].contains(why) && !LicensePolicy.looksIssued(entered)
                if !activate, why == "device_unknown", entered.isEmpty, state == .none, (try? LicenseVault().credentials(create: false)?.key ?? "") == "" { message = tr("Nhập mã để kích hoạt.") }        // nothing was ever entered here
                else { refuse(malformed ? tr("Mã gõ chưa đúng. Mã có dạng XTPR-XXXX-XXXX-XXXX-XXXX, không có chữ I, O và số 0, 1.") : tr(LicenseRules.message(for: why))) }
            case .unreachable(let status):
                if activate, status == 400 { refuse(tr("Mã gõ chưa đúng. Mã có dạng XTPR-XXXX-XXXX-XXXX-XXXX, không có chữ I, O và số 0, 1.")) }
                else if active, !activate { if !quiet { message = tr("Không có kết nối. Giấy phép đã xác nhận vẫn dùng được đến ") + expiry.formatted() } }
                else { refuse([tr("Không thể xác minh với máy chủ."), !activate && state != .none ? tr(LicenseRules.message(for: state)) : ""].filter { !$0.isEmpty }.joined(separator: " ")) }
            case .late: if active, !activate, !quiet { message = validity() }
            }
        } catch { if !quiet { refuse(tr("Không truy cập được Keychain.")) } }
        return false
    }
}
