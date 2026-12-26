import Foundation

/// POST /api/mouse: the mouse of the live screen as a real pointer device. The same virtual HID mouse as `mouse.connect` of the scripts (Lua/compat/input_devices.lua: descriptor, properties,
/// report), opened with the first report of a page and closed when none came for a while, so no pointer stays on the phone after the page is gone. Needs the entitlement of that device
/// (iOS/CompatInput.c); refused by iOS, the reason is the answer and nothing pretends to move. Called on WebControlServer.touchQueue, one after the other.
enum WebMouse {
    /// Buttons 1…32, x and y −2047…2047, wheel and pan −127…127: `MOUSE_REPORT` of input_devices.lua.
    private static let descriptor: [UInt8] = [0x05, 0x01, 0x09, 0x02, 0xA1, 0x01, 0x09, 0x01, 0xA1, 0x00, 0x05, 0x09, 0x19, 0x01, 0x29, 0x20, 0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x20, 0x81, 0x02,
                                              0x05, 0x01, 0x09, 0x30, 0x09, 0x31, 0x16, 0x01, 0xF8, 0x26, 0xFF, 0x07, 0x75, 0x10, 0x95, 0x02, 0x81, 0x06,
                                              0x09, 0x38, 0x15, 0x81, 0x25, 0x7F, 0x75, 0x08, 0x95, 0x01, 0x81, 0x06, 0x05, 0x0C, 0x0A, 0x38, 0x02, 0x95, 0x01, 0x81, 0x06, 0xC0, 0xC0]
    private static var device: UnsafeMutableRawPointer?, buttons: UInt32 = 0, turn = 0
    static var idleLimit = 20.0                                      // shorter in the test

    private static func open() -> String? {
        if device != nil { return nil }
        let texts = [("Product", "XXTouch Mouse"), ("Manufacturer", "XXTouch"), ("Transport", "USB")].map { (strdup($0.0), strdup($0.1)) }
        let numbers = [("VendorID", 0x5858), ("ProductID", 6), ("VersionNumber", 1)].map { (strdup($0.0), Int64($0.1)) }
        defer { texts.forEach { free($0.0); free($0.1) }; numbers.forEach { free($0.0) } }
        let p = texts.map { MocInputProperty(key: $0.0, text: $0.1, number: 0, truth: 0) } + numbers.map { MocInputProperty(key: $0.0, text: nil, number: $0.1, truth: 0) }
        var err = [CChar](repeating: 0, count: 256)
        device = moc_input_device_open(p, Int32(p.count), descriptor, descriptor.count, &err, err.count)
        guard device != nil else { return String(cString: err) }
        buttons = 0
        usleep(300_000)                                              // iOS takes in a new device
        return nil
    }
    private static func send(_ dx: Int, _ dy: Int, _ wheel: Int, _ pan: Int) -> Bool {
        var r = [UInt8](repeating: 0, count: 10)
        withUnsafeBytes(of: buttons.littleEndian) { r.replaceSubrange(0 ..< 4, with: $0) }
        withUnsafeBytes(of: Int16(dx).littleEndian) { r.replaceSubrange(4 ..< 6, with: $0) }
        withUnsafeBytes(of: Int16(dy).littleEndian) { r.replaceSubrange(6 ..< 8, with: $0) }
        r[8] = UInt8(bitPattern: Int8(wheel)); r[9] = UInt8(bitPattern: Int8(pan))
        return moc_input_device_report(device, r, r.count) == 0
    }
    /// Buttons up, the device leaves.
    static func close() {
        guard let d = device else { return }
        buttons = 0; _ = send(0, 0, 0, 0)
        moc_input_device_close(d); device = nil
    }
    /// {"dx", "dy"}: the way since the last report; {"wheel", "pan"}: steps; {"buttons"}: those held now, bit 0 left, 1 right, 2 middle; {"off": true}: the page lets the mouse go.
    static func run(_ body: [String: Any]) -> WebConsoleApi.Reply {
        func whole(_ k: String, _ limit: Int) -> Int? {
            guard let v = body[k] else { return 0 }
            guard let n = (v as? NSNumber)?.doubleValue, n.isFinite, abs(n) <= Double(limit) else { return nil }
            return Int(n.rounded())
        }
        turn += 1
        if body["off"] as? Bool == true { close(); return (0, WebApiCompat.Say.done, nil) }
        guard var dx = whole("dx", 20_000), var dy = whole("dy", 20_000), let wheel = whole("wheel", 127), let pan = whole("pan", 127), let held = whole("buttons", 7), held >= 0 || body["buttons"] == nil else { return (8, WebApiCompat.Say.argument, nil) }
        if let why = open() { return (1, why, nil) }
        if body["buttons"] != nil { buttons = UInt32(held) }
        var first = true, ok = true
        while ok, first || dx != 0 || dy != 0 {                      // a long way in steps the device can report
            let x = max(-2047, min(2047, dx)), y = max(-2047, min(2047, dy))
            ok = send(x, y, first ? wheel : 0, first ? pan : 0)
            dx -= x; dy -= y; first = false
        }
        guard ok else { moc_input_device_close(device); device = nil; return (1, "hardware mouse: iOS did not accept the input", nil) }
        let now = turn
        WebControlServer.touchQueue.asyncAfter(deadline: .now() + idleLimit) { if turn == now { close() } }
        return (0, WebApiCompat.Say.done, nil)
    }
}
