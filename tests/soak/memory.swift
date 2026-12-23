import Foundation
import Glibc
@_silgen_name("malloc_trim") private func malloc_trim(_ pad: Int) -> Int32
/// Bytes of memory this process really holds.
func resident() -> Int {
    _ = malloc_trim(0)
    let f = (try! String(contentsOfFile: "/proc/self/statm", encoding: .utf8)).split(separator: " ")
    return Int(f[1])! * Int(sysconf(Int32(_SC_PAGESIZE)))
}
func cpu() -> Double { var t = timespec(); clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t); return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9 }
nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAIL \(what)") } }
/// Runs `turn` once to fill caches, then `count` times; fails when the process has grown by more than `room` KiB.
func soak(_ name: String, _ count: Int, room: Int = 2048, _ turn: (Int) -> Void) {
    for i in 0 ..< max(1, count / 20) { turn(i) }
    let before = resident(), start = cpu()
    for i in 0 ..< count { turn(i) }
    let after = resident(), grown = (after - before) / 1024
    print("\(name): \(count) turns, \(before >> 10) -> \(after >> 10) KiB (\(grown >= 0 ? "+" : "")\(grown)), \(Int((cpu() - start) * 1e6 / Double(count))) us cpu each")
    check(grown <= room, "\(name) grew by \(grown) KiB")
}
