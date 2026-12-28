// PermissionManager.swift — module quản lý quyền THỐNG NHẤT của XtouchPR.
//
// Nguyên tắc (theo chỉ thị chủ dự án):
//  - KHÔNG kiểm tra quyền bằng cách đọc Entitlements.plist nguồn. Entitlement được đọc RUNTIME
//    từ chữ ký code của binary ĐÃ KÝ (EntitlementReader.c); quyền người dùng qua authorization-status
//    API chính thức của Apple; khả năng hệ thống qua API hệ thống.
//  - KHÔNG tự nâng quyền, KHÔNG vượt cơ chế bảo mật. Chỉ phản ánh trạng thái thật + xin quyền hợp lệ.
//  - Phân biệt: entitlement (ký) · capability · quyền người dùng · usage-string · provisioning ·
//    API availability iOS 15–17.
//
// Cầu C: moc_host_perm_status / moc_host_perm_request (khai __attribute__((weak)) ở AutoBridge.c).
// Engine C ánh xạ enum -> chuỗi Lua ('granted'/'denied'/'not_determined'/'restricted'/'unavailable').
// device-tested = 0 (chỉ chạy trên iPhone thật; Linux dùng stub tests/hoststub.c).

#if os(iOS)
import Foundation
import Security
import AVFoundation
import Photos
import Contacts
import UIKit
import SwiftUI

// Khớp enum trong AutoBridge.c
private let PERM_DENIED: Int32 = 0
private let PERM_GRANTED: Int32 = 1
private let PERM_NOT_DETERMINED: Int32 = 2
private let PERM_RESTRICTED: Int32 = 3
private let PERM_UNAVAILABLE: Int32 = 4
private let PERM_LIMITED: Int32 = 5        // cấp một phần (Photos chọn ảnh / Contacts iOS 18)
private let PERM_UNKNOWN_CAP: Int32 = -1

private enum PermCap: String, CaseIterable {
    case camera, photos, photos_add, contacts
    case local_network, background_refresh
    case hid, screen_capture, accelerometer, app_group, multicast
}

/// Entitlements ĐÃ KÝ trong chính tệp thực thi đang chạy (KHÔNG đọc tệp .plist nguồn).
/// SecTaskCopyValueForEntitlement không thuộc SDK iOS công khai → đọc chữ ký code qua
/// moc_read_signed_entitlements (iOS/EntitlementReader.c, chỉ đọc tệp, không private API).
private let signedEntitlements: [String: Any] = {
    guard let exe = Bundle.main.executablePath else { return [:] }
    var buf = [CChar](repeating: 0, count: 1 << 20)
    let n = moc_read_signed_entitlements(exe, &buf, buf.count)
    guard n > 0 else { return [:] }
    let data = buf.withUnsafeBytes { Data($0.prefix(Int(n))) }
    return (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any] ?? [:]
}()

/// Giá trị entitlement đã ký trong binary đang chạy (nil = không có).
func mocSignedEntitlement(_ key: String) -> Any? { signedEntitlements[key] }

private func signedEntitlementPresent(_ key: String) -> Bool {
    guard let value = signedEntitlements[key] else { return false }
    if let b = value as? Bool { return b }          // boolean entitlement: tôn trọng giá trị
    return true                                     // string/array present -> coi là có
}

private func mapAV(_ s: AVAuthorizationStatus) -> Int32 {
    switch s {
    case .authorized: return PERM_GRANTED
    case .denied: return PERM_DENIED
    case .notDetermined: return PERM_NOT_DETERMINED
    case .restricted: return PERM_RESTRICTED
    @unknown default: return PERM_UNAVAILABLE
    }
}

private func mapPhotos(_ s: PHAuthorizationStatus) -> Int32 {
    switch s {
    case .authorized: return PERM_GRANTED
    case .limited: return PERM_LIMITED
    case .denied: return PERM_DENIED
    case .notDetermined: return PERM_NOT_DETERMINED
    case .restricted: return PERM_RESTRICTED
    @unknown default: return PERM_UNAVAILABLE
    }
}

private func mapContacts(_ s: CNAuthorizationStatus) -> Int32 {
    switch s {
    case .authorized: return PERM_GRANTED
    case .denied: return PERM_DENIED
    case .notDetermined: return PERM_NOT_DETERMINED
    case .restricted: return PERM_RESTRICTED
    default:
        // iOS 18 thêm .limited (chỉ một phần danh bạ). @unknown fallback.
        if #available(iOS 18.0, *), s == .limited { return PERM_LIMITED }
        return PERM_UNAVAILABLE
    }
}

/// The display is read without a recording (iOS/ScreenGrab.c), as every `screen` command does it. Asked until it worked once: it is refused while the display sleeps.
private enum ScreenProbe {
    private static let lock = NSLock()
    private static var worked = false                              // under lock
    /// Reads the display: not on the main thread.
    static func reads() -> Bool {
        lock.lock(); let known = worked; lock.unlock()
        if known { return true }
        var w = 0.0, h = 0.0, picture: UnsafeMutablePointer<UInt8>?
        guard moc_host_screen_size(&w, &h) == 0, moc_sys_screen_rows(Int32(w), Int32(h), 0, 0, &picture) == 0 else { return false }
        free(picture)
        lock.lock(); worked = true; lock.unlock()
        return true
    }
}

private func statusFor(_ cap: PermCap) -> Int32 {
    switch cap {
    case .camera:     return mapAV(AVCaptureDevice.authorizationStatus(for: .video))
    case .photos:     return mapPhotos(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    case .photos_add: return mapPhotos(PHPhotoLibrary.authorizationStatus(for: .addOnly))
    case .contacts:   return mapContacts(CNContactStore.authorizationStatus(for: .contacts))
    case .background_refresh:
        if AppState.none { return PERM_UNAVAILABLE }
        // Phải đọc trên main thread.
        var raw: UIBackgroundRefreshStatus = .available
        if Thread.isMainThread { raw = UIApplication.shared.backgroundRefreshStatus }
        else { DispatchQueue.main.sync { raw = UIApplication.shared.backgroundRefreshStatus } }
        switch raw {
        case .available: return PERM_GRANTED
        case .denied: return PERM_DENIED
        case .restricted: return PERM_RESTRICTED
        @unknown default: return PERM_UNAVAILABLE
        }
    case .local_network:
        // iOS KHÔNG có API đọc trạng thái Local Network (chỉ nhắc khi dùng lần đầu).
        return PERM_NOT_DETERMINED
    case .hid:
        return moc_hid_available() != 0 ? PERM_GRANTED : PERM_UNAVAILABLE       // what touch.* and key.* ask themselves
    case .app_group:
        // Có khoá trong chữ ký chưa đủ: phải là đúng nhóm mà widget và phần mở rộng ghi màn hình dùng.
        return MocShared.appGroupAvailable ? PERM_GRANTED : PERM_UNAVAILABLE
    case .multicast:
        // Nhận/gửi UDP broadcast + multicast (Apple duyệt theo đơn). Thiếu: chỉ quét từng địa chỉ.
        return signedEntitlementPresent("com.apple.developer.networking.multicast") ? PERM_GRANTED : PERM_UNAVAILABLE
    case .screen_capture:
        return ScreenLook.now().status
    case .accelerometer:
        // Không có cơ chế công khai -> UNAVAILABLE.
        return PERM_UNAVAILABLE
    }
}

/// One look at both ways to the picture of the display: what is said about it comes from the same moment. Not on the main thread.
private struct ScreenLook {
    let direct: Bool, state: ScreenBroadcast.State
    static func now() -> ScreenLook { .init(direct: ScreenProbe.reads(), state: ScreenBroadcast.state) }
    var recordable: Bool { state == .idle || state == .live }
    var status: Int32 {
        if direct { return PERM_GRANTED }                              // what `screen` commands do; permission.status said "unavailable" while they worked
        // Đường chính thức: ReplayKit Broadcast (người dùng tự bấm bắt đầu). Cần phần mở rộng trong gói + App Group.
        switch state {
        case .live: return PERM_GRANTED
        case .idle: return PERM_NOT_DETERMINED
        case .notBuilt, .noAppGroup: return PERM_UNAVAILABLE
        }
    }
    var title: String {
        if direct { return tr("Đọc thẳng màn hình, không cần bấm ghi") }
        switch state {
        case .live, .idle: return tr("Bấm nút ghi để bắt đầu; iOS luôn hiện dấu đang ghi")
        case .noAppGroup: return tr("Cần App Group cho ứng dụng và phần mở rộng ghi")
        case .notBuilt: return tr("Bản build này không có phần mở rộng ghi màn hình")
        }
    }
}

/// Xin quyền (chỉ user-permission). Chặn tới khi người dùng trả lời hoặc `stopped`; trả trạng thái lúc đó.
/// KHÔNG tự nâng quyền: chỉ hiện prompt hệ thống hợp lệ. Cap khác -> trả trạng thái hiện tại.
private func requestFor(_ cap: PermCap, stopped: () -> Bool) -> Int32 {
    switch cap {
    case .camera:
        if AVCaptureDevice.authorizationStatus(for: .video) != .notDetermined { return statusFor(cap) }
        let _: Void? = StopWait.value(stopped: stopped) { done in AVCaptureDevice.requestAccess(for: .video) { _ in done(()) } }
        return statusFor(cap)
    case .contacts:
        if CNContactStore.authorizationStatus(for: .contacts) != .notDetermined { return statusFor(cap) }
        let _: Void? = StopWait.value(stopped: stopped) { done in CNContactStore().requestAccess(for: .contacts) { _, _ in done(()) } }
        return statusFor(cap)
    case .photos:
        if PHPhotoLibrary.authorizationStatus(for: .readWrite) != .notDetermined { return statusFor(cap) }
        let _: Void? = StopWait.value(stopped: stopped) { done in PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in done(()) } }
        return statusFor(cap)
    case .photos_add:
        if PHPhotoLibrary.authorizationStatus(for: .addOnly) != .notDetermined { return statusFor(cap) }
        let _: Void? = StopWait.value(stopped: stopped) { done in PHPhotoLibrary.requestAuthorization(for: .addOnly) { _ in done(()) } }
        return statusFor(cap)
    default:
        // local_network: kích hoạt bằng chính kết nối (không có API xin riêng).
        // background_refresh: do người dùng bật trong Cài đặt — không xin lập trình được.
        // entitlement: không xin runtime — do ký vào binary.
        return statusFor(cap)
    }
}

@_cdecl("moc_host_perm_status")
public func moc_host_perm_status(_ cap: UnsafePointer<CChar>?) -> Int32 {
    guard let cap = cap, let c = PermCap(rawValue: String(cString: cap)) else { return PERM_UNKNOWN_CAP }
    return statusFor(c)
}

@_cdecl("moc_host_perm_request")
public func moc_host_perm_request(_ cap: UnsafePointer<CChar>?) -> Int32 {
    guard let cap = cap, let c = PermCap(rawValue: String(cString: cap)) else { return PERM_UNKNOWN_CAP }
    return requestFor(c, stopped: { moc_host_should_stop() != 0 })
}

// ---------- Màn hình "Quyền truy cập": trạng thái RUNTIME thật + xin quyền người dùng hợp lệ ----------
private func permTitle(_ c: PermCap) -> String {
    switch c {
    case .camera: return tr("Camera")
    case .photos: return tr("Thư viện ảnh (đọc/ghi)")
    case .photos_add: return tr("Thư viện ảnh (chỉ thêm)")
    case .contacts: return tr("Danh bạ")
    case .local_network: return tr("Mạng cục bộ")
    case .background_refresh: return tr("Làm mới nền")
    case .hid: return tr("Chạm/phím (HID)")
    case .screen_capture: return tr("Chụp toàn màn hình")
    case .accelerometer: return tr("Mô phỏng cảm biến")
    case .app_group: return tr("App Group (Widget)")
    case .multicast: return tr("Tìm thiết bị bằng broadcast")
    }
}

private func permKindTitle(_ c: PermCap) -> String {
    switch c {
    case .camera, .photos, .photos_add, .contacts: return tr("Quyền người dùng")
    case .local_network: return tr("Quyền mạng — iOS hỏi khi kết nối lần đầu")
    case .background_refresh: return tr("Cài đặt hệ thống")
    case .screen_capture: return ""                                    // ScreenLook.title
    case .hid, .accelerometer, .app_group, .multicast: return tr("Entitlement — Apple cấp khi ký")
    }
}

private func permStatusTitle(_ c: PermCap, _ s: Int32) -> String {
    if c == .local_network { return tr("iOS không cho đọc") }
    switch s {
    case PERM_GRANTED: return tr("Đã cấp")
    case PERM_LIMITED: return tr("Cấp một phần")
    case PERM_DENIED: return tr("Bị từ chối")
    case PERM_RESTRICTED: return tr("Bị hạn chế")
    case PERM_NOT_DETERMINED: return tr("Chưa hỏi")
    default: return tr("Không khả dụng")
    }
}

private func permStatusColor(_ s: Int32) -> Color {
    switch s {
    case PERM_GRANTED: return AppTheme.good
    case PERM_LIMITED: return AppTheme.warn
    case PERM_DENIED, PERM_RESTRICTED: return .red
    default: return .secondary
    }
}

struct PermissionsView: View {
    private struct Row: Identifiable {
        let cap: PermCap
        let status: Int32
        var screen: ScreenLook?                                    // of the row of the display
        var id: String { cap.rawValue }
    }
    @State private var rows: [Row] = []
    @State private var requesting: String?
    @State private var round = 0

    var body: some View {
        List {
            Section(footer: Text(tr("Quyền người dùng xin trực tiếp tại đây. Entitlement do Apple cấp và ký vào ứng dụng — không xin được lúc chạy; XtouchPR không tự nâng quyền."))) {
                if rows.isEmpty { ProgressView() }
                ForEach(rows) { r in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(permTitle(r.cap))
                            Text(r.screen?.title ?? permKindTitle(r.cap)).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        if r.screen?.recordable == true { BroadcastButton().frame(width: 44, height: 44) }
                        if requesting == r.id {
                            ProgressView()
                        } else if r.status == PERM_NOT_DETERMINED && ([.camera, .photos, .photos_add, .contacts] as [PermCap]).contains(r.cap) {
                            Button(tr("Xin quyền")) { request(r.cap) }
                                .buttonStyle(.borderless)
                                .disabled(requesting != nil)
                        }
                        Text(permStatusTitle(r.cap, r.status))
                            .font(.callout)
                            .foregroundColor(permStatusColor(r.status))
                    }
                }
            }
            Section {
                Button(tr("Mở Cài đặt iOS")) {
                    if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) { ok in if !ok { AppNotices.shared.fail(String(format: tr("Không mở được %@."), tr("Cài đặt iOS"))) } } }
                }
                Button(tr("Làm mới")) { round += 1 }
            }
        }
        .navigationTitle(tr("Quyền truy cập"))
        .task(id: round) { await reload() }
        .onScenePhase { p in if p == .active { round += 1 } }   // quay lại từ Cài đặt iOS
    }

    /// Beside the screen: the first picture of the display and the file shared with the recording take their time.
    private func reload() async {
        let got = await Task.detached(priority: .userInitiated) { () -> [Row] in
            // iOS lets no program feed the sensors: nothing to grant there.
            PermCap.allCases.filter { $0 != .accelerometer }.map { cap in
                guard cap == .screen_capture else { return Row(cap: cap, status: statusFor(cap)) }
                let look = ScreenLook.now()
                return Row(cap: cap, status: look.status, screen: look)
            }
        }.value
        if !Task.isCancelled { rows = got }
    }

    // requestFor chặn bằng semaphore tới khi người dùng trả lời → chạy luồng nền, main vẫn rảnh để hiện hộp thoại.
    private func request(_ cap: PermCap) {
        requesting = cap.rawValue
        DispatchQueue.global(qos: .userInitiated).async {
            _ = requestFor(cap, stopped: { false })
            DispatchQueue.main.async { requesting = nil; round += 1 }
        }
    }
}
#endif
