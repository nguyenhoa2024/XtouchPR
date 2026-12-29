#if os(iOS)
import SwiftUI
import UIKit

/// "Kiểm tra cập nhật": what the release script put beside the download (scripts/release/release-tipa.sh). TrollStore installs; this application only says that there is something new.
@MainActor final class AppUpdate: ObservableObject {
    static let shared = AppUpdate()
    struct Release: Decodable, Equatable { let versionName: String, cfBundleVersion: String, url: String, size: Int64 }
    enum State: Equatable { case unknown, asking, latest, newer(Release), failed(String) }
    @Published private(set) var state = State.unknown
    private static let asked = "updateAsked"
    private static var address: URL? { (Bundle.main.object(forInfoDictionaryKey: "MocUpdateURL") as? String).flatMap(UpdatePackage.trusted) }
    static var possible: Bool { address != nil }

    var newer: Release? { if case .newer(let r) = state { return r }; return nil }
    /// Once a day, unseen: nothing is said when it does not work.
    func quietly() async {
        guard Self.possible, state == .unknown, Date().timeIntervalSince1970 - UserDefaults.standard.double(forKey: Self.asked) > 86_400 else { return }
        await check()
        if case .failed = state { state = .unknown }
    }
    func check() async {
        guard let url = Self.address, state != .asking else { return }
        state = .asking
        do {
            let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12))
            guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https" else { throw URLError(.badServerResponse) }
            let r = try JSONDecoder().decode(Release.self, from: data)
            guard UpdatePackage.trusted(r.url) != nil else { throw URLError(.badURL) }
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.asked)
            let info = Bundle.main.infoDictionary ?? [:], mine = info["CFBundleShortVersionString"] as? String ?? "", build = info["CFBundleVersion"] as? String ?? ""
            let order = UpdatePackage.compare(mine, r.versionName)
            state = order < 0 || order == 0 && UpdatePackage.compare(build, r.cfBundleVersion) < 0 ? .newer(r) : .latest
        } catch { state = .failed(error.localizedDescription) }
    }
}

struct UpdateSection: View {
    @ObservedObject private var update = AppUpdate.shared
    var body: some View {
        if AppUpdate.possible {
            Section(tr("Cập nhật")) {
                switch update.state {
                case .unknown: EmptyView()
                case .asking: HStack { Text(tr("Đang kiểm tra…")).foregroundColor(.secondary); Spacer(); ProgressView() }
                case .latest: Label(tr("Đang dùng bản mới nhất."), systemImage: "checkmark.circle").foregroundColor(AppTheme.good)
                case .failed(let why): Text(why).font(.footnote).foregroundColor(.red)
                case .newer(let r):
                    valueRow(tr("Có bản mới"), value: "\(r.versionName) · " + ByteCountFormatter.string(fromByteCount: r.size, countStyle: .file))
                    Button(tr("Chép liên kết và mở TrollStore")) {
                        UIPasteboard.general.string = r.url
                        DispatchQueue.global(qos: .userInitiated).async {
                            if moc_sys_open_app("com.opa334.TrollStore") != 0 { DispatchQueue.main.async { AppNotices.shared.fail(tr("Không mở được TrollStore. Liên kết đã được chép.")) } }
                        }
                    }
                    Text(tr("Trong TrollStore: bấm dấu +, chọn “Install from URL”, dán liên kết. Script đang chạy sẽ dừng khi mở bản mới.")).font(.footnote).foregroundColor(.secondary)
                }
                Button(tr("Kiểm tra cập nhật")) { Task { await update.check() } }.disabled(update.state == .asking)
            }
        }
    }
}
#endif
