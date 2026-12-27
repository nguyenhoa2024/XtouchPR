// SheetPull: which drag moves the card of dialog(), and how far.
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { fails += 1; print("FAIL:", what) } }

check(SheetPull.takes(0, 12, .bar), "down on the bar")
check(SheetPull.takes(-5, 12, .bar), "mostly down on the bar")
check(!SheetPull.takes(0, -12, .bar), "up on the bar")
check(!SheetPull.takes(12, 5, .bar), "sideways on the bar")
check(!SheetPull.takes(0, 0, .bar), "no move at all")
check(SheetPull.takes(0, 12, .page(0)), "down on a page at its top")
check(SheetPull.takes(0, 12, .page(-30)), "down on a page that bounces")
check(!SheetPull.takes(0, 12, .page(1)), "a page that is scrolled goes back first")
check(!SheetPull.takes(0, -12, .page(0)), "up scrolls the page")
check(!SheetPull.takes(12, 3, .page(0)), "sideways on a page")
for d in [12.0, -12] { check(!SheetPull.takes(0, d, .control), "a slider, wheels and edited text keep the drag") }
check(!SheetPull.takes(.nan, 12, .bar) && !SheetPull.takes(0, .nan, .bar), "no number")

check(SheetPull.offset(0, 200) == 200, "one to one with the finger")
check(SheetPull.offset(0, -40) == 0, "never above its place")
check(SheetPull.offset(60, 30) == 90 && SheetPull.offset(60, -100) == 0, "caught on its way back")
check(SheetPull.offset(0, .nan) == 0 && SheetPull.offset(.infinity, 1) == 0, "no number")
if fails == 0 { print("SHEETPULL OK") }
