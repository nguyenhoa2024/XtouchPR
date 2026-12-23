// tests/explorermodel — the list of the file manager (iOS/ExplorerModel.swift, iOS/LaunchListing.swift) with a stand-in for Combine that counts updates of the screen:
// one update per change, none when nothing changed, rows without waiting when the application opens. With "time" as argument: how long reading takes.
import Foundation
var fails = 0, updates = 0, inTurn = false
func check(_ ok: Bool, _ what: @autoclosure () -> String, line: Int = #line) { if !ok { fails += 1; print("FAIL [\(line)]: \(what())") } }
protocol ObservableObject: AnyObject {}
/// Like SwiftUI: all changes of one turn of the main loop are one update.
@propertyWrapper struct Published<Value> {
    private var value: Value
    init(wrappedValue: Value) { value = wrappedValue }
    var wrappedValue: Value { get { fatalError() } set { fatalError() } }
    static subscript<Owner: ObservableObject>(_enclosingInstance o: Owner, wrapped _: ReferenceWritableKeyPath<Owner, Value>, storage s: ReferenceWritableKeyPath<Owner, Self>) -> Value {
        get { o[keyPath: s].value }
        set { o[keyPath: s].value = newValue; if !inTurn { inTurn = true; updates += 1; DispatchQueue.main.async { inTurn = false } } }
    }
}
let fm = FileManager.default, top = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent("moc-model-\(getpid())", isDirectory: true)
enum Explorer { static let home = top }
let folder = top.appendingPathComponent("lua/scripts", isDirectory: true)
func put(_ n: String, _ s: String = "x") { try! Data(s.utf8).write(to: folder.appendingPathComponent(n)) }
func names(_ m: ExplorerModel) async -> [String] { await m.shown.entries.map(\.name) }
try! fm.createDirectory(at: folder, withIntermediateDirectories: true)
for n in ["b.lua", "a10.lua", "a9.lua", ".hidden", "note.txt"] { put(n) }
let byName = ExplorerListing.Display(order: .init(field: 2, descending: false), hideDots: true, query: "")
func quiet() async { for _ in 0 ..< 3 { try? await Task.sleep(nanoseconds: 5_000_000) } }

if CommandLine.arguments.contains("time") {
    func ms(_ f: () -> Void) -> String { var t: [Double] = []; for _ in 0 ..< 15 { let a = DispatchTime.now().uptimeNanoseconds; f(); t.append(Double(DispatchTime.now().uptimeNanoseconds - a) / 1e6) }; return String(format: "%.2f ms", t.sorted()[7]) }
    struct Kept: Codable { let name: String, folder: Bool, modified: Double, size: Int }
    for n in [50, 200, 1000] {
        let d = top.appendingPathComponent("time\(n)", isDirectory: true); try! fm.createDirectory(at: d, withIntermediateDirectories: true)
        for i in 0 ..< n { try! Data("x".utf8).write(to: d.appendingPathComponent("script \(i).lua")) }
        let s = try! ExplorerListing.load(root: top, directory: d), old = ExplorerListing.Display(order: .init(field: 1, descending: true), hideDots: true, query: "")
        let kept = try! JSONEncoder().encode(s.entries.map { Kept(name: $0.name, folder: $0.folder, modified: $0.modified!.timeIntervalSince1970, size: $0.size ?? 0) })
        print("\(n) files: read \(ms { _ = try! ExplorerListing.load(root: top, directory: d) }), sort and filter \(ms { _ = try! ExplorerListing.arranged(s, old) }); decode a kept list instead \(ms { _ = try! JSONDecoder().decode([Kept].self, from: kept) })")
    }
    try? fm.removeItem(at: top); exit(0)
}

// the settings of the list, as Explorer keeps them
let store = UserDefaults(suiteName: "moc-model-\(getpid())")!
check(ExplorerListing.Display.saved(store) == .init(order: .init(field: Sample.sort, descending: Sample.descending), hideDots: Sample.hideDots, query: ""), "defaults")
store.set(2, forKey: "sort"); store.set(false, forKey: "desc"); store.set(false, forKey: "dots")
check(ExplorerListing.Display.saved(store) == .init(order: .init(field: 2, descending: false), hideDots: false, query: ""), "chosen order")
store.removePersistentDomain(forName: "moc-model-\(getpid())")
// opening the application: the listing read ahead is on the screen in the same turn, without a task
let early = LaunchListing()
early.begin(root: { top }, folder: { folder }, display: { byName })
while early.take(top.appendingPathComponent("other"), wait: 2) != nil {}                                   // another folder gets nothing and does not use it up
let m = await ExplorerModel(root: top, early: early)
await MainActor.run { updates = 0; m.display(byName); m.reload(folder); check(m.ready && m.shown.entries.map(\.name) == ["a9.lua", "a10.lua", "b.lua", "note.txt"] && m.dir == ["lua", "scripts"] && m.total == 5, "rows at once") }
await quiet(); check(updates == 1, "opening: \(updates) updates")
check(early.take(folder) == nil, "given out once")
// nothing changed: the screen is left alone (coming to the front, pull to refresh)
updates = 0; await m.reloaded(folder); await quiet(); check(updates == 0, "unchanged folder: \(updates) updates")
// a new file: one update
put("c.lua"); updates = 0; await m.reloaded(folder); await quiet()
var got = await names(m), stamp = await m.stamp; check(updates == 1 && got == ["a9.lua", "a10.lua", "b.lua", "c.lua", "note.txt"], "new file: \(updates) updates, \(got)")
// a file that is not shown changes the count but not the rows
put(".other"); updates = 0; await m.reloaded(folder); await quiet()
var now = await m.stamp, total = await m.total; check(updates == 1 && now == stamp && total == 7, "hidden file: \(updates) updates, \(total)")
// order and search
await MainActor.run { updates = 0; m.display(.init(order: .init(field: 2, descending: true), hideDots: true, query: "")) }
for _ in 0 ..< 200 where await names(m).first != "note.txt" { try? await Task.sleep(nanoseconds: 5_000_000) }
got = await names(m); check(got.first == "note.txt" && got.last == "a9.lua", "order: \(got)")
await MainActor.run { for q in ["a", "a1"] { m.display(.init(order: .init(field: 2, descending: true), hideDots: true, query: q)) } }
for _ in 0 ..< 200 where await names(m).count != 1 { try? await Task.sleep(nanoseconds: 5_000_000) }
got = await names(m); check(got == ["a10.lua"], "search: \(got)")
// the order changes while the folder is being read: the last wish wins
put("d.lua"); await MainActor.run { m.reload(folder); m.display(byName) }
for _ in 0 ..< 200 where await names(m).count != 6 { try? await Task.sleep(nanoseconds: 5_000_000) }
got = await names(m); check(got == ["a9.lua", "a10.lua", "b.lua", "c.lua", "d.lua", "note.txt"], "both at once: \(got)")
// leaving in the middle, coming back
await MainActor.run { m.reload(folder); m.cancel() }
await m.reloaded(folder); got = await names(m); check(got.count == 6, "came back: \(got)")
// a folder that is gone says so, once it is back the message goes
let gone = await ExplorerModel(root: top, early: early), other = top.appendingPathComponent("later", isDirectory: true)
await MainActor.run { gone.display(byName) }; await gone.reloaded(other)
var why = await gone.failure, ready = await gone.ready; check(!why.isEmpty && !ready, "missing folder")
try! fm.createDirectory(at: other, withIntermediateDirectories: true); await gone.reloaded(other)
why = await gone.failure; ready = await gone.ready; check(why.isEmpty && ready, "folder is back: \(why)")
// the listing read ahead is still on its way: waited for off the main thread, or read again
let slow = LaunchListing(); slow.begin(root: { top }, folder: { usleep(120_000); return folder }, display: { byName })
let late = await ExplorerModel(root: top, early: slow)
await MainActor.run { late.display(byName); let a = Date(); late.reload(folder); check(Date().timeIntervalSince(a) < 0.05 && !late.ready, "the main thread does not wait") }
for _ in 0 ..< 200 { if await late.ready { break }; try? await Task.sleep(nanoseconds: 5_000_000) }
got = await names(late); check(got.count == 6, "late: \(got)")
try? fm.removeItem(at: top)
print(fails == 0 ? "EXPLORERMODEL OK" : "EXPLORERMODEL FAIL \(fails)")
exit(fails == 0 ? 0 : 1)
