import Foundation
var failed = 0
func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAIL " + what) } }
let up = 0xE9, down = 0xEA
var g = VolumeGesture()
check(g.change(up, down: true, at: 1) == nil && g.change(up, down: false, at: 1.2) == .press, "short press")
check(g.tick(up, at: 1.8) == nil, "timer after the release says nothing")
check(g.change(up, down: true, at: 2) == nil && g.change(up, down: true, at: 2.1) == nil && g.tick(up, at: 2.8) == .hold && g.tick(up, at: 3.6) == nil && g.change(up, down: false, at: 4) == nil, "hold is reported once, repeats ignored")
check(g.change(up, down: true, at: 5) == nil && g.change(up, down: false, at: 5.1) == .press && g.change(up, down: true, at: 5.3) == nil && g.tick(up, at: 5.8) == nil && g.tick(up, at: 6.1) == .hold, "timer of the first press does not end the second")
check(g.change(up, down: false, at: 7) == nil, "release after a hold")
check(g.change(up, down: true, at: 8) == nil && g.change(down, down: true, at: 8.1) == nil && g.change(down, down: false, at: 8.2) == .press && g.tick(up, at: 8.8) == .hold, "two buttons are independent")
check(g.change(down, down: false, at: 9) == nil, "release without a press")
check(g.change(down, down: true, at: 10) == nil && g.change(down, down: false, at: 12) == .hold, "late timer: the release still counts as a hold")
print(failed == 0 ? "VOLUMEGESTURE OK" : "VOLUMEGESTURE FAIL"); exit(failed == 0 ? 0 : 1)
