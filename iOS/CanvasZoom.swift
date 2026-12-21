import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Phóng to / kéo khung ảnh của Công cụ ảnh (bản gốc: picker cho phóng to, khoá, đặt lại khi chọn điểm).
///
/// Toạ độ "khung" = điểm trong khung hiển thị kích thước `size` (ảnh vừa khung khi zoom = 1).
/// Toạ độ "nội dung" = điểm trên ảnh vừa khung chưa phóng (cùng hệ với `PixelSelection(point:canvas:)`).
/// Nội dung được phóng `zoom` lần quanh tâm khung rồi dời `offset`; `offset` luôn bị kẹp để ảnh PHỦ KÍN khung — mọi
/// điểm chạm trong khung đều rơi vào một pixel của ảnh.
///
/// Thuần Foundation (test Linux: `tests/canvaszoom`). Vùng chạm đặt NGOÀI lớp biến đổi và đổi toạ độ bằng
/// `toContent` — không dựa vào cách SwiftUI biến đổi vị trí chạm bên trong `scaleEffect`.
struct CanvasZoom: Equatable {
    static let minZoom: CGFloat = 1
    static let maxZoom: CGFloat = 32
    /// Bước của nút +/−.
    static let step: CGFloat = 2

    private(set) var zoom: CGFloat = 1
    private(set) var offset: CGSize = .zero

    var isZoomed: Bool { zoom > CanvasZoom.minZoom }

    /// Khung -> nội dung.
    func toContent(_ p: CGPoint, size: CGSize) -> CGPoint {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        return CGPoint(x: (p.x - c.x - offset.width) / zoom + c.x,
                       y: (p.y - c.y - offset.height) / zoom + c.y)
    }

    /// Nội dung -> khung.
    func toView(_ q: CGPoint, size: CGSize) -> CGPoint {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        return CGPoint(x: (q.x - c.x) * zoom + c.x + offset.width,
                       y: (q.y - c.y) * zoom + c.y + offset.height)
    }

    /// Đổi mức phóng, giữ nguyên điểm nội dung đang nằm dưới `anchor` (toạ độ khung). Giá trị lạ (NaN/∞) bị bỏ.
    mutating func setZoom(_ z: CGFloat, anchor: CGPoint, size: CGSize) {
        guard z.isFinite, anchor.x.isFinite, anchor.y.isFinite, valid(size) else { return }
        let nz = min(max(z, CanvasZoom.minZoom), CanvasZoom.maxZoom)
        let q = toContent(anchor, size: size)
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        zoom = nz
        offset = CGSize(width: anchor.x - c.x - (q.x - c.x) * nz, height: anchor.y - c.y - (q.y - c.y) * nz)
        clamp(size: size)
    }

    /// Phóng quanh tâm khung (nút +/−, cử chỉ chụm không cho vị trí).
    mutating func setZoom(_ z: CGFloat, size: CGSize) {
        setZoom(z, anchor: CGPoint(x: size.width / 2, y: size.height / 2), size: size)
    }

    /// Dời: offset = `baseOffset` + `d` (cử chỉ kéo cho độ dời tích luỹ kể từ lúc bắt đầu), GIỮ mức phóng hiện tại
    /// (cử chỉ chụm chạy song song không bị kéo ghi đè mức phóng).
    mutating func pan(from baseOffset: CGSize, by d: CGSize, size: CGSize) {
        guard d.width.isFinite, d.height.isFinite, baseOffset.width.isFinite, baseOffset.height.isFinite,
              valid(size) else { return }
        offset = CGSize(width: baseOffset.width + d.width, height: baseOffset.height + d.height)
        clamp(size: size)
    }

    /// Kẹp để ảnh phủ kín khung: |offset| ≤ (zoom − 1)·cạnh/2.
    mutating func clamp(size: CGSize) {
        guard valid(size) else { offset = .zero; return }
        let mx = (zoom - 1) * size.width / 2, my = (zoom - 1) * size.height / 2
        offset = CGSize(width: min(max(offset.width, -mx), mx), height: min(max(offset.height, -my), my))
    }

    mutating func reset() { zoom = CanvasZoom.minZoom; offset = .zero }

    private func valid(_ size: CGSize) -> Bool {
        size.width > 0 && size.height > 0 && size.width.isFinite && size.height.isFinite
    }

    /// Nhãn mức phóng: "×1", "×2.5" (luôn dấu chấm, tối đa 1 chữ số thập phân).
    var label: String {
        let r = (zoom * 10).rounded() / 10
        return r == r.rounded() ? "×\(Int(r))" : String(format: "×%.1f", Double(r))
    }
}

/// Mốc của cử chỉ chụm/kéo trên khung ảnh — bền với việc SwiftUI HUỶ cử chỉ mà không gọi `onEnded` (chuyển màn, đổi
/// mặt nạ cử chỉ, cuộc gọi đến…; review Codex R16-04). Mỗi mốc lưu CẢ giá trị cử chỉ lúc đặt mốc, nên đặt lại mốc giữa
/// chừng không làm ảnh nhảy (zoom = mốc × value / value lúc đặt; kéo = offset mốc + (dịch − dịch lúc đặt)).
/// Mốc không được cập nhật quá `staleAfter` giây coi như cử chỉ đã kết thúc: lần cập nhật kế tiếp đặt mốc mới tại trạng
/// thái hiện tại, và chụm "treo" không còn chặn kéo. Thuần Foundation — test Linux `tests/canvaszoom`.
struct ZoomGestureTracker {
    static let staleAfter: TimeInterval = 0.25

    private(set) var pinch: (zoom: CGFloat, start: CGFloat, at: TimeInterval)?
    private(set) var pan: (offset: CGSize, start: CGSize, at: TimeInterval)?

    /// Đang chụm thật (mốc còn mới) — kéo bị bỏ qua trong lúc này.
    func pinchActive(now: TimeInterval) -> Bool {
        guard let pinch else { return false }
        return now - pinch.at <= ZoomGestureTracker.staleAfter
    }

    mutating func pinchChanged(_ value: CGFloat, zoom: inout CanvasZoom, size: CGSize, now: TimeInterval) {
        guard value.isFinite, value > 0 else { return }
        if !pinchActive(now: now) { pinch = (zoom.zoom, value, now) }
        guard let base = pinch else { return }
        pinch = (base.zoom, base.start, now)
        zoom.setZoom(base.zoom * value / base.start, size: size)
        pan = nil                                   // kéo phải lấy mốc mới sau khi chụm
    }

    mutating func panChanged(_ translation: CGSize, zoom: inout CanvasZoom, size: CGSize, now: TimeInterval) {
        guard translation.width.isFinite, translation.height.isFinite, !pinchActive(now: now) else { return }
        if pan == nil || now - pan!.at > ZoomGestureTracker.staleAfter { pan = (zoom.offset, translation, now) }
        guard let base = pan else { return }
        pan = (base.offset, base.start, now)
        zoom.pan(from: base.offset, by: CGSize(width: translation.width - base.start.width,
                                               height: translation.height - base.start.height), size: size)
    }

    mutating func pinchEnded() { pinch = nil }
    mutating func panEnded() { pan = nil }
    /// Gọi khi đặt lại zoom, đổi ảnh, bật/tắt khoá, rời màn — mốc cũ không bao giờ áp lên trạng thái mới.
    mutating func reset() { pinch = nil; pan = nil }
}
