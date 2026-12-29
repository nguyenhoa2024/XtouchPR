// webserver <home folder> <port>: the web server of the app; the folder must be one that client.py has made (".../webserver.xxxx/home"). Run it inside tests/box.sh. Commands on standard input, one answer line each: see `command`.
import Foundation
import Glibc
setvbuf(stdout, nil, _IOLBF, 0)
signal(SIGPIPE, SIG_IGN)
Explorer.home = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
guard Explorer.home.lastPathComponent == "home", Explorer.home.deletingLastPathComponent().lastPathComponent.hasPrefix("webserver.") else { print("not a test folder"); exit(9) }
let port = UInt16(CommandLine.arguments[2])!, server = WebControlServer.shared
extension WebDoor {
    func change(_ s: State) { queue?.async { self.onState?(s) } }
    /// The system took the port away (sleep, network change).
    func breakDown() { queue?.async { if let s = self.source { shutdown(Int32(s.handle), Int32(SHUT_RDWR)) } } }
    /// The same, over when this returns: whoever connects next meets the door that opens after it.
    func breakNow() { queue?.sync { if let s = self.source { shutdown(Int32(s.handle), Int32(SHUT_RDWR)) } } }
}
extension PageServer { func breakDown() { lock.lock(); let d = door; lock.unlock(); d?.breakNow() } }
/// Descriptors of this process that are a connection somebody has made to it.
func connections() -> Int {
    ((try? FileManager.default.contentsOfDirectory(atPath: "/proc/self/fd")) ?? []).compactMap { Int32($0) }.filter { fd in
        var a = sockaddr_storage(), n = socklen_t(MemoryLayout<sockaddr_storage>.size)
        return withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &n) } } == 0 && Int32(a.ss_family) == AF_INET6
            && withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { UInt16(bigEndian: $0.pointee.sin6_port) } } == port && !listening(fd)
    }.count
}
func listening(_ fd: Int32) -> Bool { var v: Int32 = 0, n = socklen_t(4); return getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &v, &n) == 0 && v != 0 }
nonisolated(unsafe) var elf: WebDoor?
func command(_ c: [String]) -> String {
    let d = UserDefaults.standard, on = c.last == "1"
    switch c[0] {
    case "start": server.start(port: port); return "ok"
    case "stop": server.turnOff(); return "ok"
    case "suspend": server.suspend(); return "ok"
    case "resume": server.resume(); return "ok"
    case "waiting": WebDoor.last?.change(.waiting(.posix(ENETDOWN))); return "ok"
    case "ready": WebDoor.last?.change(.ready); return "ok"
    case "break": WebDoor.last?.breakDown(); return "ok"
    case "state": return "\(server.running) \(server.starting) \(server.waiting) \(server.activeSessions) \(server.lastError ?? "-")"
    /// busy <ms>: the port cannot be opened for so long.
    case "busy": NWListener.busyUntil = ProcessInfo.processInfo.systemUptime + Double(c[1])! / 1000; return "ok"
    case "reopening": return "\(server.reopening)"
    /// page: the address a page of a script gets. pageend: the script has ended. pagebreak: the system takes its port.
    case "page": return PageServer.base() ?? "-"
    /// taken <1|0>: another application has the port of the server on 127.0.0.1.
    case "taken": PosixSocket.stranger = on; return "ok"
    case "pageend": PageServer.shared.close(); return "ok"
    case "pagebreak": PageServer.shared.breakDown(); return "ok"
    case "tls": server.setUseTLS(on); return "\(server.useTLS)"
    case "quit": WebControlServer.quit(); return "ok"
    /// elf <port> <1|0>: a TouchElf port, for a computer that is allowed or not (NetServices.startTouchElf). elf 0: closed.
    case "elf":
        elf?.cancel(); elf = nil
        guard let p = UInt16(c[1]), p > 0 else { return "ok" }
        let main = WebDoor.last; elf = WebDoor(port: p); WebDoor.last = main
        elf?.onLink = { server.adoptTouchElf($0, trusted: on) }; elf?.start(queue: DispatchQueue(label: "elf")); return elf == nil ? "no" : "ok"
    case "set": d.set(on, forKey: c[1]); return "ok"
    case "password": return "\(c.count > 2 ? WebAuth.setPassword(c[2], role: WebRole(rawValue: c[1])!) : WebAuth.clearPassword(role: WebRole(rawValue: c[1])!))"
    case "calls": let p = mock_calls()!; defer { free(p) }; return String(cString: p).split(separator: "\n").joined(separator: "|")
    case "log": AutomationHost.shared.append(c.dropFirst().joined(separator: " ")); return "ok"
    case "facts": let p = mock_facts()!; defer { free(p) }; return String(cString: p)
    /// screen <number>: what the display shows.
    case "screen": mock_screen(Int32(c[1])!); return "ok"
    case "open": return "\(connections())"
    case "selected": return d.string(forKey: AutomationHost.selectedScriptKey) ?? "-"
    case "engine": return "\(AutomationHost.shared.running) \(AutomationHost.shared.paused)"
    /// draft <file> <text>: the editor was left with unsaved changes. drafts <folder>: names that have one.
    case "draft": DraftStore.shared.leave(Explorer.home.appendingPathComponent(c[1]), DraftStore.Draft(text: c[2], original: "")); return "ok"
    case "drafts": return DraftStore.shared.names(in: Explorer.home.appendingPathComponent(c.count > 1 ? c[1] : "")).sorted().joined(separator: "|")
    /// mouseidle <ms>: the virtual mouse leaves after that long without a report. mouserefuse <1|0>: iOS does not give the device.
    case "mouseidle": WebMouse.idleLimit = Double(c[1])! / 1000; return "ok"
    /// boardidle <ms> <ms>: the same for the virtual keyboard, without a sign and with keys down. showlife <ms>: a stream of pictures ends after that long.
    case "boardidle": WebKeyboard.idleLimit = Double(c[1])! / 1000; WebKeyboard.heldLimit = Double(c[2])! / 1000; return "ok"
    case "showlife": WebControlServer.showLife = Double(c[1])! / 1000; return "ok"
    case "mouserefuse": mock_mouse_refuse(on ? 1 : 0); return "ok"
    /// activation app|none|slow: the licence page of the application is played here; no licence server is asked. Only XTPR-2222-3333-4444-5555 is a good key.
    case "activation":
        WebActivation.patience = 1.5; WebActivation.perMinute = c.count > 2 ? Int(c[2])! : 5
        WebActivation.perform = c[1] == "none" ? nil : { key, done in
            mock_call("activate \(LicensePolicy.maskedKey(key)) \(key.count)")
            let good = LicensePolicy.normalized(key) == "XTPR-2222-3333-4444-5555"
            DispatchQueue.main.asyncAfter(deadline: .now() + (c[1] == "slow" ? 0.6 : 0.01)) { done(.init(ok: good, message: good ? "valid" : "refused by the page", expires: good ? 1_900_000_000 : -1)) }
        }
        return "ok"
    case "holdlimit": WebConsoleApi.holdLimit = Double(c[1])! / 1000; return "ok"
    /// hold <ms>: the queue that writes files is busy.
    case "hold": let ms = UInt32(c[1])!; WebApiCompat.fileQueue.async { usleep(ms * 1000) }; return "ok"
    default: return "?"
    }
}
Thread.detachNewThread {
    while let line = readLine() {
        let answer = DispatchQueue.main.sync { command(line.split(separator: " ").map(String.init)) }
        print(answer)
    }
    exit(0)
}
dispatchMain()
