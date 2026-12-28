import Foundation

/// Pixels as scripts count them: those of the picture iOS draws (points × scale), which is also what a screenshot shows. The panel can have others: the Plus and mini models draw a larger picture and let
/// the display hardware make it fit, and "Display Zoom" draws a smaller one. UIScreen.nativeBounds and nativeScale speak of the panel.
enum ScreenMath {
    static func drawn(points: CGSize, scale: CGFloat) -> CGSize { CGSize(width: (points.width * scale).rounded(), height: (points.height * scale).rounded()) }
    /// The same from what MobileGestalt tells about the display, held upright. No iPhone is 360 points wide: with the scale 3 these two panels belong to models that draw more.
    static func drawn(panel: CGSize, scale: Double) -> CGSize {
        guard scale == 3, panel.width == 1080 else { return panel }
        switch panel.height {
        case 1920: return CGSize(width: 1242, height: 2208)                 // 6, 6s, 7, 8 Plus
        case 2340: return CGSize(width: 1125, height: 2436)                 // 12 and 13 mini
        default: return panel
        }
    }
    /// Pixels of that picture for one point; other = the answer when one of the sizes is not known.
    static func perPoint(pixels: CGSize, points: CGSize, other: CGFloat) -> CGFloat {
        guard pixels.width > 0, points.width > 0 else { return other > 0 ? other : 1 }
        return pixels.width / points.width
    }
}

extension BinaryInteger where Self: FixedWidthInteger {
    /// A number of a script as a whole one, cut to what fits: `Int32(1e10)` ends the program. nil and "not a number" are `other`.
    init(cut d: Double?, or other: Self = 0) {
        guard let d, !d.isNaN else { self = other; return }
        self = Self(exactly: d.rounded(.towardZero)) ?? (d < 0 ? .min : .max)
    }
}
