import Foundation
#if canImport(Combine)
import Combine
#endif
#if os(iOS)
import UIKit
import Vision
import NaturalLanguage
import ImageIO
import CoreGraphics
#endif

// Lớp host cho engine automation (AutoBridge.c). Chạy script trên luồng nền,
// gom log, cung cấp cờ Dừng. Bơm chạm/phím thật ở HID.c (iOS). Chụp/OCR/giải mã ảnh ở dưới.
// Keep only complete Unicode scalars in fixed-size C strings.
func mocUTF8Prefix(_ value: String, capacity: Int) -> [UInt8] {
    guard capacity > 1 else { return [] }
    var bytes = Array(value.utf8.prefix(capacity))
    if bytes.count == capacity {
        while let byte = bytes.popLast() {
            if byte & 0xC0 != 0x80 { break }
        }
    }
    return bytes
}

final class AutomationHost: ObservableObject {
    static let shared = AutomationHost()

    @Published private(set) var log: [String] = []
    @Published private(set) var running = false
    @Published private(set) var lastError: String?

    private let lock = NSLock()
    private var _stop = false
    private let queue = DispatchQueue(label: "vn.moc.automation")

    // Bộ đệm log có trần + gộp flush: script log dồn dập không làm phình bộ nhớ / treo main.
    private let logLock = NSLock()
    private var pending: [String] = []
    private var flushScheduled = false

    var stopRequested: Bool { lock.lock(); defer { lock.unlock() }; return _stop }
    func requestStop() { lock.lock(); _stop = true; lock.unlock() }

    func appendLog(_ s: String) {
        logLock.lock()
        pending.append(s)
        if pending.count > 2000 { pending.removeFirst(pending.count - 2000) }
        let schedule = !flushScheduled
        if schedule { flushScheduled = true }
        logLock.unlock()
        if schedule { DispatchQueue.main.async { [weak self] in self?.flushLog() } }
    }

    private func flushLog() {
        logLock.lock()
        let batch = pending; pending.removeAll(); flushScheduled = false
        logLock.unlock()
        guard !batch.isEmpty else { return }
        log.append(contentsOf: batch)
        if log.count > 1000 { log.removeFirst(log.count - 1000) }
    }

    func clear() {
        guard Thread.isMainThread else { DispatchQueue.main.async { self.clear() }; return }
        logLock.lock(); pending.removeAll(); flushScheduled = false; logLock.unlock()
        log = []; lastError = nil
    }

    // label: tên hiển thị (vd tên tác vụ lịch) để ghi trạng thái; completion(ok, message) gọi trên main sau khi xong.
    func run(_ code: String, label: String? = nil, completion: ((Bool, String) -> Void)? = nil) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.run(code, label: label, completion: completion) }
            return
        }
        guard !running else { completion?(false, tr("Engine đang bận")); return }
        guard !code.utf8.contains(0) else {
            let error = tr("Không hỗ trợ byte 0")
            lastError = error
            appendLog("⛔︎ " + error)
            publishEngineStatus(running: false, name: label ?? "", ok: false, message: error, at: Date())
            completion?(false, error)
            return
        }
        lock.lock(); _stop = false; lock.unlock()
        running = true
        lastError = nil
        appendLog("▶︎ " + tr("Bắt đầu") + (label.map { " · \($0)" } ?? ""))
        publishEngineStatus(running: true, name: label ?? "", ok: true, message: "", at: nil)
        queue.async {
            var buffer = [CChar](repeating: 0, count: 4096)
            let rc = buffer.withUnsafeMutableBufferPointer { moc_auto_run(code, $0.baseAddress, $0.count) }
            let msg = String(cString: buffer)
            DispatchQueue.main.async {
                let ok = (rc == 0)
                let text: String
                if ok {
                    text = tr("Xong")
                    self.log.append("✓ " + text)
                } else {
                    text = msg.isEmpty ? tr("Lỗi không rõ") : msg
                    self.log.append("⛔︎ " + text)
                    self.lastError = text
                }
                if self.log.count > 1000 { self.log.removeFirst(self.log.count - 1000) }
                self.running = false
                self.publishEngineStatus(running: false, name: label ?? "", ok: ok, message: text, at: Date())
                completion?(ok, text)
            }
        }
    }

    // Ghi ảnh chụp trạng thái engine vào kho dùng chung (cho widget). Chỉ cập nhật phần engine.
    private func publishEngineStatus(running: Bool, name: String, ok: Bool, message: String, at: Date?) {
        var status = MocShared.loadStatus()
        status.engineRunning = running
        if !running {
            status.lastRunName = name
            status.lastRunOK = ok
            status.lastRunMessage = message
            if let at { status.lastRunAt = at }
        }
        status.updatedAt = Date()
        MocShared.saveStatus(status)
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
    var rc: Int32 = 1
    let work: () -> Void = {
        let b = UIScreen.main.nativeBounds
        w?.pointee = Double(b.width); h?.pointee = Double(b.height); rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

// Chụp khung hình -> buffer RGBA8888 do malloc (engine tự free()).
// Bản này chụp CỬA SỔ CỦA MOC (được nền tảng cho phép). Chụp TOÀN MÀN HÌNH (app khác)
// cần quyền/entitlement riêng — xem docs/PERMISSIONS.md.
@_cdecl("moc_host_capture")
func moc_host_capture(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                      _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    var rc: Int32 = 1
    let work: () -> Void = {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.first
        guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else { return }
        // Chụp trong hệ toạ độ pixel thiết bị (nativeBounds) để KHỚP với chuẩn hoá HID của moc_hid_touch,
        // nhờ đó toạ độ từ screen.find_color dùng trực tiếp cho touch.tap được (nhất quán mọi hướng màn hình).
        let nb = UIScreen.main.nativeBounds
        let pw = Int(nb.width), ph = Int(nb.height)
        let bw = window.bounds.width, bh = window.bounds.height
        guard pw > 0, ph > 0, pw <= Int32.max, ph <= Int32.max, pw <= Int.max / 4 / ph, bw > 0, bh > 0, let buf = calloc(pw * ph, 4) else { return }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                                  bytesPerRow: pw * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return }
        ctx.scaleBy(x: CGFloat(pw) / bw, y: CGFloat(ph) / bh)
        window.layer.render(in: ctx)
        w?.pointee = Int32(pw); h?.pointee = Int32(ph)
        out.pointee = buf.assumingMemoryBound(to: UInt8.self)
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
    recognizeFrame(rgba, w, h, 1, false, out, cap)
}

@_cdecl("moc_host_ocr_detail")
func moc_host_ocr_detail(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                         _ orientation: Int32, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    recognizeFrame(rgba, w, h, orientation, true, out, cap)
}

private func recognizeFrame(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                            _ orientation: Int32, _ detail: Bool,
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
    // Keep Vision's defaults if discovery fails or returns no languages.
    if let supported = try? req.supportedRecognitionLanguages(), !supported.isEmpty {
        func primary(_ tag: String) -> String {
            String(tag.prefix { $0 != "-" && $0 != "_" }).lowercased()
        }
        req.recognitionLanguages = supported.filter { primary($0) == "vi" }
            + supported.filter { primary($0) == "en" }
            + supported.filter { !["vi", "en"].contains(primary($0)) }
    }
    guard (1...8).contains(orientation),
          let exif = CGImagePropertyOrientation(rawValue: UInt32(orientation)) else { return 1 }
    let handler = VNImageRequestHandler(cgImage: cg, orientation: exif, options: [:])
    do { try handler.perform([req]) } catch { return 1 }
    let obs = (req.results as? [VNRecognizedTextObservation]) ?? []
    if detail {
        let width = CGFloat(orientation >= 5 ? h : w)
        let height = CGFloat(orientation >= 5 ? w : h)
        let rows = obs.compactMap { observation -> [String: Any]? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            guard !box.isEmpty else { return nil }
            let top = 1 - box.maxY
            let pixels = CGRect(x: box.minX * width, y: top * height,
                                width: box.width * width, height: box.height * height).integral
            let normalized = ["x": box.minX, "y": top, "w": box.width, "h": box.height]
            return ["text": candidate.string, "confidence": candidate.confidence,
                    "language": NLLanguageRecognizer.dominantLanguage(for: candidate.string)?.rawValue ?? "und",
                    "normalized": normalized, "x": Int(pixels.minX), "y": Int(pixels.minY),
                    "w": Int(pixels.width), "h": Int(pixels.height)]
        }
        guard let json = try? JSONSerialization.data(withJSONObject: rows), json.count < cap else { return 1 }
        json.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            if let base = bytes.baseAddress { memcpy(out, base, bytes.count) }
        }
        out[json.count] = 0
        return 0
    }
    let text = obs.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    let bytes = mocUTF8Prefix(text, capacity: cap)
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress { memcpy(out, base, $0.count) } }
    out[bytes.count] = 0
    return 0
    #else
    return 1
    #endif
}

// Giải mã ảnh (png/jpg...) -> RGBA8888 STRAIGHT alpha (không premultiplied), malloc (engine tự free()).
// maxBytes: trần byte RGBA; kiểm kích thước TRƯỚC khi cấp phát/vẽ (tránh dựng bitmap khổng lồ). 0 = không giới hạn.
// Alpha: trả về STRAIGHT (khớp image.new nhận RGBA thẳng) — un-premultiply sau khi CoreGraphics vẽ premultiplied.
@_cdecl("moc_host_decode")
func moc_host_decode(_ path: UnsafePointer<CChar>?, _ maxBytes: Int,
                     _ w: UnsafeMutablePointer<Int32>?,
                     _ h: UnsafeMutablePointer<Int32>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let path, let out,
          let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: String(cString: path)) as CFURL, nil),
          let cg = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return 1 }
    let pw = cg.width, ph = cg.height
    guard pw > 0, ph > 0 else { return 1 }
    // Chặn TRƯỚC khi malloc/vẽ (P1c)
    guard pw <= Int32.max, ph <= Int32.max, pw <= Int.max / 4 / ph else { return 1 }
    let need = pw * ph * 4
    if maxBytes > 0 && need > maxBytes { return 1 }
    guard let buf = malloc(need)?.assumingMemoryBound(to: UInt8.self) else { return 1 }
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                              bytesPerRow: pw * 4, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return 1 }
    // Buffer malloc chưa khởi tạo + source-over mặc định sẽ trộn pixel trong suốt với rác (P2b).
    // .copy ghi đè toàn bộ đích bằng pixel nguồn → kết quả xác định cho mọi pixel.
    ctx.setBlendMode(.copy)
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))
    // Un-premultiply -> straight alpha (P2b): c_straight = round(c_pre * 255 / a)
    let count = pw * ph
    var i = 0
    while i < count {
        let o = i * 4
        let a = Int(buf[o + 3])
        if a > 0 && a < 255 {
            buf[o]     = UInt8(min(255, (Int(buf[o])     * 255 + a / 2) / a))
            buf[o + 1] = UInt8(min(255, (Int(buf[o + 1]) * 255 + a / 2) / a))
            buf[o + 2] = UInt8(min(255, (Int(buf[o + 2]) * 255 + a / 2) / a))
        }
        i += 1
    }
    w?.pointee = Int32(pw); h?.pointee = Int32(ph)
    out.pointee = buf
    return 0
    #else
    return 1
    #endif
}
