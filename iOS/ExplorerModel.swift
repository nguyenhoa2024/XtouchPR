import SwiftUI

/// Nội dung một thư mục cho trình quản lý tệp: đọc, sắp xếp, lọc đều ngoài main (ExplorerListing); lần mới huỷ lần cũ, chỉ kết quả của lần cuối được hiện.
@MainActor final class ExplorerModel: ObservableObject {
    struct Display: Equatable { var order: ExplorerListing.Order, hideDots: Bool, query: String }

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

    func display(_ d: Display) {
        guard d != wanted else { return }
        let typing = wanted.map { $0.query != d.query } ?? false
        wanted = d
        arrange(after: typing ? 150_000_000 : 0)
    }

    func reload(_ directory: URL) {
        loading?.cancel()
        let old = snapshot
        loading = Task { [weak self] in
            do {
                let (snap, same) = try await OffMain.run { () -> (ExplorerListing.Snapshot, Bool) in
                    let s = try ExplorerListing.load(root: Explorer.home, directory: directory)
                    return (s, s == old)
                }
                guard let self, !Task.isCancelled else { return }
                self.failure = ""
                if same && self.settled { return }                  // không có gì đổi: không dựng lại danh sách
                if !same {
                    self.snapshot = snap; self.version += 1
                    self.dir = snap.dir; self.total = snap.entries.count; self.unreadable = snap.unreadable
                }
                self.arrange()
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
            self.settled = true
            if !self.ready { self.ready = true }
            if !made.same { self.shown = made.shown; self.stamp += 1 }
        }
    }
}
