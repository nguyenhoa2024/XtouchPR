#if os(iOS)
import UIKit

/// touch.show_pose(bool) — vẽ điểm chạm script gửi (touch.down/move/up, cả nhả khi kết thúc) lên một lớp phủ
/// TRONG cửa sổ XtouchPR (UIWindow trong suốt, không nhận chạm). iOS non-JB không cho app vẽ đè lên app khác:
/// khi XtouchPR ở nền, lớp phủ không hiển thị (sự kiện HID vẫn gửi bình thường). Mọi trạng thái CHỈ trên main.
final class MocPose {
    static let shared = MocPose()
    private(set) var enabled = false
    private var window: UIWindow?
    private var dots: [Int: UIView] = [:]

    func setEnabled(_ on: Bool) {
        enabled = on
        if !on { teardown() }
    }

    /// Xoá các điểm đang vẽ (gọi khi script kết thúc); giữ trạng thái bật/tắt.
    func clear() {
        dots.values.forEach { $0.removeFromSuperview() }
        dots.removeAll()
    }

    /// phase 0 = down, 1 = move, 2 = up; x, y = pixel vật lý, hệ dọc cố định (như nativeBounds).
    func touch(phase: Int, finger: Int, x: Double, y: Double) {
        guard enabled, x.isFinite, y.isFinite, let host = overlay() else { return }
        let scale = UIScreen.main.nativeScale > 0 ? UIScreen.main.nativeScale : 1
        let fixed = CGPoint(x: CGFloat(x) / scale, y: CGFloat(y) / scale)
        let point = host.convert(fixed, from: UIScreen.main.fixedCoordinateSpace)
        if phase == 2 {
            guard let dot = dots.removeValue(forKey: finger) else { return }
            dot.center = point
            UIView.animate(withDuration: 0.25, animations: { dot.alpha = 0 }) { _ in dot.removeFromSuperview() }
            return
        }
        // move của ngón CHƯA down (không có điểm) -> bỏ qua: không tạo điểm mồ côi không bao giờ được nhả (R9-06).
        if phase == 1 {
            dots[finger]?.center = point
            return
        }
        let dot = dots[finger] ?? makeDot(finger, in: host)
        dots[finger] = dot
        dot.center = point
    }

    private func makeDot(_ finger: Int, in host: UIView) -> UIView {
        let size: CGFloat = 28
        let dot = UILabel(frame: CGRect(x: 0, y: 0, width: size, height: size))
        let hue = CGFloat(abs(finger) % 8) / 8
        dot.backgroundColor = UIColor(hue: hue, saturation: 0.8, brightness: 0.95, alpha: 0.55)
        dot.layer.cornerRadius = size / 2
        dot.layer.borderWidth = 2
        dot.layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
        dot.clipsToBounds = true
        dot.text = String(finger)
        dot.textAlignment = .center
        dot.font = .systemFont(ofSize: 11, weight: .bold)
        dot.textColor = .white
        dot.isUserInteractionEnabled = false
        dot.isAccessibilityElement = false
        host.addSubview(dot)
        return dot
    }

    private func overlay() -> UIView? {
        if let view = window?.rootViewController?.view, window?.windowScene?.activationState != .unattached {
            return view
        }
        teardown()
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return nil }
        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert + 1
        w.backgroundColor = .clear
        w.isUserInteractionEnabled = false           // không chặn chạm của người dùng
        let root = UIViewController()
        root.view.backgroundColor = .clear
        root.view.isUserInteractionEnabled = false
        w.rootViewController = root
        w.isHidden = false
        window = w
        return root.view
    }

    private func teardown() {
        clear()
        window?.isHidden = true
        window = nil
    }
}

/// Nối hàng đợi sự kiện chạm (PoseFeed.swift, thuần Foundation) với lớp phủ UIKit — một lần.
extension MocPoseFeed {
    static let attachOverlay: Void = {
        shared.setSink { phase, finger, x, y in MocPose.shared.touch(phase: phase, finger: finger, x: x, y: y) }
    }()
}

@_cdecl("moc_hid_show_pose")
func moc_hid_show_pose(_ on: Int32) -> Int32 {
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
