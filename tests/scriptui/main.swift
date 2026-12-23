// The application's side of the window process (iOS/ScriptUILink.swift) on Linux. The helper is this program again: instead of windows it keeps a list of names with the script they belong to.
//   cc -c iOS/ScriptUI.c; swiftc -import-objc-header tests/scriptui/bridge.h iOS/Localization.swift iOS/ScriptUILink.swift tests/scriptui/main.swift ScriptUI.o
import Foundation
#if canImport(Glibc)
import Glibc
#endif

// ---------- the helper ----------
enum Fake {
    static var windows: [(name: String, run: Int)] = [], waiting: [String: UInt32] = [:], stuck = false, warmed: [String] = []
    static func answer(_ serial: UInt32, _ m: [String: Any], refused: Bool = false) { let s = String(decoding: try! JSONSerialization.data(withJSONObject: m), as: UTF8.self); _ = moc_ui_answer(serial, refused ? 1 : 0, s, s.utf8.count) }
    static func refuse(_ serial: UInt32, _ s: String) { _ = moc_ui_answer(serial, 1, s, s.utf8.count) }
    static func close(where gone: (String, Int) -> Bool) {
        for w in windows where gone(w.name, w.run) { if let s = waiting.removeValue(forKey: w.name) { answer(s, ["confirmed": false]) } }
        windows.removeAll { gone($0.name, $0.run) }
    }
    static func received(_ serial: UInt32, _ data: Data) {
        if stuck { return }
        let m = (try! JSONSerialization.jsonObject(with: data)) as! [String: Any], op = m["op"] as! String, run = m["run"] as? Int ?? 0, name = m["name"] as? String ?? ""
        switch op {
        case "hello":
            moc_ui_step(4, "UIKit")
            if getenv("FAKE") != nil { refuse(serial, "step 4: broken"); return }
            answer(serial, m["with"] as? [String: Any] ?? [:])
        case "warm": warmed.append(m["web"] as? Bool == true ? "page" : "plain"); answer(serial, [:])
        case "warmed": answer(serial, ["list": warmed, "pid": Int(getpid())])
        case "form_open": windows.append((name, run)); waiting[name] = serial
        case "web_open": windows.append((name, run)); answer(serial, [:])
        case "form_tap":
            answer(0, ["queue": name, "value": "1"]); answer(0, ["queue": name, "value": "2"]); answer(0, ["log": "same line"]); answer(0, ["log": "same line"])
            if let s = waiting.removeValue(forKey: name) { answer(s, ["confirmed": true, "text": "Việt\u{0}\u{1F600}"]) }
            windows.removeAll { $0.name == name }
            if serial != 0 { answer(serial, [:]) }
        case "clear": close { _, r in r <= run }; answer(serial, [:])
        case "close": close { n, _ in n == name }
        case "list": answer(serial, ["list": windows.map(\.name)])
        case "video_open": refuse(serial, "fallback: no video here")
        case "web_bad": refuse(serial, "no such page")
        case "web_die": raise(SIGKILL)
        case "web_hang": break
        case "state": answer(serial, ["pages": windows.count])
        case "stick": stuck = true; answer(serial, [:])
        default: refuse(serial, op + "?")
        }
    }
}
if CommandLine.arguments.count == 2, CommandLine.arguments[1] == MOC_UI_ARGUMENT {
    let code = moc_ui_serve(Int32(MOC_UI_FD), { serial, text, n in
        let d = Data(bytes: text!, count: n); free(text)
        DispatchQueue.main.async { Fake.received(serial, d) }
    })
    if code != 0 { exit(5) }
    dispatchMain()
}

// ---------- the application ----------
var bad = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { bad += 1; print("FAIL line \(line): \(what)") } }
final class Lines { private let lock = NSLock(); private var list: [String] = []; func add(_ s: String) { lock.lock(); list.append(s); lock.unlock() }; var all: [String] { lock.lock(); defer { lock.unlock() }; return list } }
final class Switch { private let lock = NSLock(); private var v = false; var on: Bool { get { lock.lock(); defer { lock.unlock() }; return v } set { lock.lock(); v = newValue; lock.unlock() } } }
let log = Lines(), heard = Lines(), stopped = Switch(), greeted = Lines()
ScriptUI.log = { log.add($0) }
ScriptUI.heard = { heard.add("\($0["queue"] ?? "?")=\($0["value"] ?? "?")") }
ScriptUI.greeting = { greeted.add("x"); return ["top": 20.0] }
let stop = { stopped.on }
func ask(_ op: String, _ m: [String: Any] = [:], seconds: Double = 5, how: Int = MOC_UI_AGAIN) -> Result<[String: Any], ScriptUI.Failure> {
    do { return .success(try ScriptUI.ask(op, m, seconds: seconds, how: how, stop: stop)) } catch { return .failure(error as! ScriptUI.Failure) }
}
func failure(_ r: Result<[String: Any], ScriptUI.Failure>) -> ScriptUI.Failure? { if case .failure(let f) = r { return f }; return nil }
func list() -> [String] { (try? ask("list").get())?["list"] as? [String] ?? ["?"] }
func seconds(_ work: () -> Void) -> Double { let t = Date(); work(); return Date().timeIntervalSince(t) }

// Nothing starts for scripts without windows.
ScriptUI.tell("close", ["name": "x"]); ScriptUI.stopNow(); ScriptUI.endOfRun()
check(moc_ui_pid() == 0 && greeted.all.isEmpty, "started without need")
// A script that speaks of windows brings the helper up beside itself: the script goes on at once, its first window meets the same helper.
ScriptUI.expect("print('hello') sys.msleep(10)"); usleep(50_000); check(moc_ui_pid() == 0 && greeted.all.isEmpty, "started for a script without windows")
check(seconds { ScriptUI.expect("webview.show{html='x'}") } < 0.02, "the script waited"); let met = try? ask("warmed").get(); usleep(100_000)
check(greeted.all.count == 1 && met?["pid"] as? Int == Int(moc_ui_pid()), "one helper"); check((try? ask("warmed").get())?["list"] as? [String] == ["page"], "warmed")
ScriptUI.expect("sys.alert('x')"); usleep(100_000); check((try? ask("warmed").get())?["list"] as? [String] == ["page", "plain"] && greeted.all.count == 1, "warmed again")
ScriptUI.endOfRun(); moc_ui_end(); while moc_ui_pid() != 0 { usleep(5_000) }
setenv("FAKE", "1", 1); ScriptUI.expect("webview"); usleep(300_000); unsetenv("FAKE"); check(log.all.isEmpty && ScriptUI.usable("web_open"), "a failed start ahead is not told: \(log.all)")
// A form waits for its button; messages come first, the log line once.
check(failure(ask("web_open", ["name": "page"])) == nil && greeted.all.count == 3, "page")
let form = DispatchSemaphore(value: 0); var formAnswer: Result<[String: Any], ScriptUI.Failure>?
DispatchQueue.global().async { formAnswer = ask("form_open", ["name": "f1"], seconds: 0); form.signal() }
while list() != ["page", "f1"] { usleep(10_000) }
check(form.wait(timeout: .now() + 0.2) == .timedOut, "answered too early")
ScriptUI.tell("form_tap", ["name": "f1"]); form.wait()
check((try? formAnswer?.get())?["text"] as? String == "Việt\u{0}\u{1F600}", "text of the form")
check(heard.all == ["f1=1", "f1=2"] && log.all == ["same line"], "messages: \(heard.all) \(log.all)")
// End of a script takes its windows, and only its own.
ScriptUI.endOfRun(); check(list().isEmpty, "left over")
_ = ask("web_open", ["name": "second"]); ScriptUI.stopNow(); while !list().isEmpty { usleep(5_000) }
// A form still open when Stop is pressed: the wait ends within a tenth of a second or two, the window goes too.
DispatchQueue.global().async { formAnswer = ask("form_open", ["name": "f2"], seconds: 0); form.signal() }
while list() != ["f2"] { usleep(10_000) }
let quick = seconds { stopped.on = true; ScriptUI.stopNow(); form.wait() }
check(quick < 0.3, "stop took \(quick)"); if case .failure(.stopped)? = formAnswer {} else if (try? formAnswer?.get())?["confirmed"] as? Bool == false {} else { check(false, "stop: \(String(describing: formAnswer))") }
check(failure(ask("web_open", ["name": "late"])) == .stopped, "opened after Stop"); stopped.on = false
ScriptUI.endOfRun(); check(list().isEmpty, "left after stop")
// Stop of the last script, late: does not touch the next one.
_ = ask("web_open", ["name": "old"]); ScriptUI.stopNow(); ScriptUI.endOfRun(); _ = ask("web_open", ["name": "new"]); usleep(200_000); check(list() == ["new"], "\(list())")
// Answers that are reasons.
check(failure(ask("web_bad")) == .refused("no such page"), "reason")
check(failure(ask("video_open")) == .unavailable && !ScriptUI.usable("video_open") && ScriptUI.usable("web_open"), "one kind only"); check(failure(ask("video_open")) == .unavailable, "again")
check(log.all.count == 2 && log.all[1].contains("no video here"), "\(log.all)")
ScriptUI.endOfRun(); check(ScriptUI.usable("video_open"), "a new script tries again"); _ = ask("video_open"); check(log.all.count == 2, "said twice")
check(failure(ask("web_hang", seconds: 0.2, how: MOC_UI_IF_UP)) == .late, "late")
// The helper dies.
if case .gone(let why)? = failure(ask("web_die", how: MOC_UI_IF_UP)) { check(why.contains("signal 9"), why) } else { check(false, "gone") }
check(moc_ui_pid() == 0 && failure(ask("web_hide", how: MOC_UI_IF_UP)) != nil && moc_ui_pid() == 0, "started for a page that is gone")
check(list() == [], "new helper"); let first = moc_ui_pid(); check(first > 0, "pid")
check(failure(ask("web_die")) == .unavailable && !ScriptUI.usable("web_open") && ScriptUI.usable("form_open"), "deadly question"); ScriptUI.endOfRun()
check(failure(ask("web_hang", seconds: 0.2)) == .unavailable, "one that hangs is ended"); ScriptUI.endOfRun()
// One that does not take its windows away is ended.
_ = ask("web_open", ["name": "w"]); _ = ask("stick"); let pid = moc_ui_pid()
let slow = seconds { ScriptUI.endOfRun() }; check(slow < 2.5, "\(slow)"); for _ in 0 ..< 100 where kill(pid, 0) == 0 { usleep(10_000) }
check(kill(pid, 0) != 0, "still there"); check(list() == [], "after it")
check((ScriptUI.state()["helper"] as? [String: Any])?["pages"] as? Int == 0, "state")
// It never starts: the reason once, three scripts later nobody tries any more.
moc_ui_end(); while moc_ui_pid() != 0 { usleep(5_000) }
setenv("FAKE", "1", 1); let lines = log.all.count
for i in 1 ... 5 { check(failure(ask("form_open", ["name": "x"])) == .unavailable, "\(i)"); check(failure(ask("web_open", ["name": "x"])) == .unavailable, "\(i)"); ScriptUI.endOfRun() }
check(log.all.count == lines + 1 && log.all.last!.contains("step 4: broken"), "\(log.all)")
check(greeted.all.count > 3 && !ScriptUI.usable("web_open") && moc_ui_pid() == 0, "given up")
print(bad == 0 ? "SCRIPTUI OK" : "SCRIPTUI FAILED \(bad)")
exit(bad == 0 ? 0 : 1)
