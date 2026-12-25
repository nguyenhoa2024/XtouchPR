import Foundation

func check(_ ok: Bool, _ what: String) { if !ok { print("FAIL: \(what)"); exit(1) } }
let raw = """
RA(12,touch.off,1,375,745,0,10)
RA(400,touch.on,1,100,200,0,12.5)
RA(410,touch.move,1,110,210,3,12.5)
RA(415,touch.hand_begin)
RA(415,touch.on,2,5,6,0,0)
RA(415,touch.hand_end)
RA(420,touch.off,1,110,210,0,12.5)
RA(500,key.down,"VOLUMEUP")
RA(560,key.up,"VOLUMEUP")
RA(700,key.down,"HOMEBUTTON")
RA(900,touch.move,7,1,1,0,0)
RA(950,key.down,"VOLUMEDOWN")

"""
let lines = TouchRecording.clean(raw, up: false, down: false)
check(lines.count == 7 && lines[0].hasPrefix("RA(400,") && lines.last == "RA(700,key.down,\"HOMEBUTTON\")", "the finger that was down before and the volume buttons are left out: \(lines)")
check(TouchRecording.clean(raw, up: true, down: false).count == 9 && TouchRecording.clean(raw, up: false, down: true).count == 8, "volume buttons when wanted")
check(TouchRecording.clean("sys.msleep(300)\ntouch.off(1,2,3,0,0)\ntouch.on(1,2,3,0,0)\nsys.msleep(20)\ntouch.off(1,2,3,0,0)\n", up: false, down: false) == ["sys.msleep(300)", "touch.on(1,2,3,0,0)", "sys.msleep(20)", "touch.off(1,2,3,0,0)"], "the older form")
let script = TouchRecording.script(lines, old: false, at: "2026-12-25 05:01:21")
check(script.contains("local play_speed = 1") && script.contains("local play_times = 1") && script.contains(lines[1]), "what people change")
if CommandLine.arguments.count > 1 { try! script.write(toFile: CommandLine.arguments[1], atomically: true, encoding: .utf8) }
print("RECORDING OK")
