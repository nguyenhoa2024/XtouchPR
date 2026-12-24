import SwiftUI
#if os(iOS)
import Darwin
import Security
#endif

// Giao diện quản lý Web Control: đặt mật khẩu (admin/viewer), chọn cổng, bật/tắt máy chủ,
// hiện URL truy cập trong LAN, ghi chú bảo mật.
struct WebControlPanel: View {
    #if os(iOS)
    @ObservedObject private var server = WebControlServer.shared
    #endif
    @AppStorage("webPort") private var webPort = 46980
    @AppStorage(WebControlServer.corsKey) private var allowCORS = false
    @AppStorage(LocalTrust.key) private var openLan = true
    @State private var tlsPassword = ""
    @State private var adminPw = ""
    @State private var viewerPw = ""
    @State private var hasAdmin = false
    @State private var hasViewer = false
    @State private var known = false                   // đã đọc Keychain
    @State private var note: (text: String, failed: Bool)?
    @State private var working: WebRole?               // đang lưu/xoá mật khẩu của vai trò này

    var body: some View {
        List {
            Section {
                Text(tr("Điều khiển XtouchPR từ trình duyệt trong mạng nội bộ. Chỉ dùng trên mạng tin cậy, không mở ra Internet."))
                    .font(.footnote).foregroundStyle(.secondary)
            }

            #if os(iOS)
            Section { Toggle(tr("Không cần mật khẩu trong mạng nội bộ"), isOn: $openLan).onChange(of: openLan) { _ in server.checkStreams() } } footer: {
                Text(tr("Mọi máy trong cùng Wi-Fi điều khiển được thiết bị này. Tắt khi dùng Wi-Fi lạ. Máy ngoài mạng nội bộ vẫn phải nhập mật khẩu."))
            }
            passwordSection
            serverSection
            if let err = server.lastError {
                Section { Label(err, systemImage: "exclamationmark.triangle").foregroundStyle(.red) }
            }
            #else
            Section { Text(tr("Web Control chỉ hoạt động trên iOS.")).foregroundStyle(.secondary) }
            #endif

            Section(tr("Bảo mật")) {
                Label(tr("Mật khẩu băm PBKDF2 (150k vòng), lưu trong Keychain máy này."), systemImage: "lock.shield")
                    .font(.footnote)
                Label(tr("Token phiên hết hạn sau 2 giờ; khoá đăng nhập sau 5 lần sai."), systemImage: "timer")
                    .font(.footnote)
                Label(tr("HTTP không mã hoá mật khẩu và token. Khi dùng HTTPS, hãy kiểm tra chứng chỉ trên trình duyệt."), systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .listStyle(.grouped)
        .navigationTitle(tr("Web Control"))
        #if os(iOS)
        .task { await reload() }
        #endif
    }

    #if os(iOS)
    private var passwordSection: some View {
        Section(tr("Mật khẩu")) {
            valueRow(tr("Admin")) {
                Text(!known ? "…" : hasAdmin ? tr("Đã đặt") : tr("Chưa đặt"))
                    .foregroundStyle(hasAdmin ? AppTheme.good : .secondary)
            }
            SecureField(tr("Đặt/đổi mật khẩu admin"), text: $adminPw)
                .textInputAutocapitalization(.never).mocAutocorrectionDisabled().disabled(working != nil)
            HStack {
                Button(tr("Lưu admin")) { change(.admin, to: adminPw) }
                    .disabled(adminPw.isEmpty)
                if hasAdmin { Button(tr("Xoá admin"), role: .destructive) { change(.admin, to: nil) } }
                if working == .admin { Spacer(); ProgressView().accessibilityLabel(tr("Đang xử lý")) }
            }.buttonStyle(.bordered).disabled(working != nil)
            Divider()
            valueRow(tr("Viewer (chỉ xem)")) {
                Text(!known ? "…" : hasViewer ? tr("Đã đặt") : tr("Chưa đặt"))
                    .foregroundStyle(hasViewer ? AppTheme.good : .secondary)
            }
            SecureField(tr("Đặt/đổi mật khẩu viewer"), text: $viewerPw)
                .textInputAutocapitalization(.never).mocAutocorrectionDisabled().disabled(working != nil)
            HStack {
                Button(tr("Lưu viewer")) { change(.viewer, to: viewerPw) }
                    .disabled(viewerPw.isEmpty)
                if hasViewer { Button(tr("Xoá viewer"), role: .destructive) { change(.viewer, to: nil) } }
                if working == .viewer { Spacer(); ProgressView().accessibilityLabel(tr("Đang xử lý")) }
            }.buttonStyle(.bordered).disabled(working != nil)
            if let note { Text(note.text).font(.footnote).foregroundColor(note.failed ? .red : .secondary) }
        }
    }

    private var serverSection: some View {
        Section(tr("Máy chủ")) {
            Toggle(tr("HTTPS (TLS)"), isOn: Binding(get: { server.useTLS }, set: {
                server.setUseTLS($0)
                tlsPassword = ""
            }))
            .disabled(server.running || server.starting || server.reopening)
            if server.useTLS && !server.running && !server.starting && !server.reopening {
                Text(tr("Đặt chứng chỉ và khoá riêng vào tệp webcontrol.p12 trong thư mục chính. Nhập mật khẩu tệp mỗi lần bật HTTPS."))
                    .font(.footnote)
                SecureField(tr("Mật khẩu webcontrol.p12"), text: $tlsPassword)
                    .textInputAutocapitalization(.never).mocAutocorrectionDisabled()
            }
            PortField(title: tr("Cổng"), value: $webPort).disabled(server.running || server.starting || server.reopening)
            // allow_cors của bản gốc: cho trang web ở nguồn khác gọi API (vẫn cần token đăng nhập). Mặc định TẮT.
            Toggle(tr("Cho phép CORS (trang web khác gọi API)"), isOn: $allowCORS)
            if allowCORS {
                Text(tr("Chỉ bật khi dùng công cụ web tin cậy trong mạng nội bộ; mọi API vẫn yêu cầu đăng nhập."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if server.starting || server.reopening {
                ProgressView(server.reopening ? tr("Đang mở lại cổng…") : tr("Đang khởi động…"))
                Button(tr("Huỷ")) { server.turnOff() }
            } else if server.running {
                Label(tr("Đang chạy") + (server.useTLS ? " HTTPS" : " HTTP"), systemImage: "checkmark.circle.fill").foregroundStyle(AppTheme.good)
                if let url = accessURL {
                    valueRow(tr("Địa chỉ"), value: url)
                }
                valueRow(tr("Phiên đang mở"), value: "\(server.activeSessions)")
                Text(tr("Máy chủ vẫn chạy khi bạn chuyển sang ứng dụng khác hoặc đóng XtouchPR. Khi XtouchPR đang mở, màn hình được giữ sáng."))
                    .font(.footnote).foregroundStyle(.secondary)
                Button(tr("Dừng máy chủ"), role: .destructive) { server.turnOff() }
            } else {
                Button(tr("Bật máy chủ")) {
                    guard let port = UInt16(exactly: webPort), port >= 1024 else {
                        webPort = 46980
                        return
                    }
                    server.start(port: port, tlsPassword: tlsPassword)
                    tlsPassword = ""
                }
                    .disabled(!hasAdmin && !openLan)
                if known && !hasAdmin && !openLan {
                    Text(tr("Đặt mật khẩu admin trước khi bật.")).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var accessURL: String? {
        guard let ip = WebControlPanel.wifiIPv4() else { return nil }
        let scheme = server.useTLS ? "https" : "http"
        return "\(scheme)://\(ip):\(server.port)/"
    }

    /// Lưu (nil = xoá) mật khẩu ở luồng nền, mỗi lúc một thao tác. Rời màn hình không huỷ: đã bấm thì phải tới Keychain. Chỉ dừng máy chủ khi mật khẩu
    /// admin đã thật sự bị xoá.
    private func change(_ role: WebRole, to password: String?) {
        guard working == nil else { return }
        working = role
        note = nil
        Task { @MainActor in
            let status = await WebAuth.perform { password.map { WebAuth.setPassword($0, role: role) } ?? WebAuth.clearPassword(role: role) }
            let ok = status == errSecSuccess
            if ok {
                server.endSessions(role)
                if password == nil { if role == .admin, !openLan { server.stop() } }              // without a password the local network still gets in, if it may
                else if role == .admin { adminPw = "" } else { viewerPw = "" }
                note = (password == nil ? tr("Đã xoá mật khẩu.") : tr("Đã lưu mật khẩu."), false)
            } else {
                note = ((password == nil ? tr("Không xoá được mật khẩu.") : tr("Không lưu được mật khẩu.")) + " " + WebAuth.reason(status), true)
            }
            await reload()
            working = nil
        }
    }

    @MainActor private func reload() async {
        let have = await WebAuth.perform { (admin: WebAuth.hasPassword(role: .admin), viewer: WebAuth.hasPassword(role: .viewer)) }
        hasAdmin = have.admin
        hasViewer = have.viewer
        known = true
    }

    nonisolated static func wifiIPv4() -> String? { interface(wifiOnly: false)?.ip }
    /// Địa chỉ + mặt nạ mạng của Wi-Fi (en0) — quét thiết bị trong LAN.
    nonisolated static func wifiInterface() -> (ip: String, mask: String)? { interface(wifiOnly: true) }

    // Địa chỉ IPv4 LAN (ưu tiên Wi-Fi en0). Chỉ đọc, không gửi đi đâu.
    private nonisolated static func interface(wifiOnly: Bool) -> (ip: String, mask: String)? {
        var address: (ip: String, mask: String)?
        func text(_ a: UnsafeMutablePointer<sockaddr>?) -> String? {
            guard let a, a.pointee.sa_family == UInt8(AF_INET) else { return nil }
            return a.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { LanAddress.string(UInt32(bigEndian: $0.pointee.sin_addr.s_addr)) }
        }
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            let flags = Int32(bitPattern: cur.pointee.ifa_flags)
            let addr = cur.pointee.ifa_addr
            if let addr, let interfaceName = cur.pointee.ifa_name, (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING),
               (flags & IFF_LOOPBACK) == 0, addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: interfaceName)
                if name == "en0" || (address == nil && !wifiOnly), let ip = text(addr) {
                    let found = (ip: ip, mask: text(cur.pointee.ifa_netmask) ?? "255.255.255.0")
                    if name == "en0" { return found }   // ưu tiên Wi-Fi, trả ngay
                    address = found
                }
            }
            ptr = cur.pointee.ifa_next
        }
        return address
    }
    #endif
}

/// Port field: type the number or use −/+. Values outside 1024…65535 are rejected, the old one stays.
struct PortField: View {
    let title: String
    @Binding var value: Int
    @State private var text = ""
    @FocusState private var focused: Bool
    private static let range = 1024 ... 65535
    private var typed: Int? { Int(text).flatMap { Self.range.contains($0) ? $0 : nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).lineLimit(1).minimumScaleFactor(0.8).layoutPriority(1)
                TextField("1024–65535", text: $text).keyboardType(.numberPad).multilineTextAlignment(.trailing).focused($focused).accessibilityLabel(title)
                    .toolbar { ToolbarItemGroup(placement: .keyboard) { if focused { Spacer(); Button(tr("Xong")) { focused = false } } } }       // the number pad has no Return key
                Stepper(title, value: $value, in: Self.range).labelsHidden()
            }
            if focused, typed == nil { Text(tr("Cổng phải là số từ 1024 đến 65535.")).font(.footnote).foregroundColor(.red) }
        }
        .onAppear { text = String(value) }
        .onChange(of: text) { _ in if focused, let n = typed, n != value { value = n } }
        .onChange(of: value) { n in if !focused || typed != n { text = String(n) } }
        .onChange(of: focused) { on in if !on { text = String(value) } }
    }
}
