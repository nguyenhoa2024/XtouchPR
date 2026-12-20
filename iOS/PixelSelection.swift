import Foundation

struct PixelSelection: Equatable {
    let x: Int
    let y: Int

    init?(point: CGPoint, canvas: CGSize, width: Int, height: Int) {
        guard width > 0, height > 0, canvas.width > 0, canvas.height > 0,
              point.x >= 0, point.x < canvas.width, point.y >= 0, point.y < canvas.height else { return nil }
        guard canvas.width.isFinite, canvas.height.isFinite else { return nil }
        func coordinate(_ point: CGFloat, _ extent: CGFloat, _ pixels: Int) -> Int {
            let scaled = point * CGFloat(pixels)
            let value = scaled.isFinite ? scaled / extent : (point / extent) * CGFloat(pixels)
            return min(pixels - 1, Int(exactly: value.rounded(.down)) ?? (pixels - 1))
        }
        x = coordinate(point.x, canvas.width, width)
        y = coordinate(point.y, canvas.height, height)
    }

    func area(to other: PixelSelection) -> CGRect {
        CGRect(x: min(x, other.x), y: min(y, other.y), width: abs(x-other.x)+1, height: abs(y-other.y)+1)
    }
}
