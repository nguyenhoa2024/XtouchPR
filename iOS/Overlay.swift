import UIKit

/// A window that SpringBoard draws above every application, for a toast while another application is in front. Never takes touches.
enum Overlay {
    private static var window: UIWindow?

    /// Main thread. nil: the system does not host windows of this app.
    static func surface() -> UIView? {
        if let window { return window.rootViewController?.view }
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.windowScene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        w.windowLevel = UIWindow.Level(rawValue: 10_000_000)
        w.backgroundColor = .clear
        w.rootViewController = UIViewController()
        w.rootViewController?.view.backgroundColor = .clear
        w.isUserInteractionEnabled = false
        w.isHidden = false
        guard moc_sys_host_window(Unmanaged.passUnretained(w).toOpaque(), 10_000_000) == 0 else { w.isHidden = true; return nil }
        window = w
        return w.rootViewController?.view
    }
    /// The app is in front again: its own windows are visible.
    static func hide() { window?.isHidden = true; window = nil }
}
