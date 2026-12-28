import SwiftUI

/// Thông báo ngắn ở cuối màn hình cho việc chạy nền không thuộc màn hình nào: nhận tệp từ ứng dụng khác, bản nháp không giữ được. Xong thì tự ẩn; lỗi thì ở lại tới khi
/// người dùng đóng.
@MainActor final class AppNotices: ObservableObject {
    enum Kind: Equatable { case running, done, failed }
    struct Notice: Identifiable, Equatable { let id: UUID; var kind: Kind, text: String }
    static let shared = AppNotices()
    @Published private(set) var items: [Notice] = []

    func begin(_ text: String) -> UUID {
        if ServiceProcess.on { return UUID() }
        let n = Notice(id: UUID(), kind: .running, text: text)
        items.append(n)
        return n.id
    }

    func finish(_ id: UUID, _ kind: Kind, _ text: String) {
        if ServiceProcess.on { if kind == .failed { AutomationHost.shared.appendLog("⛔︎ " + text) }; MocToast.show(text, orien: 0); return }          // the service has no screen of its own
        if let i = items.firstIndex(where: { $0.id == id }) { items[i].kind = kind; items[i].text = text } else { items.append(Notice(id: id, kind: kind, text: text)) }
        // Lỗi dồn lại quá nhiều: bỏ lỗi cũ nhất, giữ việc đang chạy.
        while items.count > 5, let i = items.firstIndex(where: { $0.kind != .running }) { items.remove(at: i) }
        UIAccessibility.post(notification: .announcement, argument: text)
        guard kind == .done else { return }
        Task { try? await Task.sleep(nanoseconds: 4_000_000_000); dismiss(id) }
    }
    /// Said once: the home folder moved to the original location and the files of an earlier version are still in the old one. Nothing is moved or deleted.
    func homeMoved(from old: URL, to new: URL) {
        let key = "homeMovedShown"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        fail(String(format: tr("Thư mục chính nay là “%@”. Tệp của bản trước vẫn còn nguyên ở “%@”; đưa sang bằng Tạo mới → Duyệt…."), new.path, old.path))
    }
    func fail(_ text: String) { finish(UUID(), .failed, text) }
    /// A short confirmation that can be seen wherever the screen is scrolled to. Takes the place of the one before.
    func say(_ text: String) { items.removeAll { $0.kind == .done }; finish(UUID(), .done, text) }
    func dismiss(_ id: UUID) { items.removeAll { $0.id == id } }

    /// "Mở bằng XtouchPR": quyền đọc tệp giữ tới khi chép xong; chép ngoài main; kết quả luôn hiện ra và thư mục đang xem được tải lại.
    func receive(_ url: URL) {
        guard url.isFileURL else { return }
        // Into the list the app opens with: in the home folder nobody would look for it.
        let scoped = url.startAccessingSecurityScopedResource(), name = url.lastPathComponent, folder = Explorer.scripts, inbox = AppScope.inbox ?? Explorer.home.appendingPathComponent("Inbox", isDirectory: true)
        let id = begin(String(format: tr("Đang nhận “%@”…"), name))
        Task {
            let got = await Task.detached(priority: .userInitiated) { Result {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                return try IncomingDocument.store(url, into: folder, inbox: inbox)
            } }.value
            if scoped { url.stopAccessingSecurityScopedResource() }
            switch got {
            case .success(let saved):
                finish(id, .done, String(format: tr("Đã lưu “%@” vào “Script của tôi”."), saved.lastPathComponent))
                FolderEvents.post(folder)
            case .failure(let e):
                finish(id, .failed, String(format: tr("Không nhận được “%@”: %@"), name, e.localizedDescription))
                AutomationHost.shared.appendLog("⛔︎ " + e.localizedDescription)
            }
        }
    }
}

extension View {
    /// For a sheet that gives notices: it covers those at the bottom of the main screen.
    func showsNotices() -> some View { overlay(alignment: .bottom) { NoticeStack(notices: AppNotices.shared) } }
}

struct NoticeStack: View {
    @ObservedObject var notices: AppNotices

    var body: some View {
        VStack(spacing: 8) { ForEach(notices.items) { row($0) } }
            .frame(maxWidth: 520)
            .padding(.horizontal, 12)
            .padding(.bottom, 56)                       // không che thanh tab
            .animation(.default, value: notices.items)
    }

    private func row(_ n: AppNotices.Notice) -> some View {
        HStack(spacing: 10) {
            switch n.kind {
            case .running: ProgressView()
            case .done: Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
            case .failed: Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
            }
            Text(verbatim: n.text).font(.footnote).lineLimit(4).frame(maxWidth: .infinity, alignment: .leading)
            if n.kind != .running {
                Button { notices.dismiss(n.id) } label: { Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(Rectangle()) }
                    .foregroundColor(.secondary).accessibilityLabel(tr("Đóng"))
            }
        }
        .padding(.leading, 14).padding(.trailing, n.kind == .running ? 14 : 2)
        .frame(minHeight: 48)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.secondary.opacity(0.25)))
        .accessibilityElement(children: .contain)
    }
}
