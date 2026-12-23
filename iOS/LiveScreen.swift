#if os(iOS)
import Foundation

/// The live view of the web console: the upright screen as a small JPEG, many times a second for hours. The picture is made smaller while it lies in the surface (iOS/ScreenGrab.c), into memory that
/// is used again; a screen that shows the same as before costs neither that nor encoding, and one that stands still for a while is looked at less often. Runs on WebControlServer.screenQueue.
enum LiveScreen {
    private struct Key: Equatable { let width: Int, height: Int, quality: Double }
    private struct Kept { let key: Key; var mark: UInt64, data: Data }
    private static let most = 3                                 // sizes that are asked for at the same time
    private static var kept: [Kept] = [], pixels: UnsafeMutableRawPointer?, room = 0, used = 0.0, watched = false
    private static func now() -> Double { ProcessInfo.processInfo.systemUptime }

    /// nil: not a picture for this way, or the system does not give one; WebConsoleApi.snapshot does the rest.
    static func jpeg(_ want: WebApiCompat.Shot) -> Data? {
        var w = 0.0, h = 0.0
        guard want.plain, want.jpeg, ScreenBroadcast.extensionID == nil, moc_host_screen_size(&w, &h) == 0, w >= 1, h >= 1 else { return nil }
        let key = Key(width: min(Int(w), want.scaled(Int(w))), height: min(Int(h), want.scaled(Int(h))), quality: want.quality), size = key.width * key.height * 4
        if size > room {
            free(pixels); pixels = malloc(size); room = pixels == nil ? 0 : size
        }
        guard let pixels else { return nil }
        let at = kept.firstIndex { $0.key == key }
        var mark = at.map { kept[$0].mark } ?? 0
        let rc = moc_sys_screen_small(Int32(w), Int32(h), Int32(key.width), Int32(key.height), pixels.assumingMemoryBound(to: UInt8.self), &mark)
        used = now(); rest()
        if rc == MOC_SCREEN_SAME, let at { calm.lock(); same += 1; calm.unlock(); return kept[at].data }
        guard rc == 0, let data = LiveJPEG.encode(pixels, key.width, key.height, key.quality) else { return nil }
        calm.lock(); same = 0; calm.unlock()
        if let at { kept[at].mark = mark; kept[at].data = data } else { if kept.count == most { kept.removeFirst() }; kept.append(Kept(key: key, mark: mark, data: data)) }
        return data
    }

    // The screen stands still: a longer pause before the next look. A touch or key of the console ends it at once.
    private static let calm = NSCondition(), patience = 12, pause = 0.15
    private static var same = 0
    static func pace() {
        calm.lock(); defer { calm.unlock() }
        if same >= patience { _ = calm.wait(until: Date().addingTimeInterval(pause)) }
    }
    /// Any thread: something is going to move.
    static func wake() { calm.lock(); same = 0; calm.signal(); calm.unlock() }

    /// Nobody has watched for some seconds: give everything back.
    private static func rest() {
        ScreenRest.arm()
        guard !watched else { return }
        watched = true
        WebControlServer.screenQueue.asyncAfter(deadline: .now() + max(1, used + 8 - now())) {
            watched = false
            if now() - used >= 8 { drop() } else { rest() }
        }
    }
    static func drop() { free(pixels); pixels = nil; room = 0; kept = []; wake() }
}
#endif
