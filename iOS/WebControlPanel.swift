import SwiftUI

// Giao diện quản lý Web Control: đặt mật khẩu (admin/viewer), chọn cổng, bật/tắt máy chủ,
// hiện URL truy cập trong LAN, ghi chú bảo mật.
struct WebControlPanel: View {
    #if os(iOS)
    @ObservedObject private var server = WebControlServer.shared
    #endif
    @AppStorage("webPort") private var webPort = 46980
    @State private var adminPw = ""
    @State private var viewerPw = ""
    @State private var hasAdmin = false
    @State private var hasViewer = false
    @State private var note = ""

    var body: some View {
        List {
            Section {
                Text(tr("Điều khiển XtouchPR từ trình duyệt trong mạng nội bộ. Truyền tải HTTP thường — chỉ dùng trên mạng tin cậy, không mở ra Internet."))
                    .font(.footnote).foregroundStyle(.secondary)
            }

            #if os(iOS)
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
                Label(tr("TLS/HTTPS cần chứng chỉ do chủ dự án cấp — hiện dùng HTTP trong LAN."), systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(tr("Web Control"))
        .onAppear(perform: reload)
    }

    #if os(iOS)
    private var passwordSection: some View {
        Section(tr("Mật khẩu")) {
            LabeledContent(tr("Admin")) {
                Text(hasAdmin ? tr("Đã đặt") : tr("Chưa đặt"))
                    .foregroundStyle(hasAdmin ? .green : .secondary)
            }
            SecureField(tr("Đặt/đổi mật khẩu admin"), text: $adminPw)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            HStack {
                Button(tr("Lưu admin")) { setPassword(adminPw, role: .admin) }
                    .disabled(adminPw.isEmpty)
                if hasAdmin {
                    Button(tr("Xoá admin"), role: .destructive) {
                        WebAuth.clearPassword(role: .admin); server.stop(); reload()
                    }
                }
            }
            Divider()
            LabeledContent(tr("Viewer (chỉ xem)")) {
                Text(hasViewer ? tr("Đã đặt") : tr("Chưa đặt"))
                    .foregroundStyle(hasViewer ? .green : .secondary)
            }
            SecureField(tr("Đặt/đổi mật khẩu viewer"), text: $viewerPw)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            HStack {
                Button(tr("Lưu viewer")) { setPassword(viewerPw, role: .viewer) }
                    .disabled(viewerPw.isEmpty)
                if hasViewer {
                    Button(tr("Xoá viewer"), role: .destructive) {
                        WebAuth.clearPassword(role: .viewer); reload()
                    }
                }
            }
            if !note.isEmpty { Text(note).font(.footnote).foregroundStyle(.secondary) }
        }
    }

    private var serverSection: some View {
        Section(tr("Máy chủ")) {
            Stepper("\(tr("Cổng")): \(webPort)", value: $webPort, in: 1024...65535)
                .disabled(server.running)
            if server.running {
                Label(tr("Đang chạy"), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                if let url = accessURL {
                    LabeledContent(tr("Địa chỉ"), value: url)
                }
                LabeledContent(tr("Phiên đang mở"), value: "\(server.activeSessions)")
                Button(tr("Dừng máy chủ"), role: .destructive) { server.stop() }
            } else {
                Button(tr("Bật máy chủ")) { server.start(port: UInt16(webPort)) }
                    .disabled(!hasAdmin)
                if !hasAdmin {
                    Text(tr("Đặt mật khẩu admin trước khi bật.")).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var accessURL: String? {
        guard let ip = WebControlPanel.wifiIPv4() else { return nil }
        return "http://\(ip):\(server.port)/"
    }

    private func setPassword(_ pw: String, role: WebRole) {
        if WebAuth.setPassword(pw, role: role) {
            note = tr("Đã lưu mật khẩu.")
            if role == .admin { adminPw = "" } else { viewerPw = "" }
        } else {
            note = tr("Không lưu được mật khẩu.")
        }
        reload()
    }

    private func reload() {
        hasAdmin = WebAuth.hasPassword(role: .admin)
        hasViewer = WebAuth.hasPassword(role: .viewer)
    }

    // Địa chỉ IPv4 LAN (ưu tiên Wi-Fi en0) để hiển thị URL. Chỉ đọc, không gửi đi đâu.
    static func wifiIPv4() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            let flags = Int32(cur.pointee.ifa_flags)
            let addr = cur.pointee.ifa_addr
            if let addr, (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING),
               (flags & IFF_LOOPBACK) == 0, addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: cur.pointee.ifa_name)
                if name == "en0" || address == nil {
                    var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count),
                                   nil, 0, NI_NUMERICHOST) == 0 {
                        let ip = String(cString: host)
                        if name == "en0" { return ip }   // ưu tiên Wi-Fi, trả ngay
                        address = ip
                    }
                }
            }
            ptr = cur.pointee.ifa_next
        }
        return address
    }
    #endif
}
