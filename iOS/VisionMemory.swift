#if os(iOS)
import UIKit

/// Vision keeps a model for every language and level it has read with, 50 to 110 MB each, until the process ends. The original runs each script in a process of its own; here they are given
/// back when scripts are over. Measured on an iPhone 6s: 196 MB before, 41 MB after, and the next recognition takes 0.2 s longer. Safe while another thread reads text.
/// The same for the language of Tesseract that was read last (4 MB for English, 80 for Chinese).
enum VisionMemory {
    private static let pause: TimeInterval = 20, enough = 90.0 * 1_048_576
    private static var due: DispatchWorkItem?
    private static let warnings: Void = {
        NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { _ in giveBack() }
    }()

    /// Main thread. The next script may follow at once: nothing happens before a pause.
    static func scriptEnded() {
        _ = warnings
        due?.cancel()
        let work = DispatchWorkItem { due = nil; if !AutomationHost.shared.running { giveBack() } }
        due = work
        DispatchQueue.main.asyncAfter(deadline: .now() + pause, execute: work)
    }
    private static func giveBack() {
        DispatchQueue.global(qos: .utility).async {
            moc_tess_release()
            guard moc_sys_memory(getpid()) > enough else { return }
            let session = Selector(("globalSession")), free = Selector(("releaseCachedResources"))
            guard let kind = NSClassFromString("VNSession") as? NSObject.Type, kind.responds(to: session), let one = kind.perform(session)?.takeUnretainedValue() as? NSObject, one.responds(to: free) else { return }
            _ = one.perform(free)
        }
    }
}
#endif
