// SheetPull: a finger on the bar of dialog(): does the card go with it, how far, and does it close.
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { fails += 1; print("FAIL:", what) } }

check(SheetPull.takes(0, 12) && SheetPull.takes(-5, 12), "down")
check(!SheetPull.takes(0, -12), "up")
check(!SheetPull.takes(12, 5), "sideways")
check(!SheetPull.takes(0, 0) && !SheetPull.takes(.nan, 12) && !SheetPull.takes(0, .nan), "no move, no number")

check(SheetPull.offset(0, 200) == 200, "one to one with the finger")
check(SheetPull.offset(0, -40) == 0, "never above its place")
check(SheetPull.offset(60, 30) == 90 && SheetPull.offset(60, -100) == 0, "caught on its way back")
check(SheetPull.offset(0, .nan) == 0 && SheetPull.offset(.infinity, 1) == 0, "no number")

// Measured on the original: display of 750 x 1334 pixels, two for a point, card of 1254 pixels. The first 10 points of a finger do not move the card.
func ends(_ pixels: Double) -> Bool { SheetPull.closes(SheetPull.offset(0, pixels / 2 - 10), 1254 / 2) }
for p in [400.0, 500, 600, 640] { check(!ends(p), "\(p) pixels spring back") }
for p in [700.0, 800, 1020] { check(ends(p), "\(p) pixels close") }
check(!SheetPull.closes(313.5, 627) && SheetPull.closes(313.6, 627), "more than half")
check(!SheetPull.closes(0, 0) && !SheetPull.closes(5, 0) && !SheetPull.closes(.nan, 627), "no height, no number")
if fails == 0 { print("SHEETPULL OK") }
