// HostFeatures.swift — cài host iOS cho các API công khai (qr/contacts/camera/photos).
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
    let windows = AppState.scenes.flatMap { $0.windows }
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
private let qrContext = CIContext(options: nil)                                  // making one takes longer than the code
@_cdecl("moc_host_qr_encode")
func moc_host_qr_encode(_ utf8: UnsafePointer<CChar>?, _ scale: Int32,
                        _ wOut: UnsafeMutablePointer<Int32>?, _ hOut: UnsafeMutablePointer<Int32>?,
                        _ rgbaOut: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    guard let utf8, let wOut, let hOut, let rgbaOut, scale >= 1, scale <= 64 else { return 1 }
    let text = String(cString: utf8)
    guard let data = text.data(using: .utf8),
          let filter = CIFilter(name: "CIQRCodeGenerator") else { return 1 }
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue("L", forKey: "inputCorrectionLevel")                      // measured on the original: level L, the same mask
    guard let ci = filter.outputImage else { return 1 }
    let s = CGFloat(scale)
    let scaled = ci.transformed(by: CGAffineTransform(scaleX: s, y: s))
    guard let cg = qrContext.createCGImage(scaled, from: scaled.extent) else { return 1 }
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
        // The picture of the camera does not turn with the screen by itself.
        guard let turn = view.window?.windowScene?.interfaceOrientation, let link = preview?.connection, link.isVideoOrientationSupported else { return }
        switch turn {
        case .landscapeLeft: link.videoOrientation = .landscapeLeft
        case .landscapeRight: link.videoOrientation = .landscapeRight
        case .portraitUpsideDown: link.videoOrientation = .portraitUpsideDown
        default: link.videoOrientation = .portrait
        }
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
    if EngineProcess.alone { setErr(EngineProcess.unavailable); return 1 }
    if open == 0 {   // đóng scanner nếu đang mở (fire-and-forget, không chặn)
        if ServiceProcess.on { ServiceProcess.order("scan_close", [:]) } else { closeCodeScanner() }
        return 0
    }
    if ServiceProcess.on {                                             // the camera shows its picture in the application
        guard hfOffMainOK() else { setErr("không được gọi trên main thread"); return 1 }
        guard let got = ServiceProcess.call("scan", [:], front: true, stop: { moc_host_should_stop() != 0 }) else { setErr(moc_host_should_stop() != 0 ? "đã dừng" : tr("Không mở được trình quét — hãy thử lại.")); return 1 }
        let rc = Int32(truncatingIfNeeded: got["rc"] as? Int ?? 1)
        if rc != 0 { setErr(got["error"] as? String ?? ""); return rc }
        if hfCopyOut(out, outcap, got["text"] as? String ?? "") { setErr(tr("Mã vừa quét quá dài.")); return 1 }
        return 0
    }
    return codeScanner(out, outcap, err, errcap, stopped: { moc_host_should_stop() != 0 })
}

func closeCodeScanner() { DispatchQueue.main.async { hfScanner?.stop() } }
func codeScanner(_ out: UnsafeMutablePointer<CChar>?, _ outcap: Int, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int, stopped: () -> Bool) -> Int32 {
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
#endif
