#if os(iOS)
import Foundation
import Darwin

// One byte per event in Caches. Never format strings or allocate in a signal handler.
private var markerFD: Int32 = -1
private func fatalMarker(_ number: Int32) {
    var byte = UInt8(truncatingIfNeeded: number)
    _ = Darwin.write(markerFD, &byte, 1)
    _ = Darwin.signal(number, SIG_DFL)
    _ = Darwin.raise(number)
}

enum CrashMarkers {
    static func install() {
        guard markerFD == -1,
              let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return }
        markerFD = open(url.appendingPathComponent("fatal.bin").path,
                        O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard markerFD >= 0 else { return }
        if NSGetUncaughtExceptionHandler() == nil {
            NSSetUncaughtExceptionHandler { _ in
                var byte: UInt8 = 0
                _ = Darwin.write(markerFD, &byte, 1)
            }
        }
        for number in [SIGABRT, SIGILL, SIGBUS, SIGSEGV, SIGFPE, SIGTRAP] {
            var current = sigaction()
            if sigaction(number, nil, &current) == 0, current.__sigaction_u.__sa_handler == nil {
                _ = Darwin.signal(number, fatalMarker)
            }
        }
    }
}
#endif
