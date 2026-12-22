import Foundation

/// Bố cục nhiều cột cho iPad — phần TÍNH TOÁN thuần (test trên Linux: tests/splitlayout). SwiftUI vẽ theo ở iOS/AdaptiveShell.swift.
///
/// iPad rộng: [mục chức năng | danh sách tệp | nội dung tệp]. iPad hẹp (Slide Over / chia nửa): một cột — danh sách, hoặc
/// nội dung khi đang mở tệp. iPhone: không dùng (giữ TabView + đẩy màn hình như cũ).
struct SplitLayout: Equatable {
    var sidebar: Double      // 0 = ẩn cột mục chức năng (thanh tab ở dưới hiện lại)
    var list: Double         // cột danh sách tệp
    var detail: Double       // cột nội dung

    var hidesTabBar: Bool { sidebar > 0 }
    /// Đủ chỗ hiện CÙNG LÚC danh sách và nội dung.
    var isSplit: Bool { list > 0 && detail > 0 }

    static let sidebarWidth = 216.0
    static let minList = 300.0, maxList = 400.0, minDetail = 360.0
    static let separator = 1.0

    /// `regular`: horizontalSizeClass == .regular. `open`: đang có tệp mở ở cột nội dung.
    static func make(width: Double, regular: Bool, sidebarHidden: Bool, open: Bool) -> SplitLayout {
        let w = width.isFinite ? max(0, width) : 0
        guard regular, w >= minList + separator + minDetail else {
            return open ? SplitLayout(sidebar: 0, list: 0, detail: w) : SplitLayout(sidebar: 0, list: w, detail: 0)
        }
        let room = w - separator
        let side = !sidebarHidden && w >= sidebarWidth + separator * 2 + minList + minDetail ? sidebarWidth : 0
        let rest = room - (side > 0 ? side + separator : 0)
        let list = min(maxList, max(minList, (rest * 0.36).rounded()))
        return SplitLayout(sidebar: side, list: list, detail: rest - list)
    }

    /// Chỗ có đủ để hiện cột mục chức năng (nút ẩn/hiện chỉ có nghĩa khi đủ).
    static func canShowSidebar(width: Double, regular: Bool) -> Bool {
        make(width: width, regular: regular, sidebarHidden: false, open: false).sidebar > 0
    }
}

/// Tệp đang mở ở cột nội dung + bảo vệ chỉnh sửa chưa lưu. Logic thuần, `DetailRouter` (Combine) chỉ bọc lại.
struct DetailState: Equatable {
    struct Item: Equatable {
        var url: URL
        var viewer: String?          // OpenWith.Viewer.rawValue; nil = trình mặc định theo đuôi
        var token: Int               // đổi mỗi lần MỞ (không đổi khi tệp đổi tên) — khoá nhận dạng khung nhìn
    }
    enum Request: Equatable { case open(URL, String?), close }

    private(set) var item: Item?
    private(set) var dirty = false
    private(set) var pending: Request?      // chờ người dùng xác nhận bỏ thay đổi
    private var next = 0

    private mutating func perform(_ r: Request) {
        dirty = false
        pending = nil
        switch r {
        case .open(let url, let viewer): next += 1; item = Item(url: url, viewer: viewer, token: next)
        case .close: item = nil
        }
    }

    /// Mở tệp khác / đóng: đang có thay đổi chưa lưu -> chờ xác nhận (trả false). Mở lại đúng tệp + trình đang mở -> không làm gì.
    @discardableResult
    mutating func request(_ r: Request) -> Bool {
        if case .open(let url, let viewer) = r, let item, item.url == url, item.viewer == viewer { pending = nil; return true }
        if case .close = r, item == nil { pending = nil; return true }
        if dirty { pending = r; return false }
        perform(r)
        return true
    }

    /// `asked`: yêu cầu lúc hộp xác nhận hiện lên — SwiftUI có thể đặt isPresented = false (-> cancel()) TRƯỚC khi gọi nút.
    mutating func confirmDiscard(_ asked: Request? = nil) { if let p = asked ?? pending { perform(p) } }
    mutating func cancel() { pending = nil }

    /// Khung nhìn báo trạng thái chưa lưu; báo cáo của khung đã thay (token cũ) bị bỏ qua.
    mutating func report(dirty value: Bool, token: Int) { if item?.token == token { dirty = value } }

    /// Tệp (hoặc thư mục chứa nó) đổi tên/di chuyển: giữ NGUYÊN khung nhìn và chỉnh sửa, chỉ đổi đường dẫn để lưu đúng chỗ.
    mutating func moved(from old: URL, to new: URL) {
        guard let cur = item else { return }
        let a = cur.url.standardizedFileURL.path, o = old.standardizedFileURL.path
        if a == o { item?.url = new; return }
        if let tail = PathBytes.inside(a, o) { item?.url = new.appendingPathComponent(tail) }
    }

    /// Xoá `url` có làm mất chỉnh sửa chưa lưu của tệp đang mở không — giao diện phải hỏi rõ TRƯỚC khi xoá.
    func loses(_ url: URL) -> Bool {
        guard dirty, let cur = item else { return false }
        let a = cur.url.standardizedFileURL.path, o = url.standardizedFileURL.path
        return a == o || PathBytes.inside(a, o) != nil
    }

    /// Tệp (hoặc thư mục chứa nó) bị xoá: đóng. Trả true nếu có chỉnh sửa chưa lưu bị mất theo.
    @discardableResult
    mutating func removed(_ url: URL) -> Bool {
        guard let cur = item else { return false }
        let a = cur.url.standardizedFileURL.path, o = url.standardizedFileURL.path
        guard a == o || PathBytes.inside(a, o) != nil else { return false }
        let lost = dirty
        perform(.close)
        return lost
    }
}

/// Mục chức năng của ứng dụng — cùng thứ tự ở thanh tab (iPhone), cột trái (iPad) và menu Web Control (PC).
enum AppSection: Int, CaseIterable, Identifiable {
    case files, studio, journal, remote, automation, schedule, settings, more
    /// iPad sidebar. iPhone: tabs files, studio, automation, settings, more; the other three are inside "More".
    static let allCases: [AppSection] = [.files, .studio, .journal, .remote, .automation, .schedule, .settings]
    var id: Int { rawValue }
    /// Khoá bản địa hoá của tên mục.
    var titleKey: String {
        switch self {
        case .files: return "Tệp"
        case .studio: return "Lua và OCR"
        case .journal: return "Nhật ký"
        case .remote: return "Điều khiển"
        case .automation: return "Tự động hóa"
        case .schedule: return "Lập lịch"
        case .settings: return "Cài đặt"
        case .more: return "Khác"
        }
    }
    /// Tên SF Symbol (có từ iOS 15).
    var symbol: String {
        switch self {
        case .files: return "folder"
        case .studio: return "text.viewfinder"
        case .journal: return "list.bullet.rectangle"
        case .remote: return "antenna.radiowaves.left.and.right"
        case .automation: return "wand.and.rays"
        case .schedule: return "calendar.badge.clock"
        case .settings: return "gearshape"
        case .more: return "ellipsis.circle"
        }
    }
}
