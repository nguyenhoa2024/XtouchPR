import Foundation

/// What the recorder saw, as a script that does it again. Pure text, test: tests/recording.
enum TouchRecording {
    /// `lines`: one "RA(milliseconds,function,…)" per event (Lua/compat/input.c). Left out: the volume buttons that are not wanted, buttons that are not let go of, and what belongs to a finger that was down before the recording began
    /// (the one that tapped "record").
    static func clean(_ text: String, up: Bool, down: Bool) -> [String] {
        var held: Set<Substring> = []
        var lines: [String] = text.split(separator: "\n").compactMap { line in
            if !up, line.contains("\"VOLUMEUP\"") { return nil }
            if !down, line.contains("\"VOLUMEDOWN\"") { return nil }
            guard let call = line.range(of: "touch.") else { return String(line) }
            let words = line[call.upperBound...].split(whereSeparator: { $0 == "," || $0 == "(" || $0 == ")" })
            guard words.count > 1 else { return String(line) }                                        // hand_begin, hand_end
            switch words[0] {
            case "on": held.insert(words[1])
            case "off": if held.remove(words[1]) == nil { return nil }
            default: if !held.contains(words[1]) { return nil }
            }
            return String(line)
        }
        // A button that is still down at the end (the volume button held to stop the recording): played back it would stay down for ever, nothing lets go of keys when a script ends.
        var pressed: [String: [Int]] = [:]                                                               // a button that is held says "down" again and again
        for (i, line) in lines.enumerated() {
            if let r = line.range(of: "key.down") { pressed[String(line[r.upperBound...]), default: []].append(i) }
            else if let r = line.range(of: "key.up") { pressed[String(line[r.upperBound...])] = nil }
        }
        for i in pressed.values.joined().sorted(by: >) { lines.remove(at: i) }
        return lines
    }
    /// play_speed and play_times are what people change afterwards; the names are those of the original's recordings, which other tools know.
    static func script(_ lines: [String], old: Bool, at: String) -> String {
        guard !old else { return "-- XtouchPR, \(at)\nscreen.init(0)\n" + lines.joined(separator: "\n") + "\n" }
        return """
        -- Recorded with XtouchPR, \(at)
        local play_speed = 1      -- 2 = twice as fast
        local play_times = 1      -- how often

        local actions = {}
        local function RA(ms, what, ...) actions[#actions + 1] = { ms, what, ... } end

        \(lines.joined(separator: "\n"))

        local before = screen.init(0)      -- places of the upright screen
        for _ = 1, play_times do
          local begun = sys.mtime()
          for _, a in ipairs(actions) do
            local left = math.floor(a[1] / play_speed) - (sys.mtime() - begun)
            if left > 0 then sys.msleep(left) end
            a[2](table.unpack(a, 3))
          end
        end
        screen.init(before)

        """
    }
}
