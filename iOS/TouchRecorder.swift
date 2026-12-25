#if os(iOS)
import Combine
import Foundation
import UIKit

/// "Record" of the original: what the fingers and buttons do on the whole device becomes a script in "Script của tôi". Runs where scripts run: in the service, else in the application. Main thread.
@MainActor final class TouchRecorder: ObservableObject {
    static let shared = TouchRecorder()
    static let upKey = "recordVolumeUp", downKey = "recordVolumeDown", oldKey = "recordLegacyFormat"
    @Published private(set) var on = false
    /// Name of the last recording.
    @Published private(set) var last = ""

    /// nil: it records, or will be told by the service.
    @discardableResult func begin() -> String? {
        if ServiceClient.phase != .alone { ServiceClient.order { there in if there { ServiceClient.shared.send(["op": "record", "on": true]) } else { self.begin() } }; return nil }
        guard !on else { return nil }
        switch moc_record_begin(UserDefaults.standard.bool(forKey: Self.oldKey) ? 0 : 1) {
        case 0: on = true; MocToast.show(VolumeKeys.enabled ? tr("Bắt đầu ghi thao tác. Bấm phím âm lượng để dừng.") : tr("Bắt đầu ghi thao tác. Dừng trong XtouchPR hoặc trên web."), orien: 0); return nil
        case 1: return tr("Một script đang ghi thao tác.")
        default: return tr("Hệ thống từ chối. Hãy cài bằng TrollStore để giữ đủ quyền.")
        }
    }
    /// The file, or why there is none. Asks nothing and shows nothing.
    @discardableResult func end() -> Result<URL, XppPackage.Failure> {
        if ServiceClient.phase != .alone { ServiceClient.order { there in if there { ServiceClient.shared.send(["op": "record", "on": false]) } else { self.end() } }; return .failure(.init(message: "")) }
        guard on else { return .failure(.init(message: tr("Không có bản ghi nào đang chạy."))) }
        on = false
        let raw = moc_record_end(), u = UserDefaults.standard
        defer { free(raw) }
        let old = u.bool(forKey: Self.oldKey), text = raw.map { String(cString: $0) } ?? ""
        let lines = TouchRecording.clean(text, up: u.bool(forKey: Self.upKey), down: u.bool(forKey: Self.downKey))
        guard lines.contains(where: { $0.contains("touch.on") || $0.contains("key.") }) else { return .failure(.init(message: tr("Chưa có thao tác nào để ghi."))) }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyyMMddHHmmss"
        let now = Date(), name = "rec_" + f.string(from: now) + ".lua", file = Explorer.scripts.appendingPathComponent(name)
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        do {
            try FileManager.default.createDirectory(at: Explorer.scripts, withIntermediateDirectories: true)
            try Data(TouchRecording.script(lines, old: old, at: f.string(from: now)).utf8).write(to: file, options: .atomic)
        } catch { return .failure(.init(message: error.localizedDescription)) }
        last = name
        FolderEvents.post(Explorer.scripts)
        return .success(file)
    }
    /// By a volume button or in the application: the result is told on top of whatever is in front.
    func endAndTell() {
        guard ServiceClient.phase == .alone else { end(); return }             // the service tells it
        let text: String
        switch end() {
        case .success(let f): text = String(format: tr("Đã ghi xong, lưu vào “%@”."), f.lastPathComponent)
        case .failure(let e): text = e.message
        }
        guard !text.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async { _ = SystemAlert.choose(title: "XtouchPR", message: text, buttons: ["OK"], seconds: 15, stop: { false }) }
    }
    func follow(_ on: Bool, _ last: String) {
        if self.on != on { self.on = on }
        if self.last != last { self.last = last; if !last.isEmpty { FolderEvents.post(Explorer.scripts) } }
    }
}
#endif
