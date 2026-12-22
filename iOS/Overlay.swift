import UIKit

/// A text that SpringBoard draws above every application, for a toast while another application is in front. Never takes touches.
enum Overlay {
    private static var root: CALayer?
    private static var turn = 0

    /// Main thread. `angle`: rotation of the text; `edge`: unit vector from the middle of the screen to the side the toast sits at. false: the system does not draw layers of this app.
    static func toast(_ text: String, angle: CGFloat, edge: CGVector) -> Bool {
        let screen = UIScreen.main, size = screen.bounds.size, sideways = edge.dx != 0
        let label = UILabel()
        label.text = text; label.numberOfLines = 0; label.textAlignment = .center; label.textColor = .white; label.font = .systemFont(ofSize: 15, weight: .medium)
        let long: CGFloat = sideways ? size.height : size.width, short: CGFloat = sideways ? size.width : size.height
        let room = CGSize(width: max(CGFloat(80), long - 72), height: short - 160)
        let fit = label.sizeThatFits(room)
        let wide: CGFloat = min(room.width, fit.width.rounded(.up)) + 24, tall: CGFloat = min(room.height, fit.height.rounded(.up)) + 16
        let box = CGSize(width: wide, height: tall)
        // The text as a picture: a label outside a window is not drawn by itself.
        let picture = UIGraphicsImageRenderer(size: box).image { _ in
            UIColor.black.withAlphaComponent(0.78).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: box), cornerRadius: 10).fill()
            label.drawText(in: CGRect(origin: .zero, size: box).insetBy(dx: 12, dy: 8))
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let host = root ?? CALayer()
        host.frame = CGRect(origin: .zero, size: size)
        host.sublayers?.forEach { $0.removeFromSuperlayer() }
        let layer = CALayer()
        layer.contents = picture.cgImage; layer.contentsScale = picture.scale
        layer.bounds = CGRect(origin: .zero, size: box)
        let half: CGFloat = box.height / 2, reachX: CGFloat = size.width / 2 - 40 - half, reachY: CGFloat = size.height / 2 - 80 - half
        let x: CGFloat = size.width / 2 + edge.dx * reachX, y: CGFloat = size.height / 2 + edge.dy * reachY
        layer.position = CGPoint(x: x, y: y)
        layer.transform = CATransform3DMakeRotation(angle, 0, 0, 1)
        host.addSublayer(layer)
        CATransaction.commit()
        let code = root == nil ? moc_sys_host_layer(Unmanaged.passUnretained(host).toOpaque(), 10_000_000) : 0
        guard code == 0 else { AutomationHost.shared.appendLog("⚠︎ toast: \(code)"); return false }
        root = host
        CATransaction.flush()
        turn += 1; let mine = turn
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { if turn == mine { hide() } }
        return true
    }
    static func hide() { root?.sublayers?.forEach { $0.removeFromSuperlayer() }; CATransaction.flush() }
}
