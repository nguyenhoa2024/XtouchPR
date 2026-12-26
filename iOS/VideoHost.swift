import Foundation
import AVFoundation
import CoreMedia
import CoreVideo

// The system's video files for image.cv.videoio (iOS/VideoHost.h; called by Lua/compat/image_cv_h264.c on the script's thread).
// Reading: AVAssetReader + AVAssetReaderTrackOutput asked for 32BGRA; writing: AVAssetWriter + AVAssetWriterInputPixelBufferAdaptor with H.264 or Motion JPEG.
// Only files are touched: no camera, no microphone, no photo library, no UIApplication.
//
// The track's preferred transform is NOT applied, as in OpenCV 3.4's AVFoundation backend (cap_avfoundation.mm reads the decoded buffers as stored and reports the natural size):
// a clip filmed upright by the phone's camera comes out lying on its side, with width and height of the stored pictures. The frame count is the track's length times its nominal
// rate, rounded, and a seek starts a new reader at frame / rate, both as that backend does.

private struct VideoFailure: LocalizedError { let text: String; init(_ t: String) { text = t }; var errorDescription: String? { text } }

private final class VideoSource {
    private let asset: AVURLAsset
    private let track: AVAssetTrack
    private var reader: AVAssetReader?
    private var output: AVAssetReaderTrackOutput?
    private var notBefore = -Double.infinity            // after a seek: pictures shown earlier than this are passed over
    let width: Int, height: Int, fps: Double, frames: Int64, codec: String

    init(_ url: URL) throws {
        asset = AVURLAsset(url: url)
        guard let t = asset.tracks(withMediaType: .video).first else { throw VideoFailure("no video track") }
        track = t
        let size = t.naturalSize
        width = Int(size.width.rounded()); height = Int(size.height.rounded())
        guard width > 0, height > 0 else { throw VideoFailure("no picture size") }
        let rate = Double(t.nominalFrameRate)
        fps = rate.isFinite && rate > 0 ? rate : 0
        let seconds = CMTimeGetSeconds(t.timeRange.duration)
        frames = seconds.isFinite && seconds > 0 ? Int64((fps * seconds).rounded()) : 0
        var four = ""
        if let first = t.formatDescriptions.first {
            let code = CMFormatDescriptionGetMediaSubType(first as! CMFormatDescription)
            for shift in [24, 16, 8, 0] { let c = UInt8((code >> UInt32(shift)) & 0xff); four.append(c >= 32 && c < 127 ? Character(UnicodeScalar(c)) : "?") }
        }
        codec = four
        guard start(at: 0) else { throw reader?.error ?? VideoFailure("could not start reading") }
    }

    /// A new reader whose first picture is `frame` (from 0).
    func start(at frame: Int64) -> Bool {
        reader?.cancelReading(); reader = nil; output = nil; notBefore = -Double.infinity
        guard let r = try? AVAssetReader(asset: asset) else { return false }
        let o = AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)])
        o.alwaysCopiesSampleData = false
        guard r.canAdd(o) else { return false }
        r.add(o)
        if frame > 0 {
            guard fps > 0 else { return false }
            // Half a frame early, and whatever the reader hands out from before the wanted picture is dropped in next(): the documentation does not say whether the picture that is
            // on screen at the start of the range is delivered.
            let origin = CMTimeGetSeconds(track.timeRange.start)
            let base = origin.isFinite ? origin : 0
            let from = base + (Double(frame) - 0.5) / fps
            notBefore = base + (Double(frame) - 0.25) / fps
            r.timeRange = CMTimeRange(start: CMTime(seconds: max(from, 0), preferredTimescale: 90000), duration: .positiveInfinity)
        }
        guard r.startReading() else { reader = r; return false }      // kept for its error
        reader = r; output = o
        return true
    }

    /// The next picture as blue, green, red rows of `w` pixels; false at the end.
    func next(_ out: UnsafeMutablePointer<UInt8>, _ w: Int, _ h: Int) -> Bool {
        guard let output, let reader, reader.status == .reading else { return false }
        while let sample = output.copyNextSampleBuffer() {
            guard let px = CMSampleBufferGetImageBuffer(sample) else { continue }      // a sample without a picture (an edit marker)
            if notBefore > -Double.infinity {
                let at = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
                if at.isFinite && at < notBefore { continue }
                notBefore = -Double.infinity
            }
            guard CVPixelBufferGetPixelFormatType(px) == kCVPixelFormatType_32BGRA else { return false }
            CVPixelBufferLockBaseAddress(px, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(px, .readOnly) }
            guard let base = CVPixelBufferGetBaseAddress(px) else { return false }
            let stride = CVPixelBufferGetBytesPerRow(px), pw = min(w, CVPixelBufferGetWidth(px)), ph = min(h, CVPixelBufferGetHeight(px))
            if pw < w || ph < h { memset(out, 0, w * h * 3) }
            let src = base.assumingMemoryBound(to: UInt8.self)
            for y in 0..<ph {
                var s = src + y * stride, d = out + y * w * 3
                for _ in 0..<pw { d[0] = s[0]; d[1] = s[1]; d[2] = s[2]; s += 4; d += 3 }
            }
            return true
        }
        return false
    }

    func close() { reader?.cancelReading(); reader = nil; output = nil }
}

private final class VideoSink {
    private let writer: AVAssetWriter
    private let input: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor
    private let url: URL
    private let width: Int, height: Int, scale: Int32
    private var count: Int64 = 0
    private var ended = false

    init(_ url: URL, fps: Double, width: Int, height: Int, jpeg: Bool) throws {
        guard fps.isFinite, fps > 0, fps <= 100000 else { throw VideoFailure("unsupported frame rate") }
        self.url = url; self.width = width; self.height = height
        scale = Int32(max((fps * 1000).rounded(), 1))                       // one picture lasts 1000 / scale seconds
        try? FileManager.default.removeItem(at: url)                         // AVAssetWriter refuses a name that exists
        let ext = url.pathExtension.lowercased()
        writer = try AVAssetWriter(outputURL: url, fileType: ext == "mov" || ext == "qt" ? .mov : ext == "m4v" ? .m4v : .mp4)
        let settings: [String: Any] = [AVVideoCodecKey: jpeg ? AVVideoCodecType.jpeg : AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height]
        // AVAssetWriterInput raises an Objective-C exception for settings it does not take: ask first.
        guard writer.canApply(outputSettings: settings, forMediaType: .video) else { throw VideoFailure("the video encoder does not take this picture size") }
        input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA), kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height])
        guard writer.canAdd(input) else { throw VideoFailure("the video encoder does not take this picture size") }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? VideoFailure("could not start writing") }
        writer.startSession(atSourceTime: .zero)
    }

    func append(_ bgr: UnsafePointer<UInt8>, _ w: Int, _ h: Int) throws {
        guard !ended, w == width, h == height else { throw VideoFailure("frame size differs from writer") }
        var waited = 0
        while !input.isReadyForMoreMediaData {                               // the encoder works behind the input
            guard writer.status == .writing, waited < 10_000 else { throw writer.error ?? VideoFailure("the video encoder does not take more frames") }
            usleep(2000); waited += 2
        }
        guard writer.status == .writing else { throw writer.error ?? VideoFailure("the video file is not being written") }
        guard let pool = adaptor.pixelBufferPool else { throw VideoFailure("no pixel buffers") }
        var made: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &made) == 0, let px = made else { throw VideoFailure("no pixel buffers") }
        CVPixelBufferLockBaseAddress(px, [])
        guard let base = CVPixelBufferGetBaseAddress(px), CVPixelBufferGetWidth(px) >= w, CVPixelBufferGetHeight(px) >= h else { CVPixelBufferUnlockBaseAddress(px, []); throw VideoFailure("no pixel buffers") }
        let stride = CVPixelBufferGetBytesPerRow(px), dst = base.assumingMemoryBound(to: UInt8.self)
        for y in 0..<h {
            var s = bgr + y * w * 3, d = dst + y * stride
            for _ in 0..<w { d[0] = s[0]; d[1] = s[1]; d[2] = s[2]; d[3] = 255; s += 3; d += 4 }
        }
        CVPixelBufferUnlockBaseAddress(px, [])
        guard adaptor.append(px, withPresentationTime: CMTime(value: count * 1000, timescale: scale)) else { throw writer.error ?? VideoFailure("could not write video frame") }
        count += 1
    }

    /// Ends the file. Without a single picture there is nothing to encode: the writing is cancelled and no file is left.
    func finish() throws {
        guard !ended else { return }
        ended = true
        guard writer.status == .writing else { let why = writer.error; writer.cancelWriting(); throw why ?? VideoFailure("the video file is not being written") }
        guard count > 0 else { writer.cancelWriting(); try? FileManager.default.removeItem(at: url); throw VideoFailure("no frames were written") }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: count * 1000, timescale: scale))      // the last picture lasts as long as the others, so the length is count / fps
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        guard done.wait(timeout: .now() + 60) == .success else { writer.cancelWriting(); throw VideoFailure("the video encoder did not finish") }
        guard writer.status == .completed else { throw writer.error ?? VideoFailure("could not finish video file") }
    }
}

private enum VideoStore {
    private static let lock = NSLock()
    private static var sources: [Int64: VideoSource] = [:]
    private static var sinks: [Int64: VideoSink] = [:]
    private static var last: Int64 = 0
    static func add(_ s: VideoSource) -> Int64 { lock.lock(); defer { lock.unlock() }; last += 1; sources[last] = s; return last }
    static func add(_ s: VideoSink) -> Int64 { lock.lock(); defer { lock.unlock() }; last += 1; sinks[last] = s; return last }
    static func source(_ id: Int64) -> VideoSource? { lock.lock(); defer { lock.unlock() }; return sources[id] }
    static func sink(_ id: Int64) -> VideoSink? { lock.lock(); defer { lock.unlock() }; return sinks[id] }
    static func dropSource(_ id: Int64) -> VideoSource? { lock.lock(); defer { lock.unlock() }; return sources.removeValue(forKey: id) }
    static func dropSink(_ id: Int64) -> VideoSink? { lock.lock(); defer { lock.unlock() }; return sinks.removeValue(forKey: id) }
}

private func tell(_ error: Error, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) { err?.pointee = strdup(error.localizedDescription) }

@_cdecl("moc_host_video_usable")
func moc_host_video_usable() -> Int32 { 1 }

@_cdecl("moc_host_video_open")
func moc_host_video_open(_ path: UnsafePointer<CChar>?, _ width: UnsafeMutablePointer<Int32>?, _ height: UnsafeMutablePointer<Int32>?, _ fps: UnsafeMutablePointer<Double>?,
                         _ frames: UnsafeMutablePointer<Int64>?, _ fourcc: UnsafeMutablePointer<CChar>?, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int64 {
    guard let path else { return 0 }
    return autoreleasepool {
        do {
            let s = try VideoSource(URL(fileURLWithPath: String(cString: path)))
            width?.pointee = Int32(clamping: s.width); height?.pointee = Int32(clamping: s.height); fps?.pointee = s.fps; frames?.pointee = s.frames
            if let fourcc { let bytes = Array(s.codec.utf8.prefix(4)); for i in 0..<5 { fourcc[i] = i < bytes.count ? CChar(bitPattern: bytes[i]) : 0 } }
            return VideoStore.add(s)
        } catch { tell(error, err); return 0 }
    }
}

@_cdecl("moc_host_video_read")
func moc_host_video_read(_ id: Int64, _ bgr: UnsafeMutablePointer<UInt8>?, _ width: Int32, _ height: Int32) -> Int32 {
    guard let bgr, width > 0, height > 0, let s = VideoStore.source(id) else { return 1 }
    return autoreleasepool { s.next(bgr, Int(width), Int(height)) ? 0 : 1 }
}

@_cdecl("moc_host_video_seek")
func moc_host_video_seek(_ id: Int64, _ frame: Int64) -> Int32 {
    guard frame >= 0, let s = VideoStore.source(id) else { return 1 }
    return autoreleasepool { s.start(at: frame) ? 0 : 1 }
}

@_cdecl("moc_host_video_close")
func moc_host_video_close(_ id: Int64) { autoreleasepool { if let s = VideoStore.dropSource(id) { s.close() } } }

@_cdecl("moc_host_video_create")
func moc_host_video_create(_ path: UnsafePointer<CChar>?, _ fps: Double, _ width: Int32, _ height: Int32, _ jpeg: Int32, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int64 {
    guard let path, width > 0, height > 0 else { return 0 }
    return autoreleasepool {
        do { return VideoStore.add(try VideoSink(URL(fileURLWithPath: String(cString: path)), fps: fps, width: Int(width), height: Int(height), jpeg: jpeg != 0)) } catch { tell(error, err); return 0 }
    }
}

@_cdecl("moc_host_video_append")
func moc_host_video_append(_ id: Int64, _ bgr: UnsafePointer<UInt8>?, _ width: Int32, _ height: Int32, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    guard let bgr, let s = VideoStore.sink(id) else { return 1 }
    return autoreleasepool {
        do { try s.append(bgr, Int(width), Int(height)); return 0 } catch { tell(error, err); return 1 }
    }
}

@_cdecl("moc_host_video_finish")
func moc_host_video_finish(_ id: Int64, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    guard let s = VideoStore.dropSink(id) else { return 1 }
    return autoreleasepool {
        do { try s.finish(); return 0 } catch { tell(error, err); return 1 }
    }
}
