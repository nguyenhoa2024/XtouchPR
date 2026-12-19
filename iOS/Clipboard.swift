import Foundation
#if os(iOS)
import UIKit
#endif

// Host hook clipboard cho engine automation (AutoBridge.c). Dùng UIPasteboard của chính app.
// Text UTF-8. UIPasteboard phải truy cập trên main thread. Trên iOS 14+ việc ĐỌC pasteboard
// có thể hiện thông báo "đã dán từ…" cho người dùng — hành vi hệ thống, không chặn được.
// KHÔNG cần entitlement đặc biệt (pasteboard chung là API công khai). Hành vi thật chờ thiết bị.

// get: host malloc chuỗi UTF-8 NUL-terminated (engine tự free()). Trả 0 nếu có text, 1 nếu không.
@_cdecl("moc_host_clip_get")
func moc_host_clip_get(_ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    var rc: Int32 = 1
    let work: () -> Void = {
        guard let s = UIPasteboard.general.string else { return }
        let bytes = Array(s.utf8)
        guard let raw = malloc(bytes.count + 1) else { return }
        let buf = raw.assumingMemoryBound(to: CChar.self)
        bytes.withUnsafeBytes { if let base = $0.baseAddress, bytes.count > 0 { memcpy(buf, base, bytes.count) } }
        buf[bytes.count] = 0
        out.pointee = buf
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set")
func moc_host_clip_set(_ s: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let s else { return 1 }
    let str = String(cString: s)
    let work = { UIPasteboard.general.string = str }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has")
func moc_host_clip_has() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasStrings ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 0
    #endif
}

@_cdecl("moc_host_clip_clear")
func moc_host_clip_clear() -> Int32 {
    #if os(iOS)
    let work = { UIPasteboard.general.items = [] }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 0
    #endif
}
