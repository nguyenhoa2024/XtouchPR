import Foundation

// Test thật (Linux) cho iOS/CanvasZoom.swift + iOS/PixelSelection.swift: phép phóng/kéo của Công cụ ảnh và ánh xạ
// chạm -> pixel khi đã phóng.

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if !cond { failures += 1; print("FAIL: \(name)") }
}
func near(_ a: CGFloat, _ b: CGFloat, _ eps: CGFloat = 1e-6) -> Bool { abs(a - b) <= eps }
func near(_ a: CGPoint, _ b: CGPoint, _ eps: CGFloat = 1e-6) -> Bool { near(a.x, b.x, eps) && near(a.y, b.y, eps) }

let size = CGSize(width: 300, height: 200)

// zoom = 1: ánh xạ đồng nhất
do {
    let z = CanvasZoom()
    for p in [CGPoint(x: 0, y: 0), CGPoint(x: 150, y: 100), CGPoint(x: 299.5, y: 199.5)] {
        check(near(z.toContent(p, size: size), p) && near(z.toView(p, size: size), p), "zoom 1 đồng nhất \(p)")
    }
    check(!z.isZoomed && z.label == "×1", "trạng thái đầu")
}

// toContent / toView là nghịch đảo nhau ở mọi trạng thái
do {
    var z = CanvasZoom()
    z.setZoom(3.7, anchor: CGPoint(x: 40, y: 170), size: size)
    for p in [CGPoint(x: 0, y: 0), CGPoint(x: 12.25, y: 199), CGPoint(x: 299, y: 1)] {
        check(near(z.toView(z.toContent(p, size: size), size: size), p, 1e-9), "nghịch đảo \(p)")
    }
}

// Phóng quanh điểm neo: điểm nội dung dưới neo giữ nguyên (khi không bị kẹp)
do {
    var z = CanvasZoom()
    let a = CGPoint(x: 150, y: 100)
    z.setZoom(4, anchor: a, size: size)
    check(near(z.toContent(a, size: size), a), "neo ở tâm: giữ điểm")
    let a2 = CGPoint(x: 120, y: 90)
    let before = z.toContent(a2, size: size)
    z.setZoom(8, anchor: a2, size: size)
    check(near(z.toContent(a2, size: size), before), "neo lệch tâm: giữ điểm nội dung dưới ngón")
    check(z.zoom == 8 && z.isZoomed && z.label == "×8", "mức phóng 8")
}

// Kẹp: ảnh luôn phủ kín khung — mọi góc khung ánh xạ vào trong ảnh
do {
    var z = CanvasZoom()
    z.setZoom(2, anchor: CGPoint(x: 0, y: 0), size: size)        // neo ở góc: không vượt biên
    let tl = z.toContent(CGPoint(x: 0, y: 0), size: size)
    check(near(tl, CGPoint(x: 0, y: 0)), "neo góc trên trái: góc ảnh ở góc khung")
    var base = z
    z.pan(from: base.offset, by: CGSize(width: 10_000, height: -10_000), size: size)
    check(near(z.offset.width, 150) && near(z.offset.height, -100), "kéo quá biên bị kẹp (|o| ≤ (z−1)·cạnh/2)")
    for p in [CGPoint(x: 0, y: 0), CGPoint(x: 299.999, y: 199.999), CGPoint(x: 0, y: 199.999), CGPoint(x: 299.999, y: 0)] {
        let q = z.toContent(p, size: size)
        check(q.x >= -1e-9 && q.y >= -1e-9 && q.x < size.width && q.y < size.height, "góc khung trong ảnh \(p)")
    }
    base = z
    z.pan(from: base.offset, by: CGSize(width: -30, height: 20), size: size)
    check(near(z.offset.width, 120) && near(z.offset.height, -80), "kéo trong biên cộng dồn từ gốc")
    // Thu nhỏ về 1: offset về 0
    z.setZoom(1, size: size)
    check(z.offset == .zero && !z.isZoomed, "zoom 1 -> offset 0")
    z.setZoom(0.2, size: size)
    check(z.zoom == CanvasZoom.minZoom, "không nhỏ hơn 1")
    z.setZoom(1000, size: size)
    check(z.zoom == CanvasZoom.maxZoom, "không lớn hơn trần")
    // Kéo giữ nguyên mức phóng hiện tại (chụm song song)
    z.setZoom(5, size: size)
    z.pan(from: .zero, by: CGSize(width: 40, height: 0), size: size)
    check(z.zoom == 5 && near(z.offset.width, 40), "kéo không đổi mức phóng")
    z.setZoom(2, size: size)
    z.pan(from: CGSize(width: 1000, height: 0), by: .zero, size: size)
    check(near(z.offset.width, 150), "kéo theo mức phóng mới vẫn bị kẹp")
}

// Giá trị lạ bị bỏ, khung rỗng không làm hỏng trạng thái
do {
    var z = CanvasZoom()
    z.setZoom(4, size: size)
    let keep = z
    z.setZoom(.nan, size: size); check(z == keep, "NaN bị bỏ")
    z.setZoom(.infinity, size: size); check(z == keep, "∞ bị bỏ")
    z.setZoom(2, anchor: CGPoint(x: CGFloat.nan, y: 0), size: size); check(z == keep, "neo NaN bị bỏ")
    z.setZoom(2, size: .zero); check(z == keep, "khung 0 bị bỏ")
    z.pan(from: keep.offset, by: CGSize(width: CGFloat.infinity, height: 0), size: size); check(z == keep, "kéo ∞ bị bỏ")
    z.reset(); check(z == CanvasZoom(), "đặt lại")
}

// Chạm -> pixel khi đã phóng: ảnh 3000×2000 trong khung 300×200 (10 px/điểm), zoom 10 quanh tâm -> 1 px/điểm
do {
    var z = CanvasZoom()
    z.setZoom(10, size: size)
    let center = z.toContent(CGPoint(x: 150, y: 100), size: size)
    let px = PixelSelection(point: center, canvas: size, width: 3000, height: 2000)
    check(px?.x == 1500 && px?.y == 1000, "tâm -> pixel giữa")
    let right = PixelSelection(point: z.toContent(CGPoint(x: 151, y: 100), size: size), canvas: size, width: 3000, height: 2000)
    check(right?.x == 1501 && right?.y == 1000, "1 điểm khung = 1 pixel khi zoom 10")
    // Góc phải dưới khi đã kéo tới biên phải-dưới: pixel cuối cùng
    var base = z
    z.pan(from: base.offset, by: CGSize(width: -1e9, height: -1e9), size: size)
    let last = PixelSelection(point: z.toContent(CGPoint(x: 299.9, y: 199.9), size: size), canvas: size, width: 3000, height: 2000)
    check(last?.x == 2999 && last?.y == 1999, "góc phải dưới -> pixel cuối")
    base = z
    z.pan(from: base.offset, by: CGSize(width: 1e9, height: 1e9), size: size)
    let first = PixelSelection(point: z.toContent(CGPoint(x: 0, y: 0), size: size), canvas: size, width: 3000, height: 2000)
    check(first?.x == 0 && first?.y == 0, "góc trái trên -> pixel 0,0")
    // Điểm vẽ đánh dấu (tâm pixel) ánh xạ về đúng chỗ chạm (sai số < nửa điểm)
    let tap = CGPoint(x: 77.3, y: 41.8)
    if let p = PixelSelection(point: z.toContent(tap, size: size), canvas: size, width: 3000, height: 2000) {
        let markContent = CGPoint(x: (CGFloat(p.x) + 0.5) * size.width / 3000, y: (CGFloat(p.y) + 0.5) * size.height / 2000)
        let mark = z.toView(markContent, size: size)
        check(abs(mark.x - tap.x) <= 0.5 && abs(mark.y - tap.y) <= 0.5, "dấu chọn vẽ đúng chỗ chạm khi đã phóng")
    } else { check(false, "chạm trong khung phải có pixel") }
}

// Nhãn
do {
    var z = CanvasZoom()
    z.setZoom(2.5, size: size); check(z.label == "×2.5", "nhãn ×2.5 (\(z.label))")
    z.setZoom(2.04, size: size); check(z.label == "×2", "nhãn làm tròn ×2 (\(z.label))")
}

// ZoomGestureTracker (R16-04): cử chỉ bị huỷ không có onEnded không để lại mốc cũ; đặt lại mốc không làm ảnh nhảy
do {
    var z = CanvasZoom(), g = ZoomGestureTracker()
    var t: TimeInterval = 100
    g.pinchChanged(1.0, zoom: &z, size: size, now: t)
    t += 0.016; g.pinchChanged(2.0, zoom: &z, size: size, now: t)
    check(abs(z.zoom - 2) < 1e-9, "chụm ×2")
    // Huỷ: KHÔNG gọi pinchEnded. Kéo ngay (còn mới) bị bỏ; sau staleAfter kéo chạy được (chụm treo không chặn mãi)
    let before = z.offset
    t += 0.05; g.panChanged(CGSize(width: 30, height: 0), zoom: &z, size: size, now: t)
    check(z.offset == before && g.pan == nil, "đang chụm: bỏ kéo")
    t += 0.5; g.panChanged(CGSize(width: 30, height: 0), zoom: &z, size: size, now: t)
    t += 0.016; g.panChanged(CGSize(width: 50, height: 0), zoom: &z, size: size, now: t)
    check(abs(z.offset.width - (before.width + 20)) < 1e-9, "chụm bị huỷ: kéo chạy sau staleAfter, tính từ mốc mới (+20)")
    // Chụm MỚI sau chụm bị huỷ: bắt đầu từ zoom hiện tại (không dùng mốc ×1 cũ)
    t += 0.5; g.pinchChanged(1.0, zoom: &z, size: size, now: t)
    check(abs(z.zoom - 2) < 1e-9, "chụm mới bắt đầu không nhảy")
    t += 0.016; g.pinchChanged(1.5, zoom: &z, size: size, now: t)
    check(abs(z.zoom - 3) < 1e-9, "chụm mới ×1.5 từ ×2 = ×3")
    // Dừng tay giữa chừng > staleAfter rồi chụm tiếp: đặt lại mốc LIÊN TỤC (không nhảy)
    t += 0.6; g.pinchChanged(1.5, zoom: &z, size: size, now: t)
    check(abs(z.zoom - 3) < 1e-9, "dừng giữa chừng rồi tiếp: không nhảy")
    t += 0.016; g.pinchChanged(3.0, zoom: &z, size: size, now: t)
    check(abs(z.zoom - 6) < 1e-9, "tiếp tục theo tỉ lệ từ mốc mới (×6)")
    g.pinchEnded()
    // Kéo bị huỷ rồi kéo mới với dịch bắt đầu khác 0: không nhảy
    t += 0.1; g.panChanged(CGSize(width: 10, height: 10), zoom: &z, size: size, now: t)
    t += 0.016; g.panChanged(CGSize(width: 15, height: 10), zoom: &z, size: size, now: t)
    let o1 = z.offset
    t += 1.0; g.panChanged(CGSize(width: 200, height: 200), zoom: &z, size: size, now: t)
    check(z.offset == o1, "kéo mới sau kéo bị huỷ: điểm đầu không nhảy")
    // reset xoá mốc; giá trị không hữu hạn bị bỏ
    g.reset(); check(g.pinch == nil && g.pan == nil, "reset xoá mốc")
    let zz = z.zoom
    g.pinchChanged(.nan, zoom: &z, size: size, now: t); g.pinchChanged(0, zoom: &z, size: size, now: t)
    check(z.zoom == zz && g.pinch == nil, "chụm NaN/0 bị bỏ")
}

print(failures == 0 ? "CANVASZOOM OK" : "CANVASZOOM FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
