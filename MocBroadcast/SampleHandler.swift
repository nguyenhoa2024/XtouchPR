import CoreMedia
import CoreVideo
import Foundation
import ReplayKit

/// Broadcast Upload Extension (ReplayKit — cơ chế CHÍNH THỨC của Apple để ghi toàn màn hình, người dùng tự bấm bắt đầu; iOS luôn hiện dấu đang ghi).
/// Chỉ chuyển khung hình cho XtouchPR trên cùng máy qua App Group; không gửi ra mạng, không ghi tiếng. KHÔNG nằm trong bản build mặc định: xem project.broadcast.yml.
/// Trần bộ nhớ của phần mở rộng là 50 MB nên khung được chép thẳng vào tệp ánh xạ, việc đổi màu/co giãn do ứng dụng làm (Shared/FrameShare.c).
final class SampleHandler: RPBroadcastSampleHandler {
    private let queue = DispatchQueue(label: "moc.broadcast")
    private var share: OpaquePointer?
    private var timer: DispatchSourceTimer?
    private var skipped: CMSampleBuffer?
    private var last = 0.0
    private var fresh = false                 // phiên này đã đưa ra ít nhất một khung dùng được và chưa tạm dừng/lỗi

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: MocShared.appGroup),
              let s = moc_frame_open(dir.appendingPathComponent(MocShared.frameFile).path, 1) else {
            finishBroadcastWithError(NSError(domain: "XtouchPR", code: 1, userInfo: [NSLocalizedDescriptionKey: "App Group chưa được cấp cho phần mở rộng ghi màn hình."]))
            return
        }
        queue.sync {
            share = s; fresh = false; last = 0
            moc_frame_stop(s)                 // khung của phiên trước không còn giá trị
            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now() + 0.25, repeating: 0.25)
            t.setEventHandler { [weak self] in self?.tick() }
            t.resume()
            timer = t
        }
    }

    override func broadcastFinished() {
        queue.sync {
            timer?.cancel(); timer = nil; skipped = nil
            if let share { moc_frame_stop(share); moc_frame_close(share) }
            share = nil
        }
    }

    override func broadcastPaused() { queue.sync { drop() } }
    /// Không còn khung đáng tin: ứng dụng thấy "không có khung" thay vì đọc hình cũ. Khung ghi thành công kế tiếp tự mở lại.
    private func drop() { skipped = nil; fresh = false; last = 0; if let share { moc_frame_stop(share) } }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }
        queue.sync {
            guard CMSampleBufferDataIsReady(sampleBuffer) else { drop(); return }        // màn hình đã đổi mà không có dữ liệu: khung cũ hết đúng
            guard let share else { return }
            let now = ProcessInfo.processInfo.systemUptime
            // Có script đang đọc: tối đa 20 khung/giây; không ai đọc: 1 khung/giây. Khung bỏ qua được giữ lại một chiếc để không mất trạng thái cuối.
            guard now - last >= (moc_frame_wanted(share, 3) != 0 ? 0.05 : 1) else { skipped = sampleBuffer; return }
            write(sampleBuffer, to: share, at: now)
        }
    }

    private func tick() {
        guard let share else { return }
        if let b = skipped { write(b, to: share, at: ProcessInfo.processInfo.systemUptime) } else if fresh { moc_frame_touch(share) }
    }

    private func write(_ buffer: CMSampleBuffer, to share: OpaquePointer, at now: Double) {
        skipped = nil
        var rc: Int32 = 1
        defer { if rc == 0 { fresh = true; last = now } else { drop() } }
        guard let image = CMSampleBufferGetImageBuffer(buffer) else { return }
        guard CVPixelBufferLockBaseAddress(image, .readOnly) == kCVReturnSuccess else { return }
        defer { CVPixelBufferUnlockBaseAddress(image, .readOnly) }
        let orientation = (CMGetAttachment(buffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber)?.int32Value ?? 1
        let w = Int32(CVPixelBufferGetWidth(image)), h = Int32(CVPixelBufferGetHeight(image))
        switch CVPixelBufferGetPixelFormatType(image) {
        case kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange:
            let full = CVPixelBufferGetPixelFormatType(image) == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
            let matrix = CVBufferCopyAttachment(image, kCVImageBufferYCbCrMatrixKey, nil) as? String
            let hd = matrix == nil || matrix == kCVImageBufferYCbCrMatrix_ITU_R_709_2 as String
            guard let y = CVPixelBufferGetBaseAddressOfPlane(image, 0), let c = CVPixelBufferGetBaseAddressOfPlane(image, 1) else { return }
            rc = moc_frame_write(share, full ? Int32(MOC_FRAME_420F) : Int32(MOC_FRAME_420V), hd ? Int32(MOC_FRAME_BT709) : Int32(MOC_FRAME_BT601), w, h,
                                y, CVPixelBufferGetBytesPerRowOfPlane(image, 0), c, CVPixelBufferGetBytesPerRowOfPlane(image, 1), orientation)
        case kCVPixelFormatType_32BGRA:
            guard let p = CVPixelBufferGetBaseAddress(image) else { return }
            rc = moc_frame_write(share, Int32(MOC_FRAME_BGRA), 0, w, h, p, CVPixelBufferGetBytesPerRow(image), nil, 0, orientation)
        default: return
        }
    }
}
