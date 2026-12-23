import Foundation

/// The folder the application opens with, read on another thread while UIKit is still starting: the first frame already has its rows. A listing kept on disk from the last time
/// would not be faster, decoding it takes as long as reading the folder (tests/explorermodel).
final class LaunchListing {
    static let shared = LaunchListing()
    private let done = NSCondition()
    private var reading = false, folder: URL?, found: ExplorerListing.Arranged?

    /// The questions are asked on the other thread: the first use of the home folder checks and creates folders, the first use of the settings loads them. Returns at once.
    func begin(root: @escaping @Sendable () -> URL, folder: @escaping @Sendable () -> URL, display: @escaping @Sendable () -> ExplorerListing.Display) {
        done.lock(); reading = true; done.unlock()
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let dir = folder(), got = (try? ExplorerListing.load(root: root(), directory: dir)).flatMap { try? ExplorerListing.arranged($0, display()) }
            done.lock(); self.folder = dir; found = got; reading = false; done.broadcast(); done.unlock()
        }
    }

    /// The listing of `folder`, given out once. nil = none, or not ready within `wait` seconds.
    func take(_ folder: URL, wait: Double = 0) -> ExplorerListing.Arranged? {
        done.lock(); defer { done.unlock() }
        let limit = Date().addingTimeInterval(wait)
        while reading, wait > 0, done.wait(until: limit) {}
        guard !reading, let got = found, self.folder == folder else { return nil }
        found = nil
        return got
    }
}

extension ExplorerListing.Display {
    /// As chosen in the settings (same keys and defaults as Explorer).
    static func saved(_ d: UserDefaults = .standard) -> ExplorerListing.Display {
        let order = ExplorerListing.Order(field: d.object(forKey: "sort") as? Int ?? Sample.sort, descending: d.object(forKey: "desc") as? Bool ?? Sample.descending)
        return .init(order: order, hideDots: d.object(forKey: "dots") as? Bool ?? Sample.hideDots, query: "")
    }
}
