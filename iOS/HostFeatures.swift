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
/// nil = dùng được; ngược lại là lý do.
private func hfContactsProblem() -> String? {
    let store = CNContactStore(), status = CNContactStore.authorizationStatus(for: .contacts)
    if status == .denied || status == .restricted { return "không có quyền Contacts" }
    guard status == .notDetermined else { return nil }
    guard let ok: Bool = StopWait.value({ done in store.requestAccess(for: .contacts) { granted, _ in done(granted) } }) else { return "đã dừng" }
    return ok ? nil : "không có quyền Contacts"
}

private struct ContactSpec: Decodable { let family, given: String, phones, emails: [String] }

/// `list`: mảng JSON {family, given, phones, emails}. Ghi theo lô 200; lỗi giữa chừng: nói rõ đã thêm được bao nhiêu.
@_cdecl("moc_host_contacts_add")
func moc_host_contacts_add(_ list: UnsafePointer<CChar>?, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    guard let list, let all = try? JSONDecoder().decode([ContactSpec].self, from: Data(String(cString: list).utf8)) else { setErr("danh sách liên hệ không hợp lệ"); return 1 }
    if let why = hfContactsProblem() { setErr(why); return 1 }
    let store = CNContactStore()
    var done = 0
    while done < all.count {
        let part = all[done ..< min(done + 200, all.count)], req = CNSaveRequest()
        for s in part {
            let c = CNMutableContact()
            c.familyName = s.family; c.givenName = s.given
            c.phoneNumbers = s.phones.map { CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: $0)) }
            c.emailAddresses = s.emails.map { CNLabeledValue(label: CNLabelHome, value: $0 as NSString) }
            req.add(c, toContainerWithIdentifier: nil)
        }
        do { try store.execute(req) } catch { setErr("lưu liên hệ thất bại sau \(done)/\(all.count): \(error.localizedDescription)"); return 1 }
        done += part.count
        if moc_host_should_stop() != 0, done < all.count { setErr("đã dừng sau \(done)/\(all.count) liên hệ"); return 1 }
    }
    return 0
}

@_cdecl("moc_host_contacts_remove_all")
func moc_host_contacts_remove_all(_ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    if let why = hfContactsProblem() { setErr(why); return 1 }
    let store = CNContactStore()
    let keys = [CNContactIdentifierKey as CNKeyDescriptor]
    let req = CNContactFetchRequest(keysToFetch: keys)
    let save = CNSaveRequest()
    do {
        var stopped = false
        try store.enumerateContacts(with: req) { contact, stop in
            if moc_host_should_stop() != 0 { stopped = true; stop.pointee = true; return }
            if let m = contact.mutableCopy() as? CNMutableContact { save.delete(m) }
        }
        guard !stopped, moc_host_should_stop() == 0 else { setErr("đã dừng — chưa xoá liên hệ nào"); return 1 }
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
    guard let status: PHAuthorizationStatus = StopWait.value({ done in PHPhotoLibrary.requestAuthorization(for: .addOnly) { done($0) } }) else { setErr("đã dừng"); return 1 }
    guard status == .authorized || status == .limited else { setErr("không có quyền Photos"); return 1 }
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
    guard let status: PHAuthorizationStatus = StopWait.value({ done in PHPhotoLibrary.requestAuthorization(for: .readWrite) { done($0) } }) else { setErr("đã dừng"); return 1 }
    if status == .limited { setErr("chỉ có quyền Photos giới hạn — cần cho phép truy cập toàn bộ ảnh"); return 1 }
    guard status == .authorized else { setErr("không có quyền Photos"); return 1 }
    let options = PHFetchOptions()
    options.includeHiddenAssets = true
    options.includeAllBurstAssets = true
    options.includeAssetSourceTypes = .typeUserLibrary                   // chỉ ảnh của máy: không đụng album chia sẻ iCloud, ảnh đồng bộ từ máy tính
    let fetched = PHAsset.fetchAssets(with: .image, options: options)
    var deletable: [PHAsset] = []
    deletable.reserveCapacity(fetched.count)
    var stopped = false
    fetched.enumerateObjects { asset, _, stop in
        if moc_host_should_stop() != 0 { stopped = true; stop.pointee = true; return }
        if asset.canPerform(.delete) { deletable.append(asset) }
    }
    guard !stopped, moc_host_should_stop() == 0 else { setErr("đã dừng — chưa xoá ảnh nào"); return 1 }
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
/// Trình quét mã. Luồng gọi (engine, giao diện) đang CHỜ kết quả nên mọi đường kết thúc đều dẫn tới `onResult` đúng một lần, và chỉ sau khi màn quét đã rời khỏi cửa sổ (nơi gọi
/// hiện được màn tiếp theo). Mọi biến chỉ đụng tới trên main; bật/tắt camera tuần tự trên `work`.
private final class HFScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    private static let work = DispatchQueue(label: "vn.moc.scanner", qos: .userInitiated)
    let session = AVCaptureSession()
    var onResult: ((String?) -> Void)?
    var onGone: (() -> Void)?
    fileprivate private(set) var broken = false
    private var left = false
    /// nil = đang quét; .some(kết quả) = đã xong, đang chờ đóng màn.
    private var outcome: String??
    private var tries = 0
    private(set) var stuck = false
    private var failure: NSObjectProtocol?
    private var preview: AVCaptureVideoPreviewLayer?

    override func viewDidLayoutSubviews() {                 // xoay máy / đổi cỡ cửa sổ iPad
        super.viewDidLayoutSubviews()
        preview?.frame = view.layer.bounds
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let cancel = UIButton(type: .system)
        cancel.setTitle(tr("Hủy"), for: .normal)
        cancel.setTitleColor(.white, for: .normal)
        cancel.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        cancel.titleLabel?.adjustsFontForContentSizeCategory = true
        cancel.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        cancel.layer.cornerRadius = 22
        cancel.contentEdgeInsets = UIEdgeInsets(top: 10, left: 18, bottom: 10, right: 18)
        cancel.addTarget(self, action: #selector(stop), for: .touchUpInside)
        cancel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cancel)
        NSLayoutConstraint.activate([cancel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
                                     cancel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
                                     cancel.heightAnchor.constraint(greaterThanOrEqualToConstant: 44), cancel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)])
        guard prepare() else { broken = true; return }     // không dùng được camera: đóng khi đã hiện xong (viewDidAppear), lúc này màn chưa gắn vào cửa sổ
        // Tên thông báo viết bằng chuỗi: hằng Swift của nó đổi tên giữa các bản SDK, giá trị thì không.
        failure = NotificationCenter.default.addObserver(forName: Notification.Name("AVCaptureSessionRuntimeErrorNotification"), object: session, queue: .main) { [weak self] _ in self?.finish(nil) }
        let s = session
        Self.work.async { [weak self] in
            s.startRunning()
            if !s.isRunning { DispatchQueue.main.async { self?.finish(nil) } }
        }
    }
    deinit { if let failure { NotificationCenter.default.removeObserver(failure) } }

    private func prepare() -> Bool {
        guard let dev = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: dev), session.canAddInput(input) else { return false }
        session.addInput(input)
        let out = AVCaptureMetadataOutput()
        guard session.canAddOutput(out) else { return false }
        session.addOutput(out)
        out.setMetadataObjectsDelegate(self, queue: .main)
        // Chỉ bật các loại mã THỰC SỰ được hỗ trợ (tránh NSException "unsupported type").
        let want: [AVMetadataObject.ObjectType] = [.qr, .ean13, .ean8, .code128, .code39, .code93, .pdf417, .aztec, .dataMatrix]
        out.metadataObjectTypes = want.filter { out.availableMetadataObjectTypes.contains($0) }
        guard !out.metadataObjectTypes.isEmpty else { return false }
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.frame = view.layer.bounds
        layer.videoGravity = .resizeAspectFill
        view.layer.insertSublayer(layer, at: 0)
        preview = layer
        return true
    }

    /// Nút Hủy và lệnh đóng từ script. Bấm lại khi lần đóng trước bị từ chối: thử đóng tiếp.
    @objc func stop() { if outcome == nil { finish(nil) } else { tries = 0; close() } }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let obj = objects.first as? AVMetadataMachineReadableCodeObject, let s = obj.stringValue else { return }
        finish(s)
    }

    /// Ghi kết quả (lần đầu thắng), tắt camera, rồi đóng màn.
    private func finish(_ s: String?) {
        guard outcome == nil else { return }
        outcome = .some(s)
        let sess = session
        Self.work.async { sess.stopRunning() }                  // sau lần bật đã xếp trước đó
        close()
    }
    private func close() {
        guard outcome != nil, !left, !isBeingPresented, !isBeingDismissed else { return }                  // đang chuyển màn: viewDidAppear / viewDidDisappear làm tiếp
        guard let host = presentingViewController else { gone(); return }
        // Không đóng được sau 10 giây, kể cả khi đóng từ màn đã mở nó (không đóng rộng hơn: sẽ mất màn của người dùng): trả LỖI (không trả kết quả như thể đã xong) để luồng đang chờ chạy tiếp. Nút Hủy còn thử đóng lại được.
        guard tries < 10 else { stuck = true; outcome = .some(nil); answer(); return }
        tries += 1
        if tries > 5 { host.dismiss(animated: false) } else { dismiss(animated: true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.close() }
    }
    private func answer() {
        guard let done = outcome, let cb = onResult else { return }
        onResult = nil
        DispatchQueue.main.async { cb(done) }                   // sau khi lượt chuyển màn này kết thúc
    }
    /// Đã rời khỏi cửa sổ hẳn.
    private func gone() {
        guard !left else { return }
        left = true
        finish(nil)
        onGone?()
        answer()
    }
    /// Gọi ngay sau `present`. UIKit từ chối hiện, bỏ dở lúc đang hiện, hoặc gỡ cả chồng màn khi trình quét đang bị che thì không có viewDidDisappear nào: tự kiểm mỗi giây.
    func watch() {
        guard !left else { return }
        if presentingViewController == nil, !isBeingPresented, !isBeingDismissed { gone(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.watch() }
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if broken && outcome == nil { finish(nil) } else { close() }
    }
    /// Màn đã rời đi (tự đóng hoặc bị đóng từ bên ngoài). Chỉ bị màn khác che tạm thời thì tiếp tục quét.
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed || presentingViewController == nil { gone() }
    }
}
private var hfScanner: HFScannerVC?

/// Quét một mã bằng camera từ giao diện (cùng trình quét với utils.open_code_scanner). Gọi trên main; kết quả trả trên main.
func mocScanCode(_ done: @escaping (Result<String, XppPackage.Failure>) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
        var out = [CChar](repeating: 0, count: 8192), err = [CChar](repeating: 0, count: 256)
        let rc = codeScanner(&out, out.count, &err, err.count, stopped: { false }), ok = rc == 0          // started from the app: the script Stop flag is irrelevant
        let text = rc == 2 ? "" : String(cString: ok ? out : err)                                       // cancelled by the user is not an error: empty reason
        DispatchQueue.main.async { done(ok ? .success(text) : .failure(.init(message: text))) }
    }
}

@_cdecl("moc_host_code_scanner")
func moc_host_code_scanner(_ open: Int32, _ out: UnsafeMutablePointer<CChar>?, _ outcap: Int,
                           _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    if open == 0 {   // đóng scanner nếu đang mở (fire-and-forget, không chặn)
        DispatchQueue.main.async { hfScanner?.stop() }
        return 0
    }
    return codeScanner(out, outcap, err, errcap, stopped: { moc_host_should_stop() != 0 })
}

private func codeScanner(_ out: UnsafeMutablePointer<CChar>?, _ outcap: Int, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int, stopped: () -> Bool) -> Int32 {
    func setErr(_ m: String) { if let err, errcap > 0 { strlcpy(err, m, errcap) } }
    guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
    // yêu cầu quyền camera
    let camStatus = AVCaptureDevice.authorizationStatus(for: .video)
    if camStatus == .denied || camStatus == .restricted { setErr(tr("Không có quyền dùng camera.")); return 1 }
    if camStatus == .notDetermined {
        guard let ok: Bool = StopWait.value(stopped: stopped, { done in AVCaptureDevice.requestAccess(for: .video) { done($0) } }) else { setErr("đã dừng"); return 1 }
        if !ok { setErr(tr("Không có quyền dùng camera.")); return 1 }
    }
    let sem = DispatchSemaphore(value: 0)
    var result: String?, refused: String?
    DispatchQueue.main.async {                    // hfScanner chỉ đụng tới trên main
        guard hfScanner == nil else { refused = tr("Trình quét đang mở."); sem.signal(); return }
        guard let top = hfTopVC() else { refused = tr("Không mở được trình quét — hãy thử lại."); sem.signal(); return }
        let vc = HFScannerVC()
        vc.modalPresentationStyle = .fullScreen
        vc.onResult = { [weak vc] s in                                     // đường DUY NHẤT báo luồng đang chờ
            result = s
            if vc?.stuck == true { refused = tr("Không đóng được trình quét.") } else if s == nil, vc?.broken == true { refused = tr("Không mở được camera.") }
            sem.signal()
        }
        vc.onGone = { [weak vc] in if hfScanner === vc { hfScanner = nil } }
        hfScanner = vc
        top.present(vc, animated: true)
        if vc.presentingViewController == nil { refused = tr("Không mở được trình quét — hãy thử lại.") }      // iOS refused to present (another transition in progress)
        vc.watch()
    }
    sem.wait()
    guard let r = result else { setErr(refused ?? tr("Đã huỷ.")); return refused == nil ? 2 : 1 }
    if hfCopyOut(out, outcap, r) { setErr(tr("Mã vừa quét quá dài.")); return 1 }
    return 0
}

// ---------- webview (WKWebView overlay) ----------
private final class WebDrag: NSObject {
    lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(move(_:)))
    private var grab = CGPoint.zero
    @objc private func move(_ sender: UIPanGestureRecognizer) {
        guard let window = sender.view?.window else { return }
        let p = sender.location(in: window)                                 // relative to a window that moves along: the way since the last call
        if sender.state == .began { grab = p; return }
        window.center = CGPoint(x: window.center.x + p.x - grab.x, y: window.center.y + p.y - grab.y)
    }
}
private var hfDrag: [Int32: WebDrag] = [:]

private struct WebLayout: Decodable {
    let alpha, corner_radius, animation_duration, rotate, level: Double
    let opaque, ignores_hit, can_drag: Bool
    let is_secure: Bool?
    let html, url: String?
}
/// A page of a script that covers most of the screen and takes touches hides the application's Stop button: a small one floats in its corner (main thread only).
private enum WebStop {
    private static var button: UIButton?
    static func refresh() {
        let screen = UIScreen.main.bounds, area = screen.width * screen.height
        let covering = hfWindows.values.first { w in
            let f = w.frame.intersection(screen)
            return !w.isHidden && w.alpha > 0.01 && !w.passThrough && !f.isNull && f.width * f.height >= area * 0.6
        }
        guard let window = covering else { button?.removeFromSuperview(); button = nil; return }
        let b = button ?? make()
        button = b
        if b.superview !== window {
            window.addSubview(b)
            NSLayoutConstraint.activate([b.trailingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.trailingAnchor, constant: -10),
                                         b.topAnchor.constraint(equalTo: window.safeAreaLayoutGuide.topAnchor, constant: 6),
                                         b.widthAnchor.constraint(equalToConstant: 44), b.heightAnchor.constraint(equalToConstant: 44)])
        }
        window.bringSubviewToFront(b)
    }
    private static func make() -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: "stop.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30)), for: .normal)
        b.addAction(UIAction { _ in AutomationHost.shared.requestStop() }, for: .touchUpInside)
        b.tintColor = .systemRed
        b.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.85)
        b.layer.cornerRadius = 22
        b.accessibilityLabel = tr("Dừng script")
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }
}
/// Kết quả của một lần chạy JavaScript; lời gọi lại đến muộn (đã thôi chờ) chỉ ghi vào đây rồi bỏ.
private final class WebReply {
    private let lock = NSLock()
    private var value: (text: String, error: String?)?
    func set(_ text: String, _ error: String?) { lock.lock(); value = (text, error); lock.unlock() }
    func get() -> (text: String, error: String?)? { lock.lock(); defer { lock.unlock() }; return value }
}
private var hfWebviews: [Int32: WKWebView] = [:]
private var hfWindows: [Int32: OverlayWindow] = [:]          // one window per page (iOS/CompatInput.swift)
/// A result as the original gives it: text, objects as JSON, true as "1", nothing as "".
private func hfText(_ value: Any?) -> String {
    switch value {
    case nil, is NSNull: return ""
    case let s as String: return s
    case let n as NSNumber: return n.stringValue
    case let v?:
        guard JSONSerialization.isValidJSONObject(v), let data = try? JSONSerialization.data(withJSONObject: v, options: [.prettyPrinted]) else { return String(describing: v) }
        return String(decoding: data, as: UTF8.self)
    }
}
/// Pages without an address of their own belong to the web server of this application when it runs, so that they can post to /proc_queue_push and the like.
private func hfBase() -> URL? {
    let server = WebControlServer.shared
    return server.running && !server.useTLS ? URL(string: "http://127.0.0.1:\(server.port)/") : nil
}
private var hfDialogs: [Int32: PageDialogs] = [:]            // WKWebView keeps uiDelegate weakly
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
            guard let win = ScriptOverlay.open(level: 1100), let parent = win.rootViewController?.view else { sem.signal(); return }
            let frame = CGRect(x: a, y: b, width: c, height: d)
            win.frame = frame; win.alpha = 0                                // the first layout says how it appears
            let setup = WKWebViewConfiguration()
            moc_input_web_prepare(Unmanaged.passUnretained(setup).toOpaque())
            let wv = WKWebView(frame: CGRect(origin: .zero, size: frame.size), configuration: setup)
            if html { wv.loadHTMLString(str, baseURL: hfBase()) }
            else if let u = URL(string: str) {
                if u.isFileURL {                                        // a plain request may not read files outside the bundle
                    let f = AppScope.real(u)
                    wv.loadFileURL(f, allowingReadAccessTo: f.deletingLastPathComponent())
                } else { wv.load(URLRequest(url: u)) }
            }
            parent.addSubview(wv)
            let newid = hfWebviewNextId; hfWebviewNextId += 1
            hfWebviews[newid] = wv
            hfWindows[newid] = win                                          // shown by the layout that follows (op 3)
            let drag = WebDrag()
            drag.pan.isEnabled = false
            wv.addGestureRecognizer(drag.pan)
            hfDrag[newid] = drag
            let dialogs = PageDialogs()
            wv.uiDelegate = dialogs
            hfDialogs[newid] = dialogs
            newId = newid
            WebStop.refresh()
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
        let reply = WebReply()
        DispatchQueue.main.async {
            guard let wv = hfWebviews[id] else { reply.set("", "webview id không tồn tại"); sem.signal(); return }
            wv.evaluateJavaScript(js) { value, error in
                reply.set(error.map { ($0 as NSError).description } ?? hfText(value), nil)      // an exception is an answer too, as in the original
                sem.signal()
            }
        }
        // WebKit có thể không trả lời (trang treo, tiến trình web bị hệ thống tắt): không chờ quá 60 giây, Dừng thì thôi chờ ngay.
        let deadline = DispatchTime.now() + 60
        while sem.wait(timeout: .now() + 0.1) == .timedOut {
            if moc_host_should_stop() != 0 { setErr("đã dừng"); return 1 }
            if DispatchTime.now() >= deadline { setErr("trang web không trả lời sau 60 giây"); return 1 }
        }
        guard let got = reply.get() else { return 1 }
        if let e = got.error { setErr(e); return 1 }
        if hfCopyOut(out, outcap, got.text) { setErr("kết quả eval dài hơn bộ đệm"); return 1 }
        return 0
    case 3, 4, 6, 7:
        var layout: WebLayout?
        if op == 3, let s {
            layout = try? JSONDecoder().decode(WebLayout.self, from: Data(String(cString: s).utf8))
            guard let p = layout, p.html != nil || p.url.map({ URL(string: $0) != nil }) != false else {
                setErr("webview: dữ liệu không hợp lệ"); return 1
            }
        }
        var problem = "webview id không tồn tại"
        func put(_ w: OverlayWindow) -> Bool {
            if ScriptOverlay.show(w) { return true }
            problem = "webview: hệ thống không vẽ cửa sổ này lên trên ứng dụng khác"
            return false
        }
        let apply: () -> Bool = {
            guard let wv = hfWebviews[id], let win = hfWindows[id] else { return false }
            defer { WebStop.refresh() }
            switch op {
            case 3:
                let rect = CGRect(x: a, y: b, width: c, height: d)
                guard let p = layout else {
                    win.frame = rect; win.alpha = 1
                    wv.transform = .identity
                    wv.frame = CGRect(origin: .zero, size: rect.size)
                    return put(win)
                }
                if let html = p.html { wv.loadHTMLString(html, baseURL: hfBase()) }
                else if let url = p.url, let u = URL(string: url) { wv.load(URLRequest(url: u)) }
                if p.is_secure == true, moc_input_layer_private(Unmanaged.passUnretained(win.layer).toOpaque(), 1) != 0 { problem = "webview: iOS này không giấu được cửa sổ khỏi ảnh chụp màn hình"; return false }
                wv.isOpaque = p.opaque
                wv.backgroundColor = p.opaque ? .white : .clear
                wv.scrollView.backgroundColor = wv.backgroundColor
                win.passThrough = p.ignores_hit
                hfDrag[id]?.pan.isEnabled = p.can_drag
                wv.clipsToBounds = true
                wv.layer.zPosition = p.level                              // PageDialogs looks at it
                win.windowLevel = UIWindow.Level(rawValue: CGFloat(p.level))
                guard put(win) else { return false }
                UIView.animate(withDuration: p.animation_duration, delay: 0,
                               options: [.beginFromCurrentState, .allowUserInteraction], animations: {
                    let sideways = p.rotate == 90 || p.rotate == 270
                    wv.bounds = CGRect(x: 0, y: 0, width: sideways ? d : c, height: sideways ? c : d)
                    win.frame = rect
                    wv.center = CGPoint(x: rect.width / 2, y: rect.height / 2)
                    wv.transform = CGAffineTransform(rotationAngle: p.rotate * .pi / 180)
                    win.alpha = p.alpha
                    wv.layer.cornerRadius = p.corner_radius
                })
            case 4: ScriptOverlay.hide(win)
            case 7:
                let r = win.frame
                let values = ["x": r.minX, "y": r.minY, "width": r.width, "height": r.height, "level": wv.layer.zPosition]
                guard let data = try? JSONEncoder().encode(values) else { return false }
                return !hfCopyOut(out, outcap, String(decoding: data, as: UTF8.self))
            default: hfDialogs[id]?.close(); hfDialogs[id] = nil; wv.removeFromSuperview(); hfWebviews[id] = nil; hfDrag[id] = nil; ScriptOverlay.close(win); hfWindows[id] = nil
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
        if !found { setErr(problem); return 1 }
        return 0
    default:
        setErr("op không hợp lệ"); return 1
    }
}
#endif
