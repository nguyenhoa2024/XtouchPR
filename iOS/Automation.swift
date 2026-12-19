import Foundation
#if canImport(Combine)
import Combine
#endif
#if os(iOS)
import UIKit
import Vision
import CoreGraphics
#endif

// Lớp host cho engine automation (AutoBridge.c). Chạy script trên luồng nền,
// gom log, cung cấp cờ Dừng. Bơm chạm/phím thật ở HID.c (iOS). Chụp/OCR/giải mã ảnh ở dưới.
final class AutomationHost: ObservableObject {
    static let shared = AutomationHost()

    @Published private(set) var log: [String] = []
    @Published private(set) var running = false
    @Published private(set) var lastError: String?

    private let lock = NSLock()
    private var _stop = false
    private let queue = DispatchQueue(label: "vn.moc.automation")

    var stopRequested: Bool { lock.lock(); defer { lock.unlock() }; return _stop }
    func requestStop() { lock.lock(); _stop = true; lock.unlock() }

    func appendLog(_ s: String) {
        DispatchQueue.main.async {
            self.log.append(s)
            if self.log.count > 1000 { self.log.removeFirst(self.log.count - 1000) }
        }
    }
    func clear() { log = []; lastError = nil }

    func run(_ code: String) {
        guard !running else { return }
        lock.lock(); _stop = false; lock.unlock()
        running = true
        lastError = nil
        appendLog("▶︎ " + tr("Bắt đầu"))
        queue.async {
            var buffer = [CChar](repeating: 0, count: 4096)
            let rc = buffer.withUnsafeMutableBufferPointer { moc_auto_run(code, $0.baseAddress, $0.count) }
            let msg = buffer.withUnsafeBufferPointer { String(validatingUTF8: $0.baseAddress!) } ?? ""
            DispatchQueue.main.async {
                if rc != 0 {
                    let m = msg.isEmpty ? tr("Lỗi không rõ") : msg
                    self.log.append("⛔︎ " + m)
                    self.lastError = m
                } else {
                    self.log.append("✓ " + tr("Xong"))
                }
                self.running = false
            }
        }
    }
}

// ===== Hàm host để C (AutoBridge.c) gọi ngược =====

@_cdecl("moc_host_should_stop")
func moc_host_should_stop() -> Int32 { AutomationHost.shared.stopRequested ? 1 : 0 }

@_cdecl("moc_host_log")
func moc_host_log(_ m: UnsafePointer<CChar>?) { if let m { AutomationHost.shared.appendLog(String(cString: m)) } }

@_cdecl("moc_host_toast")
func moc_host_toast(_ m: UnsafePointer<CChar>?) { if let m { AutomationHost.shared.appendLog("🔔 " + String(cString: m)) } }

@_cdecl("moc_host_screen_size")
func moc_host_screen_size(_ w: UnsafeMutablePointer<Double>?, _ h: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    let b = UIScreen.main.nativeBounds
    w?.pointee = Double(b.width); h?.pointee = Double(b.height)
    return 0
    #else
    return 1
    #endif
}

// Chụp khung hình -> buffer RGBA8888 do malloc (engine tự free()).
// Bản này chụp CỬA SỔ CỦA MOC (được nền tảng cho phép). Chụp TOÀN MÀN HÌNH (app khác)
// cần quyền/entitlement riêng — xem .ai/mktouch/PERMISSIONS.md.
@_cdecl("moc_host_capture")
func moc_host_capture(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                      _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    var rc: Int32 = 1
    let work: () -> Void = {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.first
        guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else { return }
        let scale = window.screen.scale
        let pw = Int(window.bounds.width * scale), ph = Int(window.bounds.height * scale)
        guard pw > 0, ph > 0, let buf = malloc(pw * ph * 4) else { return }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                                  bytesPerRow: pw * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return }
        ctx.scaleBy(x: scale, y: scale)
        window.layer.render(in: ctx)
        w?.pointee = Int32(pw); h?.pointee = Int32(ph)
        out?.pointee = buf.assumingMemoryBound(to: UInt8.self)
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

// OCR bằng Apple Vision (API công khai, không cần quyền đặc biệt).
@_cdecl("moc_host_ocr")
func moc_host_ocr(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                  _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    #if os(iOS)
    guard let rgba, let out, w > 0, h > 0, cap > 1 else { return 1 }
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: UnsafeMutableRawPointer(mutating: rgba),
                              width: Int(w), height: Int(h), bitsPerComponent: 8,
                              bytesPerRow: Int(w) * 4, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let cg = ctx.makeImage() else { return 1 }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate
    req.recognitionLanguages = ["vi", "en"]
    let handler = VNImageRequestHandler(cgImage: cg, options: [:])
    do { try handler.perform([req]) } catch { return 1 }
    let obs = (req.results as? [VNRecognizedTextObservation]) ?? []
    let text = obs.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    let bytes = Array(text.utf8.prefix(cap - 1))
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress { memcpy(out, base, $0.count) } }
    out[bytes.count] = 0
    return 0
    #else
    return 1
    #endif
}

// Giải mã ảnh mẫu (png/jpg...) -> RGBA8888 malloc (engine tự free()).
@_cdecl("moc_host_decode")
func moc_host_decode(_ path: UnsafePointer<CChar>?, _ w: UnsafeMutablePointer<Int32>?,
                     _ h: UnsafeMutablePointer<Int32>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let path, let cg = UIImage(contentsOfFile: String(cString: path))?.cgImage else { return 1 }
    let pw = cg.width, ph = cg.height
    guard pw > 0, ph > 0, let buf = malloc(pw * ph * 4) else { return 1 }
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                              bytesPerRow: pw * 4, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return 1 }
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))
    w?.pointee = Int32(pw); h?.pointee = Int32(ph)
    out?.pointee = buf.assumingMemoryBound(to: UInt8.self)
    return 0
    #else
    return 1
    #endif
}
