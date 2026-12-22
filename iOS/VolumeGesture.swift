import Foundation

/// Tells a press of a volume button from holding it. Pure logic, test: tests/volumegesture.
struct VolumeGesture {
    enum Kind: Equatable { case press, hold }
    static let holdTime = 0.8
    private var since: [Int: Double] = [:]          // buttons that are down and not reported yet

    /// A button went down or up. Repeats while it is held are ignored. A release before `holdTime` is a press.
    mutating func change(_ button: Int, down: Bool, at time: Double) -> Kind? {
        if down { if since[button] == nil { since[button] = time }; return nil }
        guard let start = since.removeValue(forKey: button) else { return nil }
        return start < 0 ? nil : time - start < Self.holdTime ? .press : .hold
    }
    /// Asked `holdTime` after a press: still down means hold, reported once.
    mutating func tick(_ button: Int, at time: Double) -> Kind? {
        guard let start = since[button], start >= 0, time - start >= Self.holdTime - 0.02 else { return nil }
        since[button] = -1
        return .hold
    }
}
