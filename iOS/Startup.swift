import Foundation
import UIKit

/// Order of work when the application opens. Until its first screen is drawn the main thread builds that screen and does nothing else. What can wait is handed over here and starts
/// afterwards, one piece after the other: an iPhone 6s has two cores and one of them draws.
@MainActor final class Startup: NSObject {
    static let shared = Startup()
    private var waiting: [() -> Void] = [], rest: [@Sendable () -> Void] = []
    private var link: CADisplayLink?, frames = 0
    private var started = false, done = false

    /// `rest`: work for a thread of low priority, after everything given to `later`.
    func begin(rest: [@Sendable () -> Void]) {
        self.rest = rest
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.start() }                     // woken in the background there is no screen to wait for
    }
    /// Work for the main thread that the first screen does not need. At once when the application is already open.
    func later(_ work: @escaping () -> Void) { if done { work() } else { waiting.append(work) } }

    /// The first screen has its content; it is drawn when the display has asked for the next picture.
    func screenShown() {
        guard link == nil, frames == 0 else { return }
        LaunchClock.mark("list")
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
    }
    @objc private func tick() {
        frames += 1
        guard frames == 2 else { return }
        link?.invalidate(); link = nil
        LaunchClock.mark("frame")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.start() }
    }
    private func start() { if !started { started = true; next() } }
    private func next() {
        guard !waiting.isEmpty else {
            done = true
            let steps = rest
            rest = []
            DispatchQueue.global(qos: .utility).async { for step in steps { step() }; LaunchClock.mark("rest") }
            return
        }
        waiting.removeFirst()()
        DispatchQueue.main.async { self.next() }                                                 // touches are handled in between
    }
}

/// When the application reached each step of opening, in milliseconds after the process was started. `/api/status` shows it as "launch" (tests/device/launch_probe.md).
enum LaunchClock {
    private static let lock = NSLock()
    private static var marks: [String: Int] = [:]
    static func mark(_ step: String) {
        let ms = Int(moc_process_age() * 1000)
        lock.lock(); if marks[step] == nil { marks[step] = ms }; lock.unlock()
    }
    static var all: [String: Int] { lock.lock(); defer { lock.unlock() }; return marks }
}
