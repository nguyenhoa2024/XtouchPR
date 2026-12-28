#if os(iOS)
import SwiftUI

/// Files that are installed rather than read: applications, configuration profiles. The commands are those scripts have (app.install, profile.install), so both ways do the same.
struct PackageInstaller: View {
    let url: URL
    @State private var facts: [String: Any]?
    @State private var busy = false
    @State private var note = ""
    @State private var failed = false
    @State private var asking = false
    @State private var sharing = false
    private var kind: String { url.pathExtension.lowercased() }
    private var application: Bool { kind == "ipa" || kind == "tipa" }

    var body: some View {
        List {
            Section {
                valueRow(tr("Tên tệp"), value: url.lastPathComponent)
                if application {
                    if let f = facts {
                        fact(tr("Ứng dụng"), f["name"]); fact("ID", f["identifier"]); fact(tr("Phiên bản"), f["version"]); fact(tr("Cần iOS"), f["minimumOS"])
                        if (f["identifier"] as? String ?? "").isEmpty, let why = f["problem"] as? String, !why.isEmpty { Text(why).foregroundColor(.red) }       // not an application, or a damaged file
                    } else { ProgressView() }
                }
            }
            Section {
                if application || kind == "mobileconfig" {
                    Button(application ? tr("Cài ứng dụng") : tr("Cài hồ sơ cấu hình")) { asking = true }.disabled(busy)
                }
                Button(tr("Mở bằng ứng dụng khác…")) { sharing = true }.disabled(busy)
                if busy { HStack { Text(tr("Đang cài…")).foregroundColor(.secondary); Spacer(); ProgressView() } }
                if !note.isEmpty { Text(note).foregroundColor(failed ? .red : AppTheme.good) }
            } footer: {
                Text(application ? tr("Cài bằng TrollStore trên máy này, như lệnh app.install. Cũng mở được bằng TrollStore ở nút bên trên.")
                     : kind == "mobileconfig" ? tr("iOS hỏi lại trong Cài đặt trước khi hồ sơ có hiệu lực.") : tr("Gói .deb dành cho Sileo, Zebra hoặc Filza trên máy đã jailbreak."))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(url.lastPathComponent).navigationBarTitleDisplayMode(.inline)
        .task {
            guard application, facts == nil else { return }
            let u = url
            facts = await Task.detached(priority: .userInitiated) { WebControlServer.package(at: u) }.value
        }
        .confirmationDialog(String(format: tr("Cài “%@”?"), url.lastPathComponent), isPresented: $asking, titleVisibility: .visible) {
            Button(tr("Cài đặt")) { install() }
            Button(tr("Hủy"), role: .cancel) {}
        }
        .sheet(isPresented: $sharing) { ActivitySheet(item: url) }
    }
    @ViewBuilder private func fact(_ title: String, _ value: Any?) -> some View { if let v = value as? String, !v.isEmpty { valueRow(title, value: v) } }

    @MainActor private func install() {
        var q = ""; while url.path.contains("]" + q + "]") { q += "=" }
        busy = true; note = ""
        AutomationHost.shared.run("local ok, e = \(application ? "app" : "profile").install([\(q)[\(url.path)]\(q)]) if not ok then error(tostring(e), 0) end", label: url.lastPathComponent, viaApp: true) { ok, why in
            busy = false; failed = !ok; note = ok ? (application ? tr("Đã cài.") : tr("Đã gửi. Mở Cài đặt để xác nhận.")) : why
        }
    }
}
#endif
