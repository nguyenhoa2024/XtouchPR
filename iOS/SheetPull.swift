import Foundation

/// The card of dialog() under a finger on its bar (ScriptForm in CompatInput.swift). Measured on the original 1.3.8-20261225. No UIKit here: tests/sheetpull runs it.
enum SheetPull {
    /// The first move of the finger, right and down: does the card go with it?
    static func takes(_ dx: Double, _ dy: Double) -> Bool { dy > 0 && dy >= abs(dx) }
    /// Place of the card below its own. `start`: where it was when the finger took it, it may have been on its way back; `dy`: way of the finger. Never above its place.
    static func offset(_ start: Double, _ dy: Double) -> Double { let y = start + dy; return y.isFinite ? max(0, y) : 0 }
    /// The finger is lifted: more than half of the card's height closes, however fast it was.
    static func closes(_ offset: Double, _ height: Double) -> Bool { height > 0 && offset > height / 2 }
}
