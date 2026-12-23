// Data on its way from the network to a script (iOS/CompatNet.swift).
import Foundation
@main enum Main {
    static func main() {
        var r = SystemRandomNumberGenerator()
        // The same bytes in the same order as a plain buffer, whatever the sizes.
        for _ in 0 ..< 300 {
            var q = NetPieces(), all = Data(), got = Data(), next = UInt8(0)
            for _ in 0 ..< 200 {
                if Bool.random(using: &r) {
                    var d = Data((0 ..< Int.random(in: 0 ... 90, using: &r)).map { _ in next &+= 1; return next })
                    if d.count > 4 { d = d.dropFirst(2) }                    // a piece does not have to start at 0
                    q.append(d); all.append(d)
                } else { got.append(q.take(Int.random(in: 0 ... 200, using: &r))) }
                check(q.count == all.count - got.count, "count")
            }
            got.append(q.take(.max)); check(q.count == 0 && got == all, "bytes of a stream")
        }
        // A download that is faster than its script: the queue never runs empty.
        var q = NetPieces(); let piece = Data(repeating: 7, count: 64 << 10)
        for _ in 0 ..< 32 { q.append(piece) }
        soak("stream, never empty (64 KiB a turn)", 60_000, room: 4096) { _ in q.append(piece); check(q.take(64 << 10).count == 64 << 10, "size") }
        var w = NetPieces()
        soak("stream of small pieces", 200_000) { i in w.append(Data([1, 2, 3])); if i % 100 == 99 { check(w.take(290).count == 290, "small") } ; if w.count > 100_000 { _ = w.take(.max) } }
        if failures == 0 { print("SOAK STREAM OK") }
        exit(failures == 0 ? 0 : 1)
    }
}
