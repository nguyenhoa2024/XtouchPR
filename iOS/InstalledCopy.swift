import Foundation

/// The program file this process was started from, against the one that is installed now. TrollStore ends the application before it puts a new version in place; seen once on 24 Dec 2026: the old
/// process lived on, and the application went on with the code of the old version although the new one was installed.
struct InstalledCopy {
    let path: String
    private let started: String?

    init(path: String) { self.path = path; started = Self.mark(path).mark }
    static let current = InstalledCopy(path: Bundle.main.executablePath ?? "")

    /// Another file than at the start, or none any more. A file that cannot be looked at says nothing.
    var replaced: Bool {
        guard let started else { return false }
        let now = Self.mark(path)
        return now.gone || now.mark != nil && now.mark != started
    }

    private static func mark(_ path: String) -> (mark: String?, gone: Bool) {
        var s = stat()
        guard !path.isEmpty, lstat(path, &s) == 0 else { return (nil, !path.isEmpty && errno == ENOENT) }
        #if os(Linux)
        let t = s.st_mtim
        #else
        let t = s.st_mtimespec
        #endif
        return ("\(s.st_dev) \(s.st_ino) \(s.st_size) \(t.tv_sec) \(t.tv_nsec)", false)
    }
}

#if os(iOS)
import SwiftUI

/// Asks to close an application that still runs the old version. Looked at each time it comes to the front.
struct UpdatedAlert: ViewModifier {
    @Environment(\.scenePhase) private var phase
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .onChange(of: phase) { p in if p == .active, InstalledCopy.current.replaced { shown = true } }
            .alert(tr("Đã cài bản mới"), isPresented: $shown) {
                Button(tr("Đóng ứng dụng")) {
                    // A script lets go of the screen first: a finger it holds down would stay there.
                    let host = AutomationHost.shared, busy = host.running && !ServiceClient.linked            // a script of the service ends first, then the service changes to the new version
                    if busy { host.requestStop() }
                    DispatchQueue.main.asyncAfter(deadline: .now() + (busy ? 0.7 : 0)) { exit(0) }
                }
                Button(tr("Để sau"), role: .cancel) {}
            } message: {
                Text(verbatim: tr("Ứng dụng vẫn đang chạy bản cũ. Hãy đóng rồi mở lại để dùng bản mới. Script đang chạy sẽ dừng."))
            }
    }
}
#endif
