#if os(iOS)
import UIKit

/// touch.show_pose(bool): a dot where the script touches. In front it is drawn in a window of this application, otherwise in a layer the system shows above every application; it never takes touches.
/// Main thread only.
final class MocPose {
    static let shared = MocPose()
    private(set) var enabled = false
    private var window: UIWindow?
    private var shown: UnsafeMutableRawPointer?              // layer above other applications
    private let canvas = CALayer()                           // upright screen, in points
    private var dots: [Int: CALayer] = [:]
    private var picture: [Int: CGImage] = [:]

    func setEnabled(_ on: Bool) {
        enabled = on
        if !on { clear() }
    }

    /// End of a script: nothing stays on the screen. Whether dots are wanted is kept.
    func clear() {
        if ServiceProcess.on { ScriptUI.mark(["phase": 3]); return }
        dots.values.forEach { $0.removeFromSuperlayer() }
        dots.removeAll()
        if let shown { moc_input_layer_hide(shown) }
        shown = nil
        window?.isHidden = true
        window = nil
        canvas.removeFromSuperlayer()
        CATransaction.flush()
    }

    /// phase 0 = down, 1 = move, 2 = up; x, y = pixels of the upright screen.
    func touch(phase: Int, finger: Int, x: Double, y: Double) {
        guard enabled else { return }
        draw(phase, finger, x, y)
    }
    /// local_pose: a dot for a moment, wanted or not.
    func flash(x: Double, y: Double) {
        let finger = 100
        draw(0, finger, x, y)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.draw(2, finger, x, y) }
    }

    /// Also what the helper process for windows does for the service, which has no screen.
    func draw(_ phase: Int, _ finger: Int, _ x: Double, _ y: Double) {
        guard x.isFinite, y.isFinite else { return }
        if ServiceProcess.on { ScriptUI.mark(["phase": phase, "finger": finger, "x": x, "y": y]); return }
        let scale = UIScreen.main.nativeScale > 0 ? UIScreen.main.nativeScale : 1, point = CGPoint(x: CGFloat(x) / scale, y: CGFloat(y) / scale)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit(); if shown != nil { CATransaction.flush() } }
        // A move of a finger that is not down draws nothing: its dot would never be taken away.
        if phase != 0 {
            guard let dot = dots[finger] else { return }
            dot.position = point
            guard phase == 2 else { return }
            dots[finger] = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { dot.removeFromSuperlayer(); CATransaction.flush() }
            return
        }
        guard place() else { return }
        let dot = dots[finger] ?? make(finger)
        dots[finger] = dot
        dot.position = point
    }

    private func make(_ finger: Int) -> CALayer {
        let size = CGSize(width: 28, height: 28), dot = CALayer()
        if picture[finger] == nil {
            picture[finger] = UIGraphicsImageRenderer(size: size).image { _ in
                let ring = UIBezierPath(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1), cornerRadius: 13)
                UIColor(hue: CGFloat(abs(finger) % 8) / 8, saturation: 0.8, brightness: 0.95, alpha: 0.55).setFill(); ring.fill()
                UIColor.white.withAlphaComponent(0.9).setStroke(); ring.lineWidth = 2; ring.stroke()
            }.cgImage
        }
        dot.contents = picture[finger]
        dot.bounds = CGRect(origin: .zero, size: size)
        canvas.addSublayer(dot)
        return dot
    }

    /// Puts the canvas where it can be seen now.
    private func place() -> Bool {
        let screen = UIScreen.main.fixedCoordinateSpace.bounds
        if ScriptOverlay.service != nil || AppState.behind {
            window?.isHidden = true; window = nil
            if shown != nil { return true }
            canvas.removeFromSuperlayer(); canvas.transform = CATransform3DIdentity; canvas.frame = screen
            shown = moc_input_layer_show(Unmanaged.passUnretained(canvas).toOpaque(), 10_000_001)
            return shown != nil
        }
        if let shown { moc_input_layer_hide(shown); self.shown = nil }
        guard let scene = AppState.scenes.first(where: { $0.activationState == .foregroundActive }) ?? AppState.scenes.first else { return false }
        let w: UIWindow
        if let old = window, old.windowScene === scene { w = old } else {
            w = UIWindow(windowScene: scene)
            w.windowLevel = .alert + 1
            w.backgroundColor = .clear
            w.isUserInteractionEnabled = false
            let root = UIViewController()
            root.view.backgroundColor = .clear
            root.view.isUserInteractionEnabled = false
            w.rootViewController = root
            w.isHidden = false
            window = w
        }
        guard let host = w.rootViewController?.view else { return false }
        if canvas.superlayer !== host.layer { host.layer.addSublayer(canvas) }
        // The canvas is upright, the window turns with the interface.
        let centre = host.convert(CGPoint(x: screen.midX, y: screen.midY), from: UIScreen.main.fixedCoordinateSpace), right = host.convert(CGPoint(x: screen.midX + 1, y: screen.midY), from: UIScreen.main.fixedCoordinateSpace)
        canvas.bounds = screen
        canvas.position = centre
        canvas.transform = CATransform3DMakeRotation(atan2(right.y - centre.y, right.x - centre.x), 0, 0, 1)
        return true
    }
}

@_cdecl("moc_input_pose_flash")
func moc_input_pose_flash(_ x: Double, _ y: Double) { if EngineProcess.alone { return }; DispatchQueue.main.async { MocPose.shared.flash(x: x, y: y) } }

/// Nối hàng đợi sự kiện chạm (PoseFeed.swift, thuần Foundation) với lớp phủ UIKit — một lần.
extension MocPoseFeed {
    static let attachOverlay: Void = {
        shared.setSink { phase, finger, x, y in MocPose.shared.touch(phase: phase, finger: finger, x: x, y: y) }
    }()
}

@_cdecl("moc_hid_show_pose")
func moc_hid_show_pose(_ on: Int32) -> Int32 {
    if EngineProcess.alone { return 1 }
    _ = MocPoseFeed.attachOverlay
    MocPoseFeed.shared.setEnabled(on != 0)           // có hiệu lực NGAY cho luồng engine
    if Thread.isMainThread { MocPose.shared.setEnabled(on != 0) }
    else { DispatchQueue.main.async { MocPose.shared.setEnabled(on != 0) } }
    return 0
}

@_cdecl("moc_host_pose_touch")
func moc_host_pose_touch(_ phase: Int32, _ finger: Int32, _ x: Double, _ y: Double) {
    MocPoseFeed.shared.post(phase: Int(phase), finger: Int(finger), x: x, y: y)
}
#endif
