#if os(iOS)
import AVFoundation

/// The audio session of the app has two users: the silence that keeps the app running (BackgroundKeeper) and device.play_sound. It is closed when neither needs it any more: a session left
/// open keeps the app listed as playing and holds the audio route. Any thread.
enum AudioUse {
    enum User: Hashable { case keeper, sound }
    private static let lock = NSLock()
    private static var users: Set<User> = []
    private static let queue = DispatchQueue(label: "vn.moc.audio.end", qos: .utility)

    static func begin(_ u: User) throws {
        lock.lock(); defer { lock.unlock() }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            users.insert(u)
        } catch { users.remove(u); throw error }
    }
    /// After the player was stopped: iOS refuses to close a session that still plays. Closing can take a moment, so not on the calling thread; a user that came back meanwhile keeps it open.
    static func end(_ u: User) {
        lock.lock(); let last = users.remove(u) != nil && users.isEmpty; lock.unlock()
        guard last else { return }
        queue.async {
            lock.lock(); defer { lock.unlock() }
            if users.isEmpty { try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation]) }
        }
    }
}
#endif
