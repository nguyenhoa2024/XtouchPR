// iOS/LicenseLease.swift with real signatures (OpenSSL instead of CryptoKit). Without arguments: against a server made here, which can also lie.
// live <address> <key>…: against a License Server on this computer (tests/licenselease/live.sh).
import CryptoKit
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

var fails = 0, done = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { done += 1; if !ok { fails += 1; print("FAIL line \(line): \(what)") } }

final class Memory: LicenseKeeping {
    var plain: Credentials?, key: PlainSigner?, kept = LicenseRecord(), broken = false, noSave = false, noUpdate = false, saved: (() -> Void)?
    var who: Credentials? { get { kept.who ?? plain } set { plain = newValue; if kept.who != nil { kept.who = newValue } } }
    func credentials(create: Bool) throws -> Credentials? { if broken { throw VaultError.failed }; if who == nil, create { who = .init(device: UUID().uuidString, key: "") }; return who }
    func save(_ c: Credentials) throws { if broken || noSave { throw VaultError.failed }; who = c }
    func signer(create: Bool, replace: Bool) throws -> DeviceSigner? { if key == nil, create { key = .init(key: .init()) }; return key }
    func record() throws -> LicenseRecord { if broken { throw VaultError.failed }; return kept }
    @discardableResult func update(_ change: (inout LicenseRecord) throws -> Void) throws -> LicenseRecord { if noUpdate { throw VaultError.failed }; var r = kept; try change(&r); kept = r; saved?(); return r }
    func copy() -> Memory { let m = Memory(); m.who = who; m.key = key; m.kept = kept; return m }
}
struct Clock { var wall = 1_800_000_000.0, mono = 1000.0, boot = "A"
    mutating func pass(_ s: Double) { wall += s; mono += s }
    mutating func restart() { mono = 5; boot += "x" }
    var now: LicenseTime { .init(wall: wall, mono: mono, boot: boot) } }

nonisolated(unsafe) let root = Curve25519.Signing.PrivateKey(), signer = Curve25519.Signing.PrivateKey(), next = Curve25519.Signing.PrivateKey(), stranger = Curve25519.Signing.PrivateKey()
func b64(_ k: Curve25519.Signing.PrivateKey) -> String { k.publicKey.rawRepresentation.base64EncodedString() }
let trust = LicenseTrust(root: b64(root), pinned: ["one": b64(signer)])
func seal(_ purpose: String, _ k: Curve25519.Signing.PrivateKey, _ json: Data) -> String { let t = LicenseText.toURL(json); return t + "." + LicenseText.toURL(try! k.signature(for: Data((purpose + "\n" + t).utf8))) }
func certificate(_ kid: String, _ k: Curve25519.Signing.PrivateKey, serial: Int = 1, from: Int = 0, to: Int = 2_000_000_000, by: Curve25519.Signing.PrivateKey = root, purpose: String = "XTPR2-KEY") -> String {
    seal(purpose, by, Data(#"{"v":1,"kid":"\#(kid)","pub":"\#(b64(k))","serial":\#(serial),"nbf":\#(from),"exp":\#(to)}"#.utf8))
}

/// The server; every test changes what it does.
final class Server {
    var time = 1_800_000_000, reason = "ok", exp: Int? = nil, days = 7, kid = "one", key = signer, cert: String?, status = 200, down = false, asked = 0, last: [String: Any] = [:]
    var change: (inout LicenseAnswer) -> Void = { _ in }, raw: ((String) -> Data)?, during: (() -> Void)?, strictClock = false
    func reply(_ path: String, _ body: Data) throws -> (Int, Data) {
        asked += 1; if down { throw URLError(.notConnectedToInternet) }
        let q = try JSONSerialization.jsonObject(with: body) as! [String: Any]; last = q
        var why = reason; if strictClock, abs((q["ts"] as! Int) - time) > 300 { why = "clock" }
        var a = LicenseAnswer(v: 2, aud: "com.xtouchpr.XXTExplorer", act: path, kid: kid, ok: why == "ok", reason: why, key: LicenseText.hex(q["key"] as! String), dev: LicenseText.hex(q["device"] as! String),
                              dk: LicenseText.hex(q["deviceKey"] as! String), nonce: q["nonce"] as! String, iat: time, lic: "1", exp: exp, until: why == "ok" && path != "deactivate" ? min(time + days * 86400, exp ?? .max) : nil, max: 1, used: 1)
        change(&a)
        let token = seal("XTPR2-ANS", key, try JSONEncoder().encode(a))
        during?()
        let whole = try JSONEncoder().encode(SealedAnswer(answer: token, cert: cert))
        return (status, raw?(token) ?? whole)
    }
}
struct Phone {
    let vault = Memory(), server = Server(); let box = Box()
    final class Box { var clock = Clock() }
    var client: LicenseClient { LicenseClient(keeper: vault, trust: trust, clock: { [box] in box.clock.now }, send: { [server] in try server.reply($0, $1) }) }
    func ask(_ act: LicenseAct, _ key: String? = nil) async -> LicenseClient.Outcome? { try? await client.ask(act, key: key, app: "0.52", system: "15.8") }
    /// Time goes by, for the phone and for the server.
    func pass(_ s: Double) { box.clock.pass(s); server.time += Int(s) }
    func state(_ v: Memory? = nil) -> LicenseState { let v = v ?? vault; return LicenseRules.state(v.kept, who: (v.who?.key ?? "", v.who?.device ?? "", v.key?.publicText ?? ""), trust: trust, time: box.clock.now) }
    var open: Bool { state().until != nil }
    static func active(_ change: (Server) -> Void = { _ in }) async -> Phone { let p = Phone(); change(p.server); let o = await p.ask(.activate, "KEY-00000001"); check(o == .ok && p.open, "activated: \(String(describing: o))"); return p }
}
let day = 86400.0

func offline() async {
    let p = await Phone.active()
    if case .valid(let until, let end) = p.state() { check(until.timeIntervalSince1970 == 1_800_000_000 + 7 * day && end == nil, "seven days, also without an end") } else { check(false, "valid") }
    p.server.down = true
    p.pass(7 * day - 10); check(p.open, "just before the end")
    let o = await p.ask(.check); check(o == .unreachable(status: 0) && p.open, "no network changes nothing")
    p.pass(20); check(p.state() == .tooLongOffline, "over after seven days")
    p.server.down = false; let again = await p.ask(.check); check(again == .ok && p.open, "comes back by itself")
    let q = await Phone.active { $0.days = 3650 }; q.pass(7 * day + 1); check(q.state() == .tooLongOffline, "the application goes no further than seven days, whatever the server says")
    let r = await Phone.active { $0.days = 2 }; r.pass(2 * day + 1); check(r.state() == .tooLongOffline, "a shorter time of the server counts")
    let s = await Phone.active { $0.exp = 1_800_000_000 + 3 * 86400 }; s.pass(3 * day + 1); check(s.state() == .ended, "the end of the licence")
}
func clocks() async {
    var p = await Phone.active()
    p.box.clock.wall -= 30 * day; check(p.open, "clock set back, same start: the time of the server goes on")
    if case .valid(let u, _) = p.state() { check(abs(u.timeIntervalSince1970 - (p.box.clock.wall + 7 * day)) < 60, "the date is shown by the clock of the phone") }
    p.box.clock.pass(7 * day + 1); check(p.state() == .tooLongOffline, "and it does not help")
    p = await Phone.active(); p.box.clock.wall += 400 * day; check(p.open, "clock set forward: nothing is lost")
    p = await Phone.active(); p.pass(5 * day); try! p.vault.update { $0.mark.reach(p.box.clock.now) }; p.box.clock.wall -= 5 * day; p.box.clock.restart()
    check(p.state() == .clock, "set back and started again: asked first")
    p.server.strictClock = true; let o = await p.ask(.check); check(o == .ok && p.open && p.server.asked == 3, "asked once more with the time of the server: \(p.server.asked)")
    p = await Phone.active(); p.pass(5 * day); try! p.vault.update { $0.mark.reach(p.box.clock.now) }; p.box.clock.restart(); check(p.open, "an ordinary start")
    p.box.clock.wall -= 1800; check(p.open, "half an hour less is no fraud"); p.pass(2 * day + 3700); check(!p.open, "and still ends")
    // An old lease with a clock before it was made.
    let v = p.vault.copy(); v.kept.mark = .init(); p.box.clock.wall = 1_700_000_100; check(p.state(v) == .clock, "the answer itself says how late it is at least")
}
func forged() async {
    for (what, change) in [("no signature", { (s: Server) in s.raw = { t in Data(#"{"answer":"\#(t.split(separator: ".")[0])"}"#.utf8) } }), ("empty signature", { $0.raw = { t in Data(#"{"answer":"\#(t.split(separator: ".")[0])."}"#.utf8) } }),
                           ("the form of the first protocol", { $0.raw = { _ in Data(#"{"valid":true,"reason":"ok","expires":4859740800,"perpetual":true}"#.utf8) } }), ("html", { $0.raw = { _ in Data("<html>".utf8) } }),
                           ("another signer", { $0.key = stranger }), ("unknown key id", { $0.kid = "two"; $0.key = stranger }), ("unknown key id without a certificate", { $0.kid = "two"; $0.key = next }),
                           ("certificate by a stranger", { $0.kid = "two"; $0.key = stranger; $0.cert = certificate("two", stranger, by: stranger) }), ("certificate by the signing key", { $0.kid = "two"; $0.key = stranger; $0.cert = certificate("two", stranger, by: signer) }),
                           ("certificate of another key id", { $0.kid = "two"; $0.key = next; $0.cert = certificate("three", next) }), ("certificate over", { $0.kid = "two"; $0.key = next; $0.cert = certificate("two", next, to: 1_700_000_000) }),
                           ("certificate not yet valid", { $0.kid = "two"; $0.key = next; $0.cert = certificate("two", next, from: 1_900_000_000) }), ("serial 0", { $0.kid = "two"; $0.key = next; $0.cert = certificate("two", next, serial: 0) }),
                           ("an answer as certificate", { $0.kid = "two"; $0.key = next; $0.cert = certificate("two", next, purpose: "XTPR2-ANS") }),
                           ("another nonce", { $0.change = { $0.nonce = "x" } }), ("another key", { $0.change = { $0.key = LicenseText.hex("other") } }), ("another device", { $0.change = { $0.dev = LicenseText.hex("other") } }),
                           ("another device key", { $0.change = { $0.dk = LicenseText.hex("other") } }), ("another purpose", { $0.change = { $0.act = "check" } }), ("another application", { $0.change = { $0.aud = "com.other" } }), ("another version", { $0.change = { $0.v = 1 } }),
                           ("ok with another reason", { $0.change = { $0.reason = "revoked" } }), ("HTTP 500", { $0.status = 500 }), ("HTTP 404", { $0.status = 404 })] as [(String, (Server) -> Void)] {
        let p = Phone(); change(p.server); let o = await p.ask(.activate, "KEY-00000001")
        if case .unreachable? = o {} else { check(false, "\(what): \(String(describing: o))") }
        check(!p.open && p.vault.kept.lease == nil, what + " unlocks nothing")
        let q = await Phone.active(); q.pass(100); change(q.server); if what != "another purpose" { _ = await q.ask(.check); check(q.open, what + " takes nothing away") }
        q.pass(8 * day); check(!q.open, what + " does not prolong")
    }
    let p = await Phone.active(), t = p.vault.kept.lease!.answer
    for i in stride(from: 0, to: t.count, by: 7) { let v = p.vault.copy(); var c = Array(t); c[i] = c[i] == "A" ? "B" : "A"; v.kept.lease!.answer = String(c); check(p.state(v) == .none, "changed at \(i)") }
}
func stored() async {
    let p = await Phone.active()
    var v = p.vault.copy(); v.key = .init(key: .init()); check(p.state(v) == .none, "copied to a phone with another device key")
    v = p.vault.copy(); v.who = .init(device: "other", key: v.who!.key); check(p.state(v) == .none, "other installation"); v.who = .init(device: p.vault.who!.device, key: "other"); check(p.state(v) == .none, "other key"); v.who = nil; check(p.state(v) == .none, "no key")
    check(LicenseRules.state(p.vault.kept, who: nil, trust: trust, time: p.box.clock.now).until != nil && LicenseRules.state(.init(), who: nil, trust: trust, time: p.box.clock.now) == .none, "a process without the Keychain goes by the signature")
    check(LicenseRules.state(p.vault.kept, who: nil, trust: .app, time: p.box.clock.now) == .none, "not signed by the keys of the application")
    var bare = p.vault.kept; bare.who = nil; let shift = p.box.clock.now; check(LicenseRules.state(bare, who: nil, trust: trust, time: .init(wall: shift.wall + 30 * day, mono: shift.mono, boot: shift.boot)).until != nil, "the copy for a process without the Keychain knows the time of the server too")
    let back = try! JSONDecoder().decode(LicenseRecord.self, from: JSONEncoder().encode(p.vault.kept)); check(back == p.vault.kept, "stored and read")
    check((try? JSONDecoder().decode(LicenseRecord.self, from: Data(#"{"device":"d","key":"k","expiry":9e9,"checked":9e9}"#.utf8))) == nil, "what the versions up to 0.51 stored is no licence")
}
func withdrawn() async {
    for why in LicenseRules.withdrawing.sorted() {
        let p = await Phone.active(), old = p.vault.kept.lease; p.pass(100); p.server.reason = why
        let o = await p.ask(.check); check(o == .refused(why) && !p.open && p.vault.kept.reason == why, why + ": locked")
        check(p.vault.who?.key == "KEY-00000001", why + ": the key stays")
        try! p.vault.update { $0.lease = old }; check(p.state() == .none, why + ": the answer of before does not come back")
        p.pass(10); p.server.reason = "ok"; let again = await p.ask(.check); check(again == .ok && p.open, why + ": open again when the server says so")
        check(LicenseRules.message(for: why) != LicenseRules.message(for: nil), why + " has a text")
    }
    for why in ["proof", "replay", "clock", "something new"] { let p = await Phone.active(); p.server.reason = why; let o = await p.ask(.check); check(o == .unreachable(status: 200) && p.open, why + ": keeps what was confirmed") }
    let p = await Phone.active(); p.pass(10); p.server.reason = "not_found"; let o = await p.ask(.activate, "KEY-00000002"); check(o == .refused("not_found") && p.open && p.vault.who?.key == "KEY-00000001", "a new key that is wrong leaves the old licence")
    p.server.reason = "ok"; p.pass(10); let n = await p.ask(.activate, "KEY-00000002"); check(n == .ok && p.open && p.vault.who?.key == "KEY-00000002", "a new key takes over")
    let old = p.vault.kept.lease; p.pass(10); let u = await p.ask(.deactivate); check(u == .ok && !p.open && p.vault.kept.lease == nil, "unbound"); try! p.vault.update { $0.lease = old }; check(!p.open, "unbound stays unbound")
    let r = await p.ask(.activate, "KEY-00000002"); check(r == .ok && p.open, "activated again in the same second")
}
func overlapping() async {
    // The daily question is on its way while the user does something else.
    var p = await Phone.active(); p.pass(10); p.server.during = { [v = p.vault, s = p.server] in s.during = nil; try! v.update { $0.lease = nil; $0.refused = s.time } }
    var o = await p.ask(.check); check(o == .late && !p.open, "unbound meanwhile: \(String(describing: o))")
    p = await Phone.active(); p.pass(10); p.server.during = { [v = p.vault, s = p.server] in s.during = nil; v.who!.key = "KEY-00000002" }
    o = await p.ask(.check); check(o == .late, "another key meanwhile")
    p = await Phone.active(); p.pass(10); p.server.reason = "revoked"; p.server.during = { [v = p.vault, s = p.server] in s.during = nil; v.who!.key = "KEY-00000002" }
    let before = p.vault.kept; o = await p.ask(.check); check(o == .late && p.vault.kept.lease == before.lease && p.vault.kept.reason == nil, "a refusal of the old key says nothing about the new one")
    // Two processes ask; the answers come in the other order.
    for (first, second) in [("revoked", "ok"), ("ok", "revoked")] {
        p = await Phone.active(); p.pass(10); p.server.reason = first; let other = p.vault, s = p.server, c = p.client
        s.during = { s.during = nil; let done = DispatchSemaphore(value: 0); s.time += 5; s.reason = second
            Task.detached { let n = try? await c.ask(.check, app: "0.52", system: "15.8"); check(n == (second == "ok" ? .ok : .refused(second)), "the newer answer: \(String(describing: n))"); done.signal() }; done.wait() }
        o = await p.ask(.check); check(o == .late && p.open == (second == "ok") && other.kept.reason == (second == "ok" ? nil : second), "\(first) came after the newer \(second): \(String(describing: o))")
    }
    // Key and answer are one step: nothing written, everything as before; only the older place not written, the new licence counts.
    p = await Phone.active(); p.pass(10); p.vault.noUpdate = true; o = await p.ask(.activate, "KEY-00000002"); p.vault.noUpdate = false
    check(o == nil && p.open && p.vault.who?.key == "KEY-00000001", "the answer could not be stored: the old licence stays"); p.server.reason = "ok"; o = await p.ask(.check); check(o == .ok && p.open, "and goes on")
    p.pass(10); p.vault.noSave = true; o = await p.ask(.activate, "KEY-00000002"); check(o == .ok && p.open && p.vault.who?.key == "KEY-00000002" && p.vault.plain?.key == "KEY-00000001", "the record counts")
}
func keys() async {
    let p = await Phone.active(); p.pass(10); p.server.kid = "two"; p.server.key = next; p.server.cert = certificate("two", next, serial: 2)
    var o = await p.ask(.check); check(o == .ok && p.open && p.vault.kept.serial == 2, "a new signing key with its certificate")
    p.pass(10); p.server.kid = "one"; p.server.key = signer; p.server.cert = nil; o = await p.ask(.check); check(o == .unreachable(status: 200), "the key of before is over")
    p.server.kid = "three"; p.server.key = stranger; p.server.cert = certificate("three", stranger, serial: 1); o = await p.ask(.check); check(o == .unreachable(status: 200), "a lower serial is refused")
    p.server.cert = certificate("three", stranger, serial: 3); o = await p.ask(.check); check(o == .ok && p.vault.kept.serial == 3, "a higher one counts")
}
func rest() async {
    let p = Phone(); var o = await p.ask(.check); check(o == .refused("device_unknown") && p.server.asked == 0, "nothing to ask without a key")
    o = await p.ask(.deactivate); check(o == .refused("device_unknown") && p.server.asked == 0, "nothing to give back")
    p.vault.broken = true; o = await p.ask(.activate, "KEY-00000001"); check(o == nil, "the Keychain does not answer"); p.vault.broken = false
    _ = await p.ask(.activate, "KEY-00000001"); check(Set(p.server.last.keys) == ["v", "key", "device", "nonce", "ts", "deviceKey", "proof", "appVersion", "osVersion", "info"] && (p.server.last["nonce"] as! String).count == 32, "what is sent")
    let n1 = p.server.last["nonce"] as! String; _ = await p.ask(.check); check(n1 != p.server.last["nonce"] as! String, "a nonce of its own each time")
    func due(_ app: String = "0.52") -> Bool { LicenseRules.due(p.vault.kept, trust: trust, time: p.box.clock.now, app: app) }
    check(!due() && due("0.53"), "a new version asks at once"); p.pass(day - 5); check(!due(), "not yet"); p.pass(10); check(due(), "once a day"); check(LicenseRules.due(.init(), trust: trust, time: p.box.clock.now, app: ""), "nothing known: ask")
    check(LicenseText.fromURL("") == nil && LicenseText.fromURL("a+b/") == nil && LicenseText.fromURL("a=") == nil && LicenseText.fromURL("_-8") == Data([255, 239]), "base64url")
    check(LicenseTrust.app.pinned.values.allSatisfy { Data(base64Encoded: $0)?.count == 32 } && Data(base64Encoded: LicenseTrust.app.root)?.count == 32 && LicenseClient.server.hasPrefix("https://"), "built in")
}

/// Against the real server: tests/licenselease/live.sh starts it with a root key of its own and controls it over standard input and output.
func live(_ base: String, _ words: [String]) async {
    let root = words[0], kid = words[1], pub = words[2], key = words[3]
    let t = LicenseTrust(root: root, pinned: [kid: pub]), v = Memory()
    func client(_ v: Memory, _ clock: @escaping () -> LicenseTime = { .now }) -> LicenseClient {
        LicenseClient(keeper: v, trust: t, clock: clock) { path, body in
            var r = URLRequest(url: URL(string: base + "/api/v2/license/" + path)!, timeoutInterval: 12); r.httpMethod = "POST"; r.httpBody = body; r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let (d, a) = try await URLSession.shared.data(for: r); return ((a as! HTTPURLResponse).statusCode, d)
        }
    }
    func ask(_ act: LicenseAct, _ k: String? = nil, _ v: Memory, _ clock: @escaping () -> LicenseTime = { .now }) async -> LicenseClient.Outcome? { try? await client(v, clock).ask(act, key: k, app: "0.52", system: "15.8", facts: ["name": "Máy \"1\" 😀", "serial": "S"]) }
    func state(_ v: Memory) -> LicenseState { LicenseRules.state(v.kept, who: (v.who?.key ?? "", v.who?.device ?? "", v.key?.publicText ?? ""), trust: t, time: .now) }
    func tell(_ s: String) { print("> " + s); fflush(stdout); _ = readLine() }
    var o = await ask(.activate, key, v); check(o == .ok, "activate \(String(describing: o))")
    if case .valid(let u, nil) = state(v) { check(abs(u.timeIntervalSinceNow - 7 * day) < 60, "seven days") } else { check(false, "valid") }
    o = await ask(.check, nil, v); check(o == .ok, "check")
    o = await ask(.check, nil, v, { var n = LicenseTime.now; n.wall += 9 * day; n.boot = "other"; return n }); check(o == .ok, "a phone with a wrong clock \(String(describing: o))")
    let w = Memory(); o = await ask(.activate, key, w); check(o == .refused("device_limit") && state(w) == .none, "limit")
    let c = Memory(); c.who = v.who; o = await ask(.check, nil, c); check(o == .refused("device_mismatch"), "a copied installation")
    o = await ask(.activate, "XTPR-AAAA-AAAA-AAAA-AAAA", w); check(o == .refused("not_found"), "no such key")
    tell("rotate"); o = await ask(.check, nil, v); check(o == .ok && v.kept.serial == 1, "a new signing key \(String(describing: o))")
    tell("lock"); o = await ask(.check, nil, v); check(o == .refused("locked") && state(v) == .none, "locked"); tell("unlock"); o = await ask(.check, nil, v); check(o == .ok && state(v).until != nil, "unlocked")
    tell("ban"); o = await ask(.check, nil, v); check(o == .refused("device_banned"), "banned"); o = await ask(.activate, key, v); check(o == .refused("device_banned") && state(v) == .none, "banned stays banned")
    tell("unban"); o = await ask(.activate, key, v); check(o == .ok, "activated again"); o = await ask(.deactivate, nil, v); check(o == .ok && state(v) == .none, "unbound")
    o = await ask(.activate, key, w); check(o == .ok, "the place is free"); tell("revoke"); o = await ask(.check, nil, w); check(o == .refused("revoked") && state(w) == .none, "revoked"); o = await ask(.activate, key, w); check(o == .refused("revoked"), "revoked for ever")
}

let args = Array(CommandLine.arguments.dropFirst())
if args.first == "live" { await live(args[1], Array(args.dropFirst(2))) } else { await offline(); await clocks(); await forged(); await stored(); await withdrawn(); await overlapping(); await keys(); await rest() }
print(fails == 0 ? "LICENSELEASE OK (\(done) checks)" : "LICENSELEASE FAIL (\(fails) of \(done))"); exit(fails == 0 ? 0 : 1)
