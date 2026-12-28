// tests/screenmath: iOS/ScreenMath.swift: pixels of the picture iOS draws, for phones whose panel has others.
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { print("FAIL: \(what)"); fails += 1 } }
// points, scale, panel, what scripts see. The last column of a normal phone is the panel itself.
let phones: [(String, CGSize, CGFloat, CGSize, CGSize)] = [
    ("6s, 7, 8, SE 2", CGSize(width: 375, height: 667), 2, CGSize(width: 750, height: 1334), CGSize(width: 750, height: 1334)),
    ("SE 1", CGSize(width: 320, height: 568), 2, CGSize(width: 640, height: 1136), CGSize(width: 640, height: 1136)),
    ("XR, 11", CGSize(width: 414, height: 896), 2, CGSize(width: 828, height: 1792), CGSize(width: 828, height: 1792)),
    ("X, 11 Pro", CGSize(width: 375, height: 812), 3, CGSize(width: 1125, height: 2436), CGSize(width: 1125, height: 2436)),
    ("12, 13, 14", CGSize(width: 390, height: 844), 3, CGSize(width: 1170, height: 2532), CGSize(width: 1170, height: 2532)),
    ("6s, 7, 8 Plus", CGSize(width: 414, height: 736), 3, CGSize(width: 1080, height: 1920), CGSize(width: 1242, height: 2208)),
    ("12, 13 mini", CGSize(width: 375, height: 812), 3, CGSize(width: 1080, height: 2340), CGSize(width: 1125, height: 2436)),
]
for (name, points, scale, panel, seen) in phones {
    check(ScreenMath.drawn(points: points, scale: scale) == seen, name + ": from UIKit")
    check(ScreenMath.drawn(panel: panel, scale: Double(scale)) == seen, name + ": without UIKit")
    check(ScreenMath.drawn(panel: seen, scale: Double(scale)) == seen, name + ": the drawn size is told already")
    check(ScreenMath.perPoint(pixels: seen, points: points, other: 9) == scale, name + ": pixels for a point")
}
// Display Zoom on a 375 × 667 phone: 320 × 568 points are drawn as 640 × 1136, one point is two of these pixels (nativeScale says 2.34)
check(ScreenMath.drawn(points: CGSize(width: 320, height: 568), scale: 2) == CGSize(width: 640, height: 1136), "Display Zoom")
check(ScreenMath.perPoint(pixels: CGSize(width: 640, height: 1136), points: CGSize(width: 320, height: 568), other: 9) == 2, "Display Zoom: pixels for a point")
check(ScreenMath.drawn(panel: .zero, scale: 0) == .zero && ScreenMath.drawn(panel: CGSize(width: 1080, height: 1920), scale: 2) == CGSize(width: 1080, height: 1920), "nothing known, another scale")
check(ScreenMath.perPoint(pixels: .zero, points: CGSize(width: 375, height: 667), other: 2) == 2 && ScreenMath.perPoint(pixels: .zero, points: .zero, other: 0) == 1, "sizes not known")
check(Int32(cut: 1e12) == .max && Int32(cut: -1e12) == .min && Int32(cut: .infinity) == .max && Int32(cut: .nan, or: 7) == 7 && Int32(cut: nil, or: 5) == 5 && Int32(cut: -3.9) == -3, "a script's number as Int32")
check(Int(cut: 1e300) == .max && Int(cut: 9.3e18) == .max && Int(cut: 41.99) == 41 && Int(cut: nil) == 0, "a script's number as Int")
print(fails == 0 ? "SCREENMATH OK" : "SCREENMATH: \(fails) failed"); exit(fails == 0 ? 0 : 1)
