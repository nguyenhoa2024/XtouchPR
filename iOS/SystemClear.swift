// SystemClear.swift — host iOS cho clear.* OWN-SCOPE (chỉ dữ liệu CHÍNH app XtouchPR).
// Khớp extern WEAK trong iOS/AutoBridge.c: moc_host_clear_cookies/caches/keychain.
//
// NGUYÊN TẮC BẢO VỆ DỮ LIỆU (theo chỉ thị chủ dự án):
//  - KHÔNG đụng thư mục Documents (script/cấu hình người dùng) — chỉ xoá Caches (dữ liệu tái tạo được).
//  - Keychain: CHỈ xoá generic-password KHÔNG thuộc service được bảo vệ (license 'MocLicense',
//    web-control 'MocWebControl'); bỏ qua item không rõ service; KHÔNG đụng cert/key/identity.
//  - Phạm vi = chính app này, KHÔNG hệ thống/app khác (khác bản gốc — ghi rõ trong docs, KHÔNG gọi FULL).
//  - KHÔNG tự nâng quyền, KHÔNG bypass sandbox. device-tested = 0 (chỉ chạy iPhone thật).
#if os(iOS)
import Foundation
import Security
import WebKit
import Darwin

private func scSetErr(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int, _ m: String) {
    if let err, errcap > 0 { strlcpy(err, m, errcap) }
}
// Các host chặn luồng (WKWebsiteDataStore trên main + semaphore). Engine chạy off-main;
// nếu lỡ gọi trên main thì main.async + sem.wait() sẽ DEADLOCK → từ chối sớm.
private func scOffMainOK() -> Bool { return !Thread.isMainThread }

/// Keychain service KHÔNG được xoá (bảo vệ license + web-control credentials).
private let scProtectedServices: Set<String> = ["MocLicense", "MocWebControl"]

// ---------- clear.cookies: cookie của CHÍNH app (HTTPCookieStorage + WKWebsiteDataStore) ----------
@_cdecl("moc_host_clear_cookies")
func moc_host_clear_cookies(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    guard scOffMainOK() else { scSetErr(err, errcap, "clear.cookies: không được gọi trên main thread"); return 1 }
    if let cookies = HTTPCookieStorage.shared.cookies {
        for c in cookies { HTTPCookieStorage.shared.deleteCookie(c) }
    }
    let types: Set<String> = [WKWebsiteDataTypeCookies, WKWebsiteDataTypeDiskCache,
                              WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeLocalStorage,
                              WKWebsiteDataTypeSessionStorage]
    let sem = DispatchSemaphore(value: 0)
    DispatchQueue.main.async {
        WKWebsiteDataStore.default().removeData(ofTypes: types,
                                                modifiedSince: Date(timeIntervalSince1970: 0)) { sem.signal() }
    }
    sem.wait()
    return 0
}

// ---------- clear.caches: xoá nội dung thư mục Caches của CHÍNH app (KHÔNG đụng Documents) ----------
@_cdecl("moc_host_clear_caches")
func moc_host_clear_caches(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    guard let caches = AppScope.caches else {          // không container: chỉ thư mục con của ứng dụng, KHÔNG phải Caches chung của hệ thống
        scSetErr(err, errcap, "clear.caches: không tìm được thư mục Caches"); return 1
    }
    let failed = AppScope.empty(caches, home: URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true))                  // theo bộ mô tả tệp, không đi theo liên kết
    if let first = failed.first { scSetErr(err, errcap, "clear.caches: \(failed.count) mục không xoá được (\(first))"); return 1 }
    return 0
}

// ---------- clear.keychain: xoá generic-password của app TRỪ service được bảo vệ ----------
@_cdecl("moc_host_clear_keychain")
func moc_host_clear_keychain(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecReturnAttributes as String: true,
        kSecMatchLimit as String: kSecMatchLimitAll
    ]
    var out: CFTypeRef?
    let st = SecItemCopyMatching(query as CFDictionary, &out)
    if st == errSecItemNotFound { return 0 }                 // không có item -> coi như xong
    if st != errSecSuccess {
        scSetErr(err, errcap, "clear.keychain: không đọc được keychain (OSStatus \(st))"); return 1
    }
    guard let items = out as? [[String: Any]] else {
        scSetErr(err, errcap, "clear.keychain: dữ liệu keychain không đọc được"); return 1
    }
    // Bản ký có nhiều keychain-access-groups thấy cả mục của hệ thống/ứng dụng khác: chỉ xoá mục thuộc nhóm của CHÍNH ứng dụng.
    let own = mocSignedEntitlement("application-identifier") as? String
    guard let own, !own.isEmpty else { scSetErr(err, errcap, "clear.keychain: không xác định được nhóm keychain của ứng dụng"); return 1 }
    let mine = items.filter { AppScope.ownsKeychainItem(group: $0[kSecAttrAccessGroup as String] as? String, identifier: own) }
    var failed: [String] = []
    for svc in Set(mine.compactMap { $0[kSecAttrService as String] as? String }) {  // không rõ service -> bỏ qua (an toàn)
        if scProtectedServices.contains(svc) { continue }                            // BẢO VỆ license/web-control
        let del: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: svc,
            kSecAttrAccessGroup as String: own
        ]
        let ds = SecItemDelete(del as CFDictionary)          // lỗi riêng lẻ -> ghi nhận, vẫn xoá tiếp
        if ds != errSecSuccess && ds != errSecItemNotFound { failed.append("\(svc) (OSStatus \(ds))") }
    }
    if !failed.isEmpty {
        scSetErr(err, errcap, "clear.keychain: không xoá được \(failed.count) service: " + failed.prefix(3).joined(separator: ", "))
        return 1
    }
    return 0
}
#endif
