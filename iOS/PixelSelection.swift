import Foundation

struct PixelSelection: Equatable {
    let x: Int
    let y: Int

    init?(point: CGPoint, canvas: CGSize, width: Int, height: Int) {
        guard width > 0, height > 0, canvas.width > 0, canvas.height > 0,
              point.x >= 0, point.x < canvas.width, point.y >= 0, point.y < canvas.height else { return nil }
        x = min(width - 1, Int(point.x * CGFloat(width) / canvas.width))
        y = min(height - 1, Int(point.y * CGFloat(height) / canvas.height))
    }

    func area(to other: PixelSelection) -> CGRect {
        CGRect(x: min(x, other.x), y: min(y, other.y), width: abs(x-other.x)+1, height: abs(y-other.y)+1)
    }
}
