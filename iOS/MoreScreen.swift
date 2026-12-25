import SwiftUI
import UIKit
import Darwin
import Security

/// Hardware identifier such as "iPhone8,1".
enum DeviceModel {
    static let identifier: String = {
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }()
}

/// "More" tab with the groups of the original in the same order: remote, service, licence, settings, system, log, tools of this app, help.
struct MoreScreen: View {
    let studio: () -> AnyView
    let journal: () -> AnyView
    let license: () -> AnyView
    @ObservedObject private var server = WebControlServer.shared
    @ObservedObject private var update = AppUpdate.shared
    @AppStorage("webPort") private var webPort = 46980
    @State private var openServer = false
    @State private var asked: Job?
    @State private var fresh = ""                // password made when the switch was turned on for the first time

    var body: some View {
        List {
            remote
            Section(tr("Dịch vụ")) {
                Button { restart() } label: { MoreRow(title: tr("Khởi động lại dịch vụ"), symbol: "arrow.clockwise") }
            }
            Section(tr("Giấy phép")) {
                NavigationLink { license() } label: { MoreRow(title: tr("Giấy phép & thiết bị"), symbol: "doc.text") }
            }
            settings
            system
            logs
            if !DeviceClass.isPad { tools }
            help
        }
        .listStyle(.grouped)
        .navigationTitle(tr("Khác"))
        .task { await update.quietly() }
        .background(link)
        .confirmationDialog(asked?.question ?? "", isPresented: Binding(get: { asked != nil }, set: { if !$0 { asked = nil } }), titleVisibility: .visible, presenting: asked) { job in
            Button(job.title, role: .destructive) { perform(job) }
            Button(tr("Hủy"), role: .cancel) {}
        }
    }

    /// The password page, opened when the switch cannot turn on by itself.
    private var link: some View { Color.clear.pushDestination(isPresented: $openServer) { WebControlPanel() } }

    private var remote: some View {
        Section {
            Toggle(isOn: Binding(get: { server.running || server.starting || server.waiting }, set: { $0 ? turnOn() : server.turnOff() })) { MoreRow(title: tr("Truy cập từ xa"), symbol: "wifi") }
                .frame(minHeight: 48)
            if server.running {
                ForEach(addresses, id: \.self) { a in
                    Button { UIPasteboard.general.string = a; AppNotices.shared.say(tr("Đã sao chép địa chỉ.")) } label: {
                        HStack { Text(verbatim: a).font(.system(size: 15, design: .monospaced)).foregroundColor(.primary).lineLimit(1).minimumScaleFactor(0.7); Spacer(); Image(systemName: "doc.on.doc").foregroundColor(AppTheme.icon) }
                            .frame(minHeight: 32).contentShape(Rectangle())
                    }
                    .accessibilityHint(tr("Sao chép"))
                }
            }
            if server.running, !fresh.isEmpty {
                Button { UIPasteboard.general.string = fresh; AppNotices.shared.say(tr("Đã sao chép.")) } label: {
                    HStack { Text(tr("Mật khẩu đăng nhập")).foregroundColor(.primary); Spacer(); Text(verbatim: fresh).font(.system(size: 15, design: .monospaced)).foregroundColor(AppTheme.brand); Image(systemName: "doc.on.doc").foregroundColor(AppTheme.icon) }
                        .frame(minHeight: 32).contentShape(Rectangle())
                }
                Text(tr("Mật khẩu này chỉ hiện lần này. Đổi trong “Mật khẩu và máy chủ”.")).font(.footnote).foregroundColor(.secondary)
            }
            if let e = server.lastError { Text(e).font(.footnote).foregroundColor(.red) }
            else if server.reopening { Text(tr("Đang mở lại cổng…")).font(.footnote).foregroundColor(.secondary) }
        } header: { Text(tr("Từ xa")) } footer: {
            Text(tr("Bật công tắc để:\n- Mở trang điều khiển và WebDAV trên máy tính.\n- Gửi tệp vào thiết bị qua Wi-Fi."))
        }
    }

    private var settings: some View {
        Section(tr("Cài đặt")) {
            NavigationLink { ShortcutScreen() } label: { MoreRow(title: tr("Phím tắt"), symbol: "switch.2") }
            NavigationLink { RecorderScreen() } label: { MoreRow(title: tr("Ghi thao tác"), symbol: "record.circle") }
            NavigationLink { SchedulerPanel() } label: { MoreRow(title: tr("Script tự chạy"), symbol: "calendar.badge.clock") }
            NavigationLink { Form { Preferences() }.listStyle(.grouped).navigationTitle(tr("Tuỳ chọn")) } label: { MoreRow(title: tr("Tuỳ chọn"), symbol: "person.crop.circle.badge.checkmark") }
        }
    }

    private var system: some View {
        Section(tr("Hệ thống")) {
            NavigationLink { AppListScreen() } label: { MoreRow(title: tr("Danh sách ứng dụng"), symbol: "list.bullet.rectangle.portrait") }
            NavigationLink { RootBrowser() } label: { MoreRow(title: tr("Thư mục gốc"), symbol: "externaldrive") }
            entry(.caches, "paintbrush")
            entry(.all, "trash.slash")
            entry(.respring, "arrow.triangle.2.circlepath")
            entry(.reboot, "power")
        }
    }

    private enum Job {
        case caches, all, respring, reboot
        var title: String {
            switch self {
            case .caches: return tr("Xoá bộ nhớ đệm")
            case .all: return tr("Dọn toàn bộ")
            case .respring: return tr("Khởi động lại SpringBoard")
            case .reboot: return tr("Khởi động lại thiết bị")
            }
        }
        var question: String {
            switch self {
            case .caches: return tr("Xoá bộ nhớ đệm của XtouchPR? Script, cấu hình và giấy phép được giữ nguyên.")
            case .all: return tr("Dọn bộ nhớ đệm, cookie, bộ nhớ tạm và nhật ký của XtouchPR? Script, cấu hình, giấy phép và dữ liệu của ứng dụng khác được giữ nguyên.")
            case .respring: return tr("Khởi động lại SpringBoard? Script đang chạy sẽ dừng, các ứng dụng đang mở sẽ đóng.")
            case .reboot: return tr("Khởi động lại thiết bị? Script đang chạy sẽ dừng.")
            }
        }
    }
    private func entry(_ job: Job, _ symbol: String) -> some View {
        Button { asked = job } label: { MoreRow(title: job.title, symbol: symbol) }
    }
    private func perform(_ job: Job) {
        switch job {
        case .caches: clean(everything: false)
        case .all: clean(everything: true)
        case .respring: refused(moc_sys_respring())
        case .reboot: refused(moc_sys_reboot())
        }
    }

    /// Results are shown in a notice at the bottom: these rows are far below the top of the list.
    private func refused(_ code: Int32) { if code != 0 { AppNotices.shared.fail(SystemControl.reason(code)) } }

    private var logs: some View {
        Section(tr("Nhật ký")) {
            NavigationLink { LogScreen(name: ScriptLog.main, title: tr("Nhật ký script")) } label: { MoreRow(title: tr("Nhật ký script"), symbol: "text.badge.checkmark") }
            NavigationLink { LogScreen(name: ScriptLog.errors, title: tr("Nhật ký lỗi")) } label: { MoreRow(title: tr("Nhật ký lỗi"), symbol: "exclamationmark.triangle") }
        }
    }

    private var tools: some View {
        Section(tr("Công cụ XtouchPR")) {
            NavigationLink { studio() } label: { MoreRow(title: tr("Lua và OCR"), symbol: "text.viewfinder") }
            NavigationLink { AutomationPanel() } label: { MoreRow(title: tr("Tự động hóa"), symbol: "wand.and.rays") }
            NavigationLink { RemoteControl() } label: { MoreRow(title: tr("Điều khiển máy khác"), symbol: "antenna.radiowaves.left.and.right") }
            NavigationLink { journal() } label: { MoreRow(title: tr("Lịch sử thao tác"), symbol: "clock") }
        }
    }

    private var help: some View {
        Section(tr("Trợ giúp")) {
            NavigationLink { WebControlPanel() } label: { MoreRow(title: tr("Mật khẩu và máy chủ"), symbol: "lock") }
            NavigationLink { NetServicesPanel() } label: { MoreRow(title: tr("Dịch vụ mạng"), symbol: "network") }
            NavigationLink { PermissionsView() } label: { MoreRow(title: tr("Quyền truy cập"), symbol: "lock.shield") }
            NavigationLink { AboutScreen() } label: {
                HStack { MoreRow(title: tr("Giới thiệu XtouchPR"), symbol: "at"); if let r = update.newer { Text(String(format: tr("Có bản %@"), r.versionName)).font(.footnote).foregroundColor(AppTheme.brand) } }
            }
        }
    }

    /// One tap turns it on, as the original. With "no password in the local network" turned off, the first time a password is made and shown under the address.
    /// HTTPS needs the certificate password, which is typed on the server page.
    private func turnOn() {
        fresh = ""
        guard !server.useTLS else { openServer = true; return }
        let port = UInt16(exactly: webPort).flatMap { $0 >= 1024 ? $0 : nil } ?? 46980
        Task {
            if !WebControlServer.openLan, !(await Task.detached { WebAuth.hasPassword(role: .admin) }.value) {
                let letters = Array("abcdefghjkmnpqrstuvwxyz23456789")
                let made = (0 ..< 10).map { _ in String(letters[Int.random(in: 0 ..< letters.count)]) }.joined()
                guard await WebAuth.perform({ WebAuth.setPassword(made, role: .admin) }) == errSecSuccess else { openServer = true; return }
                fresh = made
            }
            server.start(port: port)
        }
    }

    private func restart() {
        let on = server.running || server.starting || server.waiting
        server.restart()
        guard on else { AppNotices.shared.fail(tr("Truy cập từ xa đang tắt nên không có dịch vụ nào để khởi động lại.")); return }
        let id = AppNotices.shared.begin(tr("Đang khởi động lại dịch vụ…"))
        Task {
            // Said once the port is really open again.
            for turn in 0 ..< 500 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                if turn > 1, server.running || server.lastError != nil { break }
                if turn > 80, !server.reopening, !server.starting { break }
            }
            if server.running { AppNotices.shared.finish(id, .done, tr("Đã khởi động lại dịch vụ.")) }
            else { AppNotices.shared.finish(id, .failed, server.lastError ?? tr("Dịch vụ chưa chạy lại được.")) }
        }
    }

    private func clean(everything: Bool) {
        Task {
            var failure = await Task.detached { () -> String in
                var buf = [CChar](repeating: 0, count: 512)
                if moc_host_clear_caches(&buf, buf.count) != 0 { return String(cString: buf) }
                return everything && moc_host_clear_cookies(&buf, buf.count) != 0 ? String(cString: buf) : ""
            }.value
            if everything {
                UIPasteboard.general.items = []
                let left = await ScriptLog.shared.clear().failed.first?.reason ?? ""
                if failure.isEmpty { failure = left }
            }
            if failure.isEmpty { AppNotices.shared.say(everything ? tr("Đã dọn xong.") : tr("Đã xoá bộ nhớ đệm.")) } else { AppNotices.shared.fail(failure) }
        }
    }

    private var addresses: [String] {
        let scheme = server.useTLS ? "https" : "http"
        var out: [String] = []
        if let ip = WebControlPanel.wifiIPv4() { out.append("\(scheme)://\(ip):\(server.port)/") }
        var name = [CChar](repeating: 0, count: 256)
        if gethostname(&name, name.count - 1) == 0 {
            let host = String(cString: name)
            if !host.isEmpty, host != "localhost" { out.append("\(scheme)://\(host.contains(".") ? host : host + ".local"):\(server.port)/") }
        }
        return out
    }
}

/// Name, version and the licences of bundled libraries.
private struct AboutScreen: View {
    var body: some View {
        Form {
            Section {
                valueRow(tr("Ứng dụng"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "XtouchPR")
                valueRow(tr("Phiên bản"), value: AppDetails.version())
                valueRow(tr("Thư mục chính"), value: AppScope.documents.path)
            } footer: { Text(tr("Nhận dạng chữ trong ảnh và chạy Lua ngay trên thiết bị.")) }
            UpdateSection()
            Section { NavigationLink(tr("Giấy phép thư viện")) { LibraryCredits() } }
        }
        .listStyle(.grouped)
        .navigationTitle(tr("Giới thiệu XtouchPR"))
    }
}
