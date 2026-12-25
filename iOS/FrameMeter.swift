import Foundation
import UIKit

/// Measuring a stutter on a phone without a special build. Nothing runs unless the file `log/cb_frames_go` is in the home folder when the application starts: then every frame
/// of this run is timed, and each time the application leaves the screen the late ones are written to `log/cb_frames.txt` (clock time of the frame, how long it took).
/// Late frames, not processor time, are the measure of a stutter: docs/NHAT-KY-FIX.md, 40-01.
final class FrameMeter: NSObject {
    static let shared = FrameMeter()
    private static let folder = Explorer.home.appendingPathComponent("log", isDirectory: true)
    /// Read once, with the first row of a list: the file `log/cb_menu_shared` asks for the long-press menu of the rows as one interaction for the whole list (iOS/LazyMenu.swift),
    /// to compare it with one interaction for each row.
    static let sharedMenu = FileManager.default.fileExists(atPath: folder.appendingPathComponent("cb_menu_shared").path)

    private var link: CADisplayLink?, last = 0.0, clock = 0.0, began = 0.0, frames = 0, late: [(at: Double, took: Double)] = []

    /// The look for the file is not on the way of the start: the home folder is found on another queue (LaunchListing), and this waits for it there.
    func begin() {
        DispatchQueue.global(qos: .utility).async {
            guard FileManager.default.fileExists(atPath: Self.folder.appendingPathComponent("cb_frames_go").path) else { return }
            DispatchQueue.main.async { self.start() }
        }
    }
    private func start() {
        guard link == nil else { return }
        let made = CADisplayLink(target: self, selector: #selector(tick(_:)))
        made.add(to: .main, forMode: .common); link = made
        NotificationCenter.default.addObserver(forName: Notification.Name("UIApplicationDidEnterBackgroundNotification"), object: nil, queue: .main) { [weak self] _ in self?.write() }
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        if last == 0 { clock = Date().timeIntervalSince1970 - now; began = now } else if now - last > 0.020, late.count < 4000 { late.append((clock + now, (now - last) * 1000)) }
        last = now; frames += 1
    }

    /// The time behind the screen is no late frame: the count starts again.
    private func write() {
        guard frames > 0 else { return }
        var text = String(format: "frames %d in %.1f s; gaps over 20 ms: %d, over 36 ms: %d, over 53 ms: %d, longest %.0f ms; shared menu: %@\n", frames, last - began,
                          late.count, late.filter { $0.took > 36 }.count, late.filter { $0.took > 53 }.count, late.map(\.took).max() ?? 0, Self.sharedMenu ? "yes" : "no")
        for one in late { text += String(format: "%.3f %.0f\n", one.at, one.took) }
        try? text.write(to: Self.folder.appendingPathComponent("cb_frames.txt"), atomically: true, encoding: .utf8)
        last = 0; frames = 0; late = []
    }
}
