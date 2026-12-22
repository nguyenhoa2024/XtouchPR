import SwiftUI

// Bảng điều khiển XXTouch từ xa: kết nối tới engine thật của người dùng, xem trạng thái,
// chọn/chạy/dừng script. Không tự động hóa trong Moc; mọi hành vi do XXTouch thực hiện.
struct RemoteControl: View {
    @StateObject private var client = XXTouchClient()
    @AppStorage("xxtHost") private var savedHost = ""     // chỉ lưu địa chỉ máy, không lưu định danh thiết bị
    @AppStorage("xxtPort") private var savedPort = 46952
    @Environment(\.scenePhase) private var phase
    @State private var hostField = ""
    @State private var restored = false
    @State private var showIdentifiers = false

    var body: some View {
        List {
            connectionSection
            if let err = client.lastError { Section { failure(err) } }
            if client.connected, let s = client.state {
                statusSection(s)
                scriptSection
                identifierSection(s.system)
            }
        }
        .navigationTitle(tr("Điều khiển"))
        .onAppear {
            guard !restored else { return }
            restored = true
            hostField = savedHost
            client.host = savedHost
            client.port = (1...65535).contains(savedPort) ? savedPort : 46952
        }
        .onChange(of: hostField) { client.edited($0) }
        // Chỉ hỏi trạng thái khi màn hình đang hiện: quay lại thì hỏi ngay, rời đi hoặc ứng dụng vào nền thì huỷ.
        .task(id: client.connected && phase == .active) {
            if client.connected && phase == .active { await client.watch() }
        }
    }

    private func failure(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
    }

    private var connectionSection: some View {
        Section(tr("Kết nối thiết bị")) {
            TextField(tr("Địa chỉ IP (vd 192.168.1.10)"), text: $hostField)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .keyboardType(.URL)
            Stepper(tr("Cổng") + ": " + String(client.port), value: $client.port, in: 1...65535)
            Button {
                connect()
            } label: {
                HStack {
                    Label(client.connected ? tr("Kết nối lại") : tr("Kết nối"),
                          systemImage: "antenna.radiowaves.left.and.right")
                    if client.busy { Spacer(); ProgressView() }
                }
            }
            .disabled(client.busy || hostField.trimmingCharacters(in: .whitespaces).isEmpty)
            if client.connected {
                Label(tr("Đã kết nối"), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            }
        }
    }

    private func statusSection(_ s: XXTDeviceState) -> some View {
        Section(tr("Trạng thái")) {
            row(tr("Thiết bị"), s.system.name)
            row(tr("Hệ điều hành"), "\(s.system.os) \(s.system.version)")
            row(tr("Màn hình"), "\(s.system.scrw)×\(s.system.scrh)")
            row(tr("Pin"), String(format: "%.0f%%", s.system.battery * 100))
            row(tr("Phiên bản XXTouch"), s.app.version)
            row(tr("License"), s.app.license)
            HStack {
                Text(tr("Script"))
                Spacer()
                if s.script.running {
                    Label(s.script.paused ? tr("Tạm dừng") : tr("Đang chạy"),
                          systemImage: s.script.paused ? "pause.circle" : "play.circle")
                        .foregroundStyle(s.script.paused ? .orange : .green)
                } else {
                    Label(tr("Rảnh"), systemImage: "moon.zzz").foregroundStyle(.secondary)
                }
            }
        }
    }

    private var scriptSection: some View {
        Section(tr("Script")) {
            Button {
                Task { await client.refreshScripts(withState: true) }
            } label: {
                HStack {
                    Label(tr("Tải lại danh sách"), systemImage: "arrow.clockwise")
                    if client.loadingScripts { Spacer(); ProgressView().accessibilityLabel(tr("Đang xử lý")) }
                }
            }
                .disabled(client.busy || client.loadingScripts)
            if let err = client.scriptsError { failure(err) }

            if client.scripts.isEmpty {
                if client.scriptsLoaded { Text(tr("Chưa có script nào")).foregroundStyle(.secondary) }
            } else {
                ForEach(client.scripts, id: \.self) { name in
                    Button {
                        Task { await client.select(name) }
                    } label: {
                        HStack {
                            Image(systemName: name == client.selected ? "largecircle.fill.circle" : "circle")
                            Text(name)
                            Spacer()
                        }
                    }.disabled(client.busy)
                }
                if client.hiddenScripts > 0 {
                    Text(String(format: tr("Còn %ld script không hiện trong danh sách."), client.hiddenScripts)).font(.footnote).foregroundStyle(.secondary)
                }
            }

            let running = client.state?.script.running ?? false
            let paused = client.state?.script.paused ?? false
            HStack {
                Button { Task { await client.run() } } label: {
                    Label(tr("Chạy"), systemImage: "play.fill")
                }.buttonStyle(.borderedProminent).disabled(client.busy || client.selected.isEmpty || running)
                Button { Task { await client.stop() } } label: {
                    Label(tr("Dừng"), systemImage: "stop.fill")
                }.buttonStyle(.bordered).tint(.red).disabled(client.busy || !running)
                if running && !paused {
                    Button { Task { await client.pause() } } label: {
                        Label(tr("Tạm dừng"), systemImage: "pause.fill")
                    }.buttonStyle(.bordered).disabled(client.busy)
                } else if paused {
                    Button { Task { await client.resume() } } label: {
                        Label(tr("Tiếp tục"), systemImage: "playpause.fill")
                    }.buttonStyle(.bordered).disabled(client.busy)
                }
            }.lineLimit(1).minimumScaleFactor(0.7)
            if let err = client.commandError { failure(err) }
        }
    }

    // Định danh thiết bị là bí mật device-local: ẩn mặc định, chỉ hiện khi người dùng tự mở.
    private func identifierSection(_ sys: XXTDeviceState.System) -> some View {
        Section(tr("Định danh thiết bị")) {
            Toggle(tr("Hiện định danh (nhạy cảm)"), isOn: $showIdentifiers)
            if showIdentifiers {
                row("UDID", sys.udid)
                row("Serial", sys.sn)
                row("IP", sys.ip)
                Text(tr("Chỉ hiển thị trên máy; XtouchPR không lưu, không gửi đi."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v.isEmpty ? "—" : v).foregroundStyle(.secondary) }
    }

    private func connect() {
        guard let n = XXTouchClient.normalize(host: hostField) else { client.reject(.badURL); return }
        client.host = n.host
        if let p = n.port { client.port = p }
        hostField = n.host                       // cổng gõ kèm địa chỉ đã chuyển xuống ô Cổng
        savedHost = n.host
        savedPort = client.port
        Task { await client.connect() }
    }
}
