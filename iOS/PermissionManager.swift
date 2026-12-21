// PermissionManager.swift — module quản lý quyền THỐNG NHẤT của XtouchPR.
//
// Nguyên tắc (theo chỉ thị chủ dự án):
//  - KHÔNG kiểm tra quyền bằng cách đọc Entitlements.plist nguồn. Entitlement được đọc RUNTIME
//    từ binary ĐÃ KÝ qua SecTaskCopyValueForEntitlement; quyền người dùng qua authorization-status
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

// Khớp enum trong AutoBridge.c
private let PERM_DENIED: Int32 = 0
private let PERM_GRANTED: Int32 = 1
private let PERM_NOT_DETERMINED: Int32 = 2
private let PERM_RESTRICTED: Int32 = 3
private let PERM_UNAVAILABLE: Int32 = 4
private let PERM_UNKNOWN_CAP: Int32 = -1

private enum PermCap: String {
    case camera, photos, photos_add, contacts
    case local_network, background_refresh
    case hid, screen_capture, accelerometer, app_group
}

/// Đọc entitlement ĐÃ KÝ vào binary đang chạy (KHÔNG đọc tệp .plist nguồn).
private func signedEntitlementPresent(_ key: String) -> Bool {
    guard let task = SecTaskCreateFromSelf(nil) else { return false }
    guard let value = SecTaskCopyValueForEntitlement(task, key as CFString, nil) else { return false }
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
    case .authorized, .limited: return PERM_GRANTED   // 'limited' coi như đủ dùng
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
        // iOS 18 thêm .limited; coi như đủ dùng. @unknown fallback.
        if #available(iOS 18.0, *), s == .limited { return PERM_GRANTED }
        return PERM_UNAVAILABLE
    }
}

private func statusFor(_ cap: PermCap) -> Int32 {
    switch cap {
    case .camera:     return mapAV(AVCaptureDevice.authorizationStatus(for: .video))
    case .photos:     return mapPhotos(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    case .photos_add: return mapPhotos(PHPhotoLibrary.authorizationStatus(for: .addOnly))
    case .contacts:   return mapContacts(CNContactStore.authorizationStatus(for: .contacts))
    case .background_refresh:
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
        // HID private entitlement (nếu Apple cấp + ký vào binary).
        return (signedEntitlementPresent("com.apple.private.hid.client.event-dispatch")
             || signedEntitlementPresent("com.apple.private.hid.client.service-protected"))
            ? PERM_GRANTED : PERM_UNAVAILABLE
    case .app_group:
        return signedEntitlementPresent("com.apple.security.application-groups")
            ? PERM_GRANTED : PERM_UNAVAILABLE
    case .screen_capture, .accelerometer:
        // Chưa có entitlement công khai được định nghĩa cho các năng lực này -> UNAVAILABLE (trung thực).
        // Khi chủ dự án xác định entitlement chính thức, bổ sung signedEntitlementPresent(<key>) tại đây.
        return PERM_UNAVAILABLE
    }
}

/// Xin quyền (chỉ user-permission). Chặn tới khi người dùng trả lời; trả trạng thái SAU khi xin.
/// KHÔNG tự nâng quyền: chỉ hiện prompt hệ thống hợp lệ. Cap khác -> trả trạng thái hiện tại.
private func requestFor(_ cap: PermCap) -> Int32 {
    switch cap {
    case .camera:
        if AVCaptureDevice.authorizationStatus(for: .video) != .notDetermined { return statusFor(cap) }
        let sem = DispatchSemaphore(value: 0)
        AVCaptureDevice.requestAccess(for: .video) { _ in sem.signal() }
        sem.wait()
        return statusFor(cap)
    case .contacts:
        if CNContactStore.authorizationStatus(for: .contacts) != .notDetermined { return statusFor(cap) }
        let sem = DispatchSemaphore(value: 0)
        CNContactStore().requestAccess(for: .contacts) { _, _ in sem.signal() }
        sem.wait()
        return statusFor(cap)
    case .photos:
        if PHPhotoLibrary.authorizationStatus(for: .readWrite) != .notDetermined { return statusFor(cap) }
        let sem = DispatchSemaphore(value: 0)
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in sem.signal() }
        sem.wait()
        return statusFor(cap)
    case .photos_add:
        if PHPhotoLibrary.authorizationStatus(for: .addOnly) != .notDetermined { return statusFor(cap) }
        let sem = DispatchSemaphore(value: 0)
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { _ in sem.signal() }
        sem.wait()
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
    return requestFor(c)
}
#endif
