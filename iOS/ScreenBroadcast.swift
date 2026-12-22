#if os(iOS)
import Foundation
import ReplayKit
import SwiftUI

/// Khung hình TOÀN màn hình do người dùng bật ghi (ReplayKit Broadcast — API công khai của Apple). Cần: phần mở rộng MocBroadcast trong gói (project.broadcast.yml) và App
/// Group cho cả hai. Thiếu một trong hai -> `state` nói rõ, `screen.*` vẫn chụp cửa sổ của chính XtouchPR như trước. Chưa chạy trên thiết bị.
enum ScreenBroadcast {
    enum State { case notBuilt, noAppGroup, idle, live }

    /// Bundle ID của phần mở rộng đang nằm trong ứng dụng (đọc gói đã cài, không đoán).
    static let extensionID: String? = {
        guard let dir = Bundle.main.builtInPlugInsURL,
              let kids = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return nil }
        for k in kids where k.pathExtension == "appex" {
            guard let b = Bundle(url: k), let x = b.object(forInfoDictionaryKey: "NSExtension") as? [String: Any],
                  x["NSExtensionPointIdentifier"] as? String == "com.apple.broadcast-services-upload" else { continue }
            return b.bundleIdentifier
        }
        return nil
    }()

    private static let lock = NSLock()
    private static var share: OpaquePointer?

    /// Mở tệp chung (giữ mở); phần mở rộng chưa chạy lần nào -> chưa có tệp.
    private static func opened() -> OpaquePointer? {
        if share == nil, let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: MocShared.appGroup) {
            share = moc_frame_open(dir.appendingPathComponent(MocShared.frameFile).path, 0)
        }
        return share
    }

    static var state: State {
        guard extensionID != nil else { return .notBuilt }
        guard MocShared.appGroupAvailable else { return .noAppGroup }
        lock.lock(); defer { lock.unlock() }
        guard let s = opened() else { return .idle }
        let age = moc_frame_age(s)
        return age >= 0 && age <= 3 ? .live : .idle
    }

    /// Khung mới nhất, RGBA, co về đúng `width` × `height` (toạ độ pixel thiết bị). nil = không có phiên ghi / khung đang nằm ngang (chưa hỗ trợ xoay).
    /// Vùng nhớ do malloc — bên gọi free().
    static func frame(width: Int, height: Int) -> UnsafeMutablePointer<UInt8>? {
        guard state == .live else { return nil }
        lock.lock(); defer { lock.unlock() }
        guard let s = opened() else { return nil }
        var w: Int32 = 0, h: Int32 = 0, o: Int32 = 0
        var data: UnsafeMutablePointer<UInt8>?
        // Kiểm hướng và co giãn trên CÙNG một khung (trong C); hướng lệch -> 4.
        return moc_frame_read(s, 3, Int32(width), Int32(height), &w, &h, &o, &data) == 0 ? data : nil
    }
}

/// Nút hệ thống mở bảng ghi màn hình của iOS, chọn sẵn phần mở rộng của XtouchPR.
struct BroadcastButton: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let v = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        v.preferredExtension = ScreenBroadcast.extensionID
        v.showsMicrophoneButton = false
        return v
    }
    func updateUIView(_ v: RPSystemBroadcastPickerView, context: Context) {}
}
#endif
