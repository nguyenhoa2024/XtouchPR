// HostFeatures.swift — cài host iOS cho các API công khai (qr/contacts/camera/photos/webview).
// Khớp extern WEAK trong iOS/AutoBridge.c. CHƯA kiểm thử trên macOS/thiết bị (device-tested=0);
// binding C degrade gọn nếu symbol vắng. Mọi UIKit/WebKit chạy trên main thread (engine off-main).
#if os(iOS)
import Foundation
import CoreImage
import CoreGraphics
import UIKit
import Contacts
import Photos
import WebKit
import AVFoundation
import Darwin

// RGBA8888 context (độc lập với ImageCodec.swift để tránh phụ thuộc private).
private func hfRgbaContext(_ buf: UnsafeMutableRawPointer, _ w: Int, _ h: Int) -> CGContext? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    return CGContext(data: buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                     space: space,
                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue)
}

private func hfKeyWindow() -> UIWindow? {
    let windows = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
}

private func hfTopVC() -> UIViewController? {
    var vc = hfKeyWindow()?.rootViewController
    while let p = vc?.presentedViewController { vc = p }
    return vc
}

// Các hàm host dưới đây CHẶN luồng gọi (semaphore chờ callback/main). Engine chạy off-main;
// nếu lỡ gọi trên main thì main.async + sem.wait() sẽ DEADLOCK → từ chối sớm cho an toàn.
private func hfOffMainOK() -> Bool { return !Thread.isMainThread }

// strlcpy + báo cắt chuỗi: trả true nếu CẮT (không đủ chỗ).
@discardableResult
private func hfCopyOut(_ out: UnsafeMutablePointer<CChar>?, _ cap: Int, _ s: String) -> Bool {
    guard let out, cap > 0 else { return false }
    let n = strlcpy(out, s, cap)   // trả độ dài nguồn; >= cap nghĩa là bị cắt
    return n >= cap
}

// ---------- qr_encode (CoreImage CIQRCodeGenerator — không cần quyền) ----------
@_cdecl("moc_host_qr_encode")
func moc_host_qr_encode(_ utf8: UnsafePointer<CChar>?, _ scale: Int32,
                        _ wOut: UnsafeMutablePointer<Int32>?, _ hOut: UnsafeMutablePointer<Int32>?,
                        _ rgbaOut: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    guard let utf8, let wOut, let hOut, let rgbaOut, scale >= 1, scale <= 64 else { return 1 }
    let text = String(cString: utf8)
    guard let data = text.data(using: .utf8),
          let filter = CIFilter(name: "CIQRCodeGenerator") else { return 1 }
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue("M", forKey: "inputCorrectionLevel")
    guard let ci = filter.outputImage else { return 1 }
    let s = CGFloat(scale)
    let scaled = ci.transformed(by: CGAffineTransform(scaleX: s, y: s))
    let ctx = CIContext(options: nil)
    guard let cg = ctx.createCGImage(scaled, from: scaled.extent) else { return 1 }
    let w = cg.width, h = cg.height
    guard w > 0, h > 0, w <= 8192, h <= 8192 else { return 1 }
    let count = w * 4 * h
    guard let buf = malloc(count) else { return 1 }
    memset(buf, 0, count)
    guard let c = hfRgbaContext(buf, w, h) else { free(buf); return 1 }
    c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    wOut.pointee = Int32(w)
    hOut.pointee = Int32(h)
    rgbaOut.pointee = buf.assumingMemoryBound(to: UInt8.self)
    return 0
}

// ---------- contacts (CNContactStore — NSContactsUsageDescription) ----------
private func hfRequestContacts() -> Bool {
    let store = CNContactStore()
    let status = CNContactStore.authorizationStatus(for: .contacts)
    if status == .authorized { return true }
    if status == .denied || status == .restricted { return false }
    let sem = DispatchSemaphore(value: 0)
    var ok = false
    store.requestAccess(for: .contacts) { granted, _ in ok = granted; sem.signal() }
    sem.wait()
    return ok
}

@_cdecl("moc_host_contacts_add")
func moc_host_contacts_add(_ name: UnsafePointer<CChar>?, _ phone: UnsafePointer<CChar>?,
                           _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    guard let name else { setErr("thiếu tên"); return 1 }
    guard hfRequestContacts() else { setErr("không có quyền Contacts"); return 1 }
    let c = CNMutableContact()
    c.givenName = String(cString: name)
    if let phone {
        let p = String(cString: phone)
        if !p.isEmpty { c.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: p))] }
    }
    let req = CNSaveRequest()
    req.add(c, toContainerWithIdentifier: nil)
    do { try CNContactStore().execute(req); return 0 }
    catch { setErr("lưu liên hệ thất bại: \(error.localizedDescription)"); return 1 }
}

@_cdecl("moc_host_contacts_remove_all")
func moc_host_contacts_remove_all(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    guard hfRequestContacts() else { setErr("không có quyền Contacts"); return 1 }
    let store = CNContactStore()
    let keys = [CNContactIdentifierKey as CNKeyDescriptor]
    let req = CNContactFetchRequest(keysToFetch: keys)
    let save = CNSaveRequest()
    do {
        try store.enumerateContacts(with: req) { contact, _ in
            if let m = contact.mutableCopy() as? CNMutableContact { save.delete(m) }
        }
        try store.execute(save)
        return 0
    } catch { setErr("xoá liên hệ thất bại: \(error.localizedDescription)"); return 1 }
}

// ---------- photos (PHPhotoLibrary — NSPhotoLibraryAddUsageDescription) ----------
@_cdecl("moc_host_video_to_album")
func moc_host_video_to_album(_ path: UnsafePointer<CChar>?, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    guard let path else { setErr("thiếu đường dẫn"); return 1 }
    let url = URL(fileURLWithPath: String(cString: path))
    guard FileManager.default.fileExists(atPath: url.path) else { setErr("tệp video không tồn tại"); return 1 }
    let sem = DispatchSemaphore(value: 0)
    var granted = false
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
        granted = (status == .authorized || status == .limited); sem.signal()
    }
    sem.wait()
    guard granted else { setErr("không có quyền Photos"); return 1 }
    let done = DispatchSemaphore(value: 0)
    var ok = false; var emsg = ""
    PHPhotoLibrary.shared().performChanges({
        if PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url) == nil {
            emsg = "không tạo được yêu cầu asset từ video (định dạng không hỗ trợ?)"
        }
    }, completionHandler: { success, error in
        ok = success && emsg.isEmpty
        if let error { emsg = error.localizedDescription }
        done.signal()
    })
    done.wait()
    if ok { return 0 }
    setErr(emsg.isEmpty ? "lưu video thất bại" : emsg)
    return 1
}

// ---------- clear.all_photos (PhotoKit — NSPhotoLibraryUsageDescription, quyền đọc-ghi) ----------
// Xoá asset (ảnh + video) của thư viện, GỒM ảnh ẩn và mọi ảnh của chuỗi burst (mặc định PhotoKit bỏ hai loại này —
// review Codex R10-01). Chỉ xoá asset cho phép xoá (canPerform(.delete)); số không xoá được trả riêng (*skipped) —
// KHÔNG hứa xoá toàn bộ. iOS LUÔN hiện hộp xác nhận của hệ thống; người dùng từ chối -> lỗi. Asset đã xoá nằm trong
// "Đã xoá gần đây" 30 ngày. Quyền "giới hạn" (.limited) chỉ thấy ảnh đã chọn -> từ chối.
@_cdecl("moc_host_clear_all_photos")
func moc_host_clear_all_photos(_ count: UnsafeMutablePointer<Int64>?, _ skipped: UnsafeMutablePointer<Int64>?,
                               _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    count?.pointee = 0
    skipped?.pointee = 0
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    let sem = DispatchSemaphore(value: 0)
    var status = PHAuthorizationStatus.notDetermined
    PHPhotoLibrary.requestAuthorization(for: .readWrite) { s in status = s; sem.signal() }
    sem.wait()
    if status == .limited { setErr("chỉ có quyền Photos giới hạn — cần cho phép truy cập toàn bộ ảnh"); return 1 }
    guard status == .authorized else { setErr("không có quyền Photos"); return 1 }
    let options = PHFetchOptions()
    options.includeHiddenAssets = true
    options.includeAllBurstAssets = true
    let fetched = PHAsset.fetchAssets(with: options)
    var deletable: [PHAsset] = []
    deletable.reserveCapacity(fetched.count)
    fetched.enumerateObjects { asset, _, _ in if asset.canPerform(.delete) { deletable.append(asset) } }
    let notDeletable = fetched.count - deletable.count
    skipped?.pointee = Int64(notDeletable)
    if deletable.isEmpty { return 0 }
    let done = DispatchSemaphore(value: 0)
    var ok = false; var emsg = ""
    PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.deleteAssets(deletable as NSArray)
    }, completionHandler: { success, error in
        ok = success
        if let error { emsg = error.localizedDescription }
        done.signal()
    })
    done.wait()
    guard ok else { setErr(emsg.isEmpty ? "xoá ảnh thất bại hoặc người dùng từ chối" : emsg); return 1 }
    count?.pointee = Int64(deletable.count)
    return 0
}

// ---------- camera code scanner (AVCapture — NSCameraUsageDescription) ----------
private final class HFScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    let session = AVCaptureSession()
    var onResult: ((String?) -> Void)?
    private var fired = false
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        guard let dev = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: dev), session.canAddInput(input) else {
            finish(nil); return
        }
        session.addInput(input)
        let out = AVCaptureMetadataOutput()
        guard session.canAddOutput(out) else { finish(nil); return }
        session.addOutput(out)
        out.setMetadataObjectsDelegate(self, queue: .main)
        // Chỉ bật các loại mã THỰC SỰ được hỗ trợ (tránh NSException "unsupported type").
        let want: [AVMetadataObject.ObjectType] = [.qr, .ean13, .ean8, .code128, .code39, .code93, .pdf417, .aztec, .dataMatrix]
        out.metadataObjectTypes = want.filter { out.availableMetadataObjectTypes.contains($0) }
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.frame = view.layer.bounds
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        let cancel = UIButton(type: .system)
        cancel.setTitle("Hủy", for: .normal)
        cancel.setTitleColor(.white, for: .normal)
        cancel.frame = CGRect(x: 20, y: 50, width: 80, height: 40)
        cancel.addTarget(self, action: #selector(cancelTap), for: .touchUpInside)
        view.addSubview(cancel)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in self?.session.startRunning() }
    }
    @objc private func cancelTap() { finish(nil) }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let obj = objects.first as? AVMetadataMachineReadableCodeObject, let s = obj.stringValue else { return }
        finish(s)
    }
    private func finish(_ s: String?) {
        if fired { return }
        fired = true
        // stop trên queue nền (start cũng nền) để không chặn/đua main.
        let sess = session
        DispatchQueue.global(qos: .userInitiated).async { if sess.isRunning { sess.stopRunning() } }
        let cb = onResult
        dismiss(animated: true) { cb?(s) }
    }
}
private var hfScanner: HFScannerVC?

@_cdecl("moc_host_code_scanner")
func moc_host_code_scanner(_ open: Int32, _ out: UnsafeMutablePointer<CChar>?, _ outcap: Int,
                           _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    if open == 0 {   // đóng scanner nếu đang mở (fire-and-forget, không chặn)
        DispatchQueue.main.async { hfScanner?.dismiss(animated: true); hfScanner = nil }
        return 0
    }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    // yêu cầu quyền camera
    let camStatus = AVCaptureDevice.authorizationStatus(for: .video)
    if camStatus == .denied || camStatus == .restricted { setErr("không có quyền Camera"); return 1 }
    if camStatus == .notDetermined {
        let s = DispatchSemaphore(value: 0); var ok = false
        AVCaptureDevice.requestAccess(for: .video) { g in ok = g; s.signal() }
        s.wait()
        if !ok { setErr("người dùng từ chối Camera"); return 1 }
    }
    let sem = DispatchSemaphore(value: 0)
    var result: String?
    DispatchQueue.main.async {
        guard let top = hfTopVC() else { sem.signal(); return }
        let vc = HFScannerVC()
        vc.modalPresentationStyle = .fullScreen
        vc.onResult = { s in result = s; sem.signal() }
        hfScanner = vc
        top.present(vc, animated: true)
    }
    sem.wait()
    hfScanner = nil
    guard let r = result else { setErr("đã hủy hoặc không quét được"); return 1 }
    if hfCopyOut(out, outcap, r) { setErr("kết quả quét dài hơn bộ đệm"); return 1 }
    return 0
}

// ---------- webview (WKWebView overlay) ----------
private var hfWebviews: [Int32: WKWebView] = [:]
private var hfWebviewNextId: Int32 = 1

@_cdecl("moc_host_webview")
func moc_host_webview(_ op: Int32, _ id: Int32, _ s: UnsafePointer<CChar>?, _ isHtml: Int32,
                      _ a: Double, _ b: Double, _ c: Double, _ d: Double,
                      _ out: UnsafeMutablePointer<CChar>?, _ outcap: Int,
                      _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    switch op {
    case 1: // show -> trả id
        guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return -1 }
        guard let s else { setErr("thiếu url/html"); return -1 }
        let str = String(cString: s)
        let html = isHtml != 0
        // URL phải hợp lệ khi KHÔNG phải HTML (tránh tạo view rỗng mà vẫn báo thành công).
        if !html && URL(string: str) == nil { setErr("URL không hợp lệ"); return -1 }
        let sem = DispatchSemaphore(value: 0)
        var newId: Int32 = -1
        DispatchQueue.main.async {
            guard let win = hfKeyWindow() else { sem.signal(); return }
            let frame = (a == 0 && b == 0 && c == 0 && d == 0)
                ? win.bounds : CGRect(x: a, y: b, width: c, height: d)
            let wv = WKWebView(frame: frame)
            if html { wv.loadHTMLString(str, baseURL: nil) }
            else if let u = URL(string: str) { wv.load(URLRequest(url: u)) }
            win.addSubview(wv)
            let newid = hfWebviewNextId; hfWebviewNextId += 1
            hfWebviews[newid] = wv
            newId = newid
            sem.signal()
        }
        sem.wait()
        if newId < 0 { setErr("không tạo được webview"); return -1 }
        return newId
    case 2: // eval(js) -> out
        guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
        guard let s else { setErr("thiếu js"); return 1 }
        let js = String(cString: s)
        let sem = DispatchSemaphore(value: 0)
        var resStr = ""; var failed = false; var jsErr: String? = nil
        DispatchQueue.main.async {
            guard let wv = hfWebviews[id] else { failed = true; sem.signal(); return }
            wv.evaluateJavaScript(js) { value, error in
                if let error { jsErr = error.localizedDescription }
                else if let value { resStr = String(describing: value) }
                sem.signal()
            }
        }
        sem.wait()
        if failed { setErr("webview id không tồn tại"); return 1 }
        if let jsErr { setErr("lỗi JavaScript: \(jsErr)"); return 1 }   // lỗi JS -> trả lỗi, không phải 0
        if hfCopyOut(out, outcap, resStr) { setErr("kết quả eval dài hơn bộ đệm"); return 1 }
        return 0
    case 3, 4, 5, 6: // frame · hide · show again · destroy — ID không tồn tại => lỗi, không báo thành công giả
        let apply: () -> Bool = {
            guard let wv = hfWebviews[id] else { return false }
            switch op {
            case 3: wv.frame = CGRect(x: a, y: b, width: c, height: d)
            case 4: wv.isHidden = true
            case 5: wv.isHidden = false
            default: wv.removeFromSuperview(); hfWebviews[id] = nil
            }
            return true
        }
        var found = false
        if Thread.isMainThread { found = apply() }
        else {
            let sem = DispatchSemaphore(value: 0)
            DispatchQueue.main.async { found = apply(); sem.signal() }
            sem.wait()
        }
        if !found { setErr("webview id không tồn tại"); return 1 }
        return 0
    default:
        setErr("op không hợp lệ"); return 1
    }
}
#endif
