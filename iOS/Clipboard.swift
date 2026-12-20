import Foundation
#if os(iOS)
import UIKit
import CoreGraphics
import Darwin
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

@_cdecl("moc_host_clip_get_url")
func moc_host_clip_get_url(_ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    var rc: Int32 = 1
    let work: () -> Void = {
        guard let url = UIPasteboard.general.url, let copy = strdup(url.absoluteString) else { return }
        out.pointee = copy  // engine free()
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set_url")
func moc_host_clip_set_url(_ url: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let url, let value = URL(string: String(cString: url)) else { return 1 }
    let work = { UIPasteboard.general.url = value }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has_url")
func moc_host_clip_has_url() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasURLs ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 1
    #endif
}

#if os(iOS)
// Trần RGBA đã giải mã cho ảnh clipboard: 256 MiB (đủ cho ảnh ~8192×8192).
// Chặn cấp phát khổng lồ từ ảnh dựng méo trước khi gọi malloc, thay vì dựa vào
// malloc thất bại ở kích thước tới 16 GiB.
private let clipImageMaxBytes = 256 * 1024 * 1024
private func clipImageSize(_ width: Int, _ height: Int) -> Int? {
    guard width > 0, height > 0, width <= 65536, height <= 65536,
          width <= Int.max / 4 / height else { return nil }
    let n = width * 4 * height
    guard n <= clipImageMaxBytes else { return nil }
    return n
}

// Như ImageCodec.swift, RGBA premultiplied có thể khác RGBA thẳng khi ảnh bán trong suốt.
private func clipContext(_ data: UnsafeMutableRawPointer?, _ width: Int, _ height: Int) -> CGContext? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    return CGContext(data: data, width: width, height: height, bitsPerComponent: 8,
                     bytesPerRow: width * 4, space: space,
                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue |
                                 CGImageAlphaInfo.premultipliedLast.rawValue)
}
#endif

@_cdecl("moc_host_clip_get_image")
func moc_host_clip_get_image(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                             _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let w, let h, let rgba else { return 1 }
    var image: CGImage?
    let work = { image = UIPasteboard.general.image?.cgImage }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    guard let cg = image else { return 1 }
    let width = cg.width, height = cg.height
    guard let n = clipImageSize(width, height), let buf = malloc(n) else { return 1 }
    memset(buf, 0, n)
    guard let context = clipContext(buf, width, height) else {
        free(buf)
        return 1
    }
    context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
    w.pointee = Int32(width)
    h.pointee = Int32(height)
    rgba.pointee = buf.assumingMemoryBound(to: UInt8.self)  // engine free()
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set_image")
func moc_host_clip_set_image(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?) -> Int32 {
    #if os(iOS)
    let width = Int(w), height = Int(h)
    guard let rgba, let n = clipImageSize(width, height),
          let context = clipContext(nil, width, height), let data = context.data else { return 1 }
    // CoreGraphics sở hữu vùng nhớ riêng, engine có thể free(rgba) ngay khi hàm trả về.
    memcpy(data, rgba, n)
    guard let cg = context.makeImage() else { return 1 }
    let work = { UIPasteboard.general.image = UIImage(cgImage: cg) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has_image")
func moc_host_clip_has_image() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasImages ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 1
    #endif
}

@_cdecl("moc_host_pb_get")
func moc_host_pb_get(_ utiC: UnsafePointer<CChar>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                     _ len: UnsafeMutablePointer<Int>?) -> Int32 {
    #if os(iOS)
    guard let utiC, let out, let len else { return 1 }
    let uti = String(cString: utiC)
    let work = { UIPasteboard.general.data(forPasteboardType: uti) }
    guard let d = Thread.isMainThread ? work() : DispatchQueue.main.sync(execute: work),
          let raw = malloc(max(1, d.count)) else { return 1 }
    d.withUnsafeBytes { bytes in
        if !bytes.isEmpty, let base = bytes.baseAddress {
            memcpy(raw, base, bytes.count)
        }
    }
    out.pointee = raw.assumingMemoryBound(to: UInt8.self)  // engine free()
    len.pointee = d.count
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_pb_set")
func moc_host_pb_set(_ utiC: UnsafePointer<CChar>?, _ data: UnsafePointer<UInt8>?, _ len: Int) -> Int32 {
    #if os(iOS)
    guard let utiC, len >= 0 else { return 1 }
    let uti = String(cString: utiC)
    let d: Data
    if len == 0 {
        d = Data()
    } else {
        guard let data else { return 1 }
        d = Data(bytes: data, count: len)
    }
    let work = { UIPasteboard.general.setData(d, forPasteboardType: uti) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}
