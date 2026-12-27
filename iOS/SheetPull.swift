import Foundation

/// The card of dialog() under a finger (ScriptForm in CompatInput.swift): which drag moves the card, and how far. No UIKit here: tests/sheetpull runs it.
enum SheetPull {
    /// What the finger came down on: the bar or a bare part of the card; a page that scrolls, with the points it is scrolled down; something that needs the drag itself (slider, wheels, text that is edited).
    enum Place: Equatable { case bar, page(Double), control }

    /// The first move of the finger, right and down. true: the card goes with it. Otherwise the page scrolls or the control has it. Both sides ask here, so one drag never does both.
    static func takes(_ dx: Double, _ dy: Double, _ place: Place) -> Bool {
        guard dy > 0, dy >= abs(dx) else { return false }
        switch place {
        case .bar: return true
        case .page(let down): return down <= 0.5
        case .control: return false
        }
    }
    /// Place of the card below its own. `start`: where it was when the finger took it, it may have been on its way back; `dy`: way of the finger. Never above its place.
    static func offset(_ start: Double, _ dy: Double) -> Double { let y = start + dy; return y.isFinite ? max(0, y) : 0 }
}
