import Foundation

/// POST /api/keyboard: the keyboard of the computer as a real keyboard of the phone, for the live screen. The same virtual HID keyboard as `key.connect_keyboard` of the scripts
/// (Lua/compat/input_devices.lua: descriptor, properties, report), so shortcuts, held keys and their repetition are those of a cable keyboard. The page sends which keys are down, not what
/// happened to them: a report that is lost leaves no key hanging. It repeats itself while the switch is on; keys of a page that is gone go up soon, the device leaves a little later.
/// Needs the entitlement of that device, as WebMouse; refused by iOS, the reason is the answer. Called on WebControlServer.touchQueue, one after the other.
enum WebKeyboard {
    /// Eight modifiers, one empty byte, six keys; five lights the phone may set.
    private static let descriptor: [UInt8] = [0x05, 0x01, 0x09, 0x06, 0xA1, 0x01, 0x05, 0x07, 0x19, 0xE0, 0x29, 0xE7, 0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x08, 0x81, 0x02, 0x75, 0x08, 0x95, 0x01, 0x81, 0x01,
                                              0x05, 0x08, 0x19, 0x01, 0x29, 0x05, 0x75, 0x01, 0x95, 0x05, 0x91, 0x02, 0x75, 0x03, 0x95, 0x01, 0x91, 0x01,
                                              0x05, 0x07, 0x19, 0x00, 0x2A, 0xFF, 0x00, 0x15, 0x00, 0x26, 0xFF, 0x00, 0x75, 0x08, 0x95, 0x06, 0x81, 0x00, 0xC0]
    private static let most = 64                                     // reports in one request
    private static var device: UnsafeMutableRawPointer?, held: [Int] = [], turn = 0
    static var idleLimit = 20.0, heldLimit = 3.0                     // shorter in the test

    private static func open() -> String? {
        if device != nil { return nil }
        let texts = [("Product", "XXTouch Keyboard"), ("Manufacturer", "XXTouch"), ("Transport", "USB")].map { (strdup($0.0), strdup($0.1)) }
        let numbers = [("VendorID", 0x5858), ("ProductID", 1)].map { (strdup($0.0), Int64($0.1)) }
        defer { texts.forEach { free($0.0); free($0.1) }; numbers.forEach { free($0.0) } }
        let p = texts.map { MocInputProperty(key: $0.0, text: $0.1, number: 0, truth: 0) } + numbers.map { MocInputProperty(key: $0.0, text: nil, number: $0.1, truth: 0) }
        var err = [CChar](repeating: 0, count: 256)
        device = moc_input_device_open(p, Int32(p.count), descriptor, descriptor.count, &err, err.count)
        guard device != nil else { return String(cString: err) }
        held = []
        usleep(300_000)                                              // iOS takes in a new device
        return nil
    }
    private static func send(_ down: [Int]) -> Bool {
        var mods: UInt8 = 0, keys: [UInt8] = []
        for u in down { if u >= 0xE0 { mods |= 1 << UInt8(u - 0xE0) } else { keys.append(UInt8(u)) } }
        keys = keys.count > 6 ? [UInt8](repeating: 1, count: 6) : keys + [UInt8](repeating: 0, count: 6 - keys.count)       // 1: more keys than the report can name
        let r = [mods, 0] + keys
        guard moc_input_device_report(device, r, r.count) == 0 else { return false }
        held = down
        return true
    }
    /// Keys up, the device leaves.
    static func close() {
        guard let d = device else { return }
        if !held.isEmpty { _ = send([]) }
        moc_input_device_close(d); device = nil; held = []
    }
    private static func watch(_ seconds: Double, _ then: @escaping () -> Void) {
        let now = turn
        WebControlServer.touchQueue.asyncAfter(deadline: .now() + seconds) { if turn == now { then() } }
    }
    /// {"keys": [[usage…], …]}: the keys that are down (usage page 7, 4…231), one state after the other; no state only says that the page is still there. {"off": true}: the page lets it go.
    static func run(_ body: [String: Any]) -> WebConsoleApi.Reply {
        turn += 1
        if body["off"] as? Bool == true { close(); return (0, WebApiCompat.Say.done, nil) }
        guard let given = body["keys"] as? [[Any]], given.count <= most else { return refused() }
        var states: [[Int]] = []
        for s in given {
            var down = Set<Int>()
            for k in s {
                guard let n = (k as? NSNumber)?.doubleValue, n >= 4, n <= 0xE7, n == n.rounded() else { return refused() }
                down.insert(Int(n))
            }
            states.append(down.sorted())
        }
        if let why = open() { return (1, why, nil) }
        var pause = false
        for s in states where s != held {
            if pause { usleep(8_000) }                               // two reports at one moment are one for iOS
            guard send(s) else { moc_input_device_close(device); device = nil; held = []; return (1, "hardware keyboard: iOS did not accept the input", nil) }
            pause = true
        }
        guard held.isEmpty else {
            watch(heldLimit) { _ = send([]); watch(idleLimit, close) }
            return (0, WebApiCompat.Say.done, nil)
        }
        watch(idleLimit, close)
        return (0, WebApiCompat.Say.done, nil)
    }
    /// A wrong request changes nothing, also not how long the device stays.
    private static func refused() -> WebConsoleApi.Reply {
        if device != nil { watch(held.isEmpty ? idleLimit : heldLimit, close) }
        return (8, WebApiCompat.Say.argument, nil)
    }
}
