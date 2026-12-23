import Foundation
#if canImport(Combine)
import Combine
#endif

/// Nội dung một thư mục cho trình quản lý tệp: đọc, sắp xếp, lọc đều ngoài main (ExplorerListing); lần mới huỷ lần cũ, chỉ kết quả của lần cuối được hiện.
/// Every result reaches the screen in one update, and nothing is published when nothing changed. Test: tests/explorermodel.
@MainActor final class ExplorerModel: ObservableObject {
    typealias Display = ExplorerListing.Display

    @Published private(set) var shown = ExplorerListing.Shown()
    /// Tăng mỗi lần `shown` đổi.
    @Published private(set) var stamp = 0
    /// Thành phần tương đối Documents của thư mục, theo lần đọc gần nhất.
    @Published private(set) var dir: [String]?
    @Published private(set) var total = 0
    @Published private(set) var unreadable = 0
    /// Đã có danh sách đầu tiên (chưa có thì hiện "đang tải", không phải "trống").
    @Published private(set) var ready = false
    @Published private(set) var failure = ""

    private var snapshot: ExplorerListing.Snapshot?, version = 0
    private var ordered: (version: Int, order: ExplorerListing.Order, entries: [Entry])?      // gõ chữ tìm không phải sắp xếp lại
    private var wanted: Display?
    private var loading: Task<Void, Never>?, arranging: Task<Void, Never>?
    /// `shown` ứng với đúng `snapshot` + `wanted` hiện tại (rời màn hình giữa chừng thì chưa).
    private var settled = false
    private let root: URL, early: LaunchListing

    init(root: URL = Explorer.home, early: LaunchListing = .shared) { self.root = root; self.early = early }

    func display(_ d: Display) {
        guard d != wanted else { return }
        let typing = wanted.map { $0.query != d.query } ?? false
        wanted = d
        arrange(after: typing ? 150_000_000 : 0)
    }

    func reload(_ directory: URL) {
        loading?.cancel()
        // Opening the application: the rows are there before the first frame. Coming to the front reads the folder again.
        if snapshot == nil, let first = early.take(directory) { accept(first, same: false); return }
        let old = snapshot, calm = settled, wanted = wanted, before = shown, stamp = stamp, root = root, early = snapshot == nil ? early : nil
        loading = Task { [weak self] in
            do {
                let made = try await OffMain.run { () -> (got: ExplorerListing.Arranged?, snapshot: ExplorerListing.Snapshot, same: Bool)? in
                    if let first = early?.take(directory, wait: 1) { return (first, first.snapshot, false) }
                    let s = try ExplorerListing.load(root: root, directory: directory)
                    if s == old && calm { return nil }                    // không có gì đổi: không dựng lại danh sách
                    guard let wanted else { return (nil, s, false) }
                    let a = try ExplorerListing.arranged(s, wanted)
                    return (a, s, a.shown == before)
                }
                guard let self, !Task.isCancelled else { return }
                if !self.failure.isEmpty { self.failure = "" }
                guard let made else { return }
                if let got = made.got { self.accept(got, same: made.same && self.stamp == stamp) } else { self.keep(made.snapshot); self.arrange() }
                await self.arranging?.value
            } catch {
                if !Task.isCancelled, !(error is CancellationError) { self?.failure = error.localizedDescription }
            }
        }
    }
    /// Kéo xuống để tải lại: vòng quay giữ tới khi danh sách mới hiện.
    func reloaded(_ directory: URL) async { reload(directory); await loading?.value }

    /// Rời màn hình: dừng việc đang chạy (quay lại thì tải lại).
    func cancel() { loading?.cancel(); arranging?.cancel() }

    private func keep(_ s: ExplorerListing.Snapshot) {
        snapshot = s; version += 1
        if dir != s.dir { dir = s.dir }
        if total != s.entries.count { total = s.entries.count }
        if unreadable != s.unreadable { unreadable = s.unreadable }
    }
    private func show(_ s: ExplorerListing.Shown, same: Bool) {
        settled = true
        if !ready { ready = true }
        if !same { shown = s; stamp += 1 }
    }
    private func accept(_ got: ExplorerListing.Arranged, same: Bool) {
        keep(got.snapshot)
        ordered = (version, got.display.order, got.sorted)
        guard got.display == wanted else { arrange(); return }            // the order or the search changed while the folder was read
        arranging?.cancel()
        show(got.shown, same: same)
    }

    private func arrange(after delay: UInt64 = 0) {
        arranging?.cancel()
        settled = false
        guard let snapshot, let wanted else { return }
        let version = version, old = shown, kept = ordered.flatMap { $0.version == version && $0.order == wanted.order ? $0.entries : nil }
        arranging = Task { [weak self] in
            if delay > 0 { try? await Task.sleep(nanoseconds: delay) }
            let made = try? await OffMain.run { () -> (list: [Entry], shown: ExplorerListing.Shown, same: Bool) in
                let list = try kept ?? ExplorerListing.sorted(snapshot.entries, wanted.order)
                let shown = try ExplorerListing.shown(list, hideDots: wanted.hideDots, query: wanted.query)
                return (list, shown, shown == old)
            }
            guard let self, let made, !Task.isCancelled else { return }
            self.ordered = (version, wanted.order, made.list)
            self.show(made.shown, same: made.same)
        }
    }
}
