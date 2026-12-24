// tests/licensepolicy — LicensePolicy (iOS/LicensePolicy.swift) chạy THẬT trên Linux:
// điều kiện chấp nhận gỡ gắn (R8-01) + giữ giao diện khi mất mạng.
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }
func body(_ s: String) -> Data { Data(s.utf8) }

check(LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":true,"reason":"ok","expires":1}"#)), "thành công")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":false}"#)), "valid false, thiếu reason")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":false,"reason":"ok"}"#)), "valid false + ok")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":true}"#)), "thiếu reason")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":true,"reason":"not_found"}"#)), "not_found")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":"true","reason":"ok"}"#)), "valid kiểu chuỗi")
// R9-01: số KHÔNG phải Bool JSON (NSNumber bắc cầu) — phải từ chối
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":1,"reason":"ok"}"#)), "valid = 1")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":1.0,"reason":"ok"}"#)), "valid = 1.0")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":0,"reason":"ok"}"#)), "valid = 0")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":null,"reason":"ok"}"#)), "valid = null")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":true,"reason":null}"#)), "reason = null")
check(!LicensePolicy.unbindAccepted(status: 200, body: body(#"{"valid":true,"reason":1}"#)), "reason số")
check(!LicensePolicy.unbindAccepted(status: 200, body: body("không phải JSON")), "body hỏng")
check(!LicensePolicy.unbindAccepted(status: 200, body: body("[]")), "mảng")
check(!LicensePolicy.unbindAccepted(status: 400, body: body(#"{"valid":true,"reason":"ok"}"#)), "HTTP 400")
check(!LicensePolicy.unbindAccepted(status: 500, body: body(#"{"valid":true,"reason":"ok"}"#)), "HTTP 500")

let now = Date(), later = now.addingTimeInterval(60)
check(LicensePolicy.preserveView(after: URLError(.timedOut), activating: false, active: true, expiry: later, now: now), "mất mạng giữ")
check(!LicensePolicy.preserveView(after: URLError(.badServerResponse), activating: false, active: true, expiry: later, now: now), "lỗi khác không giữ")
check(!LicensePolicy.preserveView(after: URLError(.timedOut), activating: true, active: true, expiry: later, now: now), "kích hoạt không giữ")
check(!LicensePolicy.preserveView(after: URLError(.timedOut), activating: false, active: true, expiry: now, now: now), "hết hạn không giữ")

// dán mã
check(LicensePolicy.pastedKey("  ABCD-1234\n") == "ABCD-1234", "dán: trim")
check(LicensePolicy.pastedKey("") == nil && LicensePolicy.pastedKey(" \n ") == nil, "dán: rỗng")
check(LicensePolicy.pastedKey("AB CD") == nil && LicensePolicy.pastedKey("AB\nCD") == nil && LicensePolicy.pastedKey("AB\u{0}CD") == nil, "dán: ký tự lạ bên trong")
check(LicensePolicy.pastedKey(String(repeating: "A", count: 257)) == nil && LicensePolicy.pastedKey(String(repeating: "A", count: 256)) != nil, "dán: độ dài")
// mã che + kế hoạch lưu khi gỡ gắn (R12-02/03)
check(LicensePolicy.maskedKey("ABCD-1234-WXYZ") == "••••••••••WXYZ", "che mã: \(LicensePolicy.maskedKey("ABCD-1234-WXYZ"))")
check(LicensePolicy.maskedKey("AB") == "••••" && LicensePolicy.maskedKey("") == "••••", "che mã ngắn")
check(LicensePolicy.maskedKey(String(repeating: "K", count: 100)).count == 16, "che mã dài có trần")
check(!LicensePolicy.maskedKey("SECRET-0001").contains("SECRET"), "không lộ phần đầu")
check(LicensePolicy.unbindStorage(recoverySaved: true) == .movedToRecovery, "lưu được -> chuyển sang bản khôi phục")
check(LicensePolicy.unbindStorage(recoverySaved: false) == .keptInMain, "không lưu được -> GIỮ mã chính")
check(LicensePolicy.unbindStorage(recoverySaved: true, cleared: false) == .notCleared && LicensePolicy.unbindStorage(recoverySaved: false, cleared: false) == .keptInMain, "Keychain từ chối xoá bản chính: nói riêng")

// phiên trong bộ nhớ sau mỗi lần xác minh
let live = LicenseSession(active: true, awaitingNetwork: false, expiry: later), none = LicenseSession(), year = now.addingTimeInterval(1e7)
check(none.after(.verified(later), activating: true, now: now) == live && live.after(.verified(year), activating: true, now: now).expiry == year, "kích hoạt / thay mã thành công")
check(live.after(.refused, activating: true, now: now) == live && live.after(.unreachable, activating: true, now: now) == live, "mã mới hỏng: giữ nguyên phiên đang có")
check(live.after(.refused, activating: false, now: now) == none, "mã đang dùng bị từ chối: khoá")
check(live.after(.unreachable, activating: false, now: now) == live && live.usable, "no connection: the confirmed licence stays usable")
let memory = LicenseMemory(device: "D", key: "K", expiry: later, checked: now)
check(memory.session(device: "D", key: "K", now: now)?.expiry == later && memory.session(device: "D", key: "K", now: now)?.usable == true, "remembered licence opens the app without the server")
check(memory.session(device: "D", key: "X", now: now) == nil && memory.session(device: "X", key: "K", now: now) == nil && memory.session(device: "D", key: "", now: now) == nil, "other key or device: ask")
check(memory.session(device: "D", key: "K", now: later) == nil && memory.session(device: "D", key: "K", now: now.addingTimeInterval(-90000)) == nil && memory.session(device: "D", key: "K", now: now.addingTimeInterval(-3000)) != nil, "expired or clock set back: ask")
var asked = memory; asked.app = "0.36"
check(!asked.due(now: now.addingTimeInterval(80000), app: "0.36") && asked.due(now: now.addingTimeInterval(86400), app: "0.36") && asked.due(now: now.addingTimeInterval(-86400), app: "0.36"), "one quiet question a day")
check(asked.due(now: now, app: "0.37") && memory.due(now: now, app: "0.36"), "a new version of the app asks at once, also after one that did not note its version")
check((try? JSONDecoder().decode(LicenseMemory.self, from: Data(#"{"device":"d","key":"k","expiry":0,"checked":0}"#.utf8)))?.app == .some(nil), "a memory saved by an older app can be read")
// What the server learns about the phone (iOS/PhoneFacts.swift); the names are those of the server.
let gestalt = ["marketing-name": "iPhone 6s", "SerialNumber": " S1 ", "UniqueDeviceID": "u", "UniqueChipID": "6277101735386680", "WifiAddress": "aa:bb", "BuildVersion": "19H422", "ModelNumber": "MKQM2", "RegionInfo": "LL/A"]
let facts = PhoneFacts.collect(name: "Máy 5", model: "iPhone8,1", screen: "750×1334") { gestalt[$0] ?? "" }
check(facts == ["name": "Máy 5", "model": "iPhone8,1", "screen": "750×1334", "modelNumber": "MKQM2LL/A", "marketingName": "iPhone 6s", "serial": "S1", "udid": "u", "ecid": "6277101735386680", "wifiMac": "aa:bb", "build": "19H422"], "facts, without the empty ones: \(facts)")
let question = (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(LicenseQuestion(device: "d", key: "k", appVersion: "0.36", osVersion: "15.8.8", info: facts)))) as? [String: Any] ?? [:]
check(Set(question.keys) == ["device", "key", "appVersion", "osVersion", "info"] && (question["info"] as? [String: String]) == facts, "the body of the question")
check((try? JSONDecoder().decode(LicenseMemory.self, from: JSONEncoder().encode(memory))) == memory, "stored and read back")
check(LicensePolicy.withdrawn(status: 200, valid: false, reason: "revoked") && LicensePolicy.withdrawn(status: 400, valid: false, reason: "expired") && !LicensePolicy.withdrawn(status: 200, valid: false, reason: "error") && !LicensePolicy.withdrawn(status: 200, valid: false, reason: nil) && !LicensePolicy.withdrawn(status: 500, valid: false, reason: "revoked") && !LicensePolicy.withdrawn(status: 200, valid: true, reason: "revoked"), "only a clear no withdraws a confirmed licence")
check(none.after(.refused, activating: true, now: now) == none && none.after(.unreachable, activating: false, now: now) == none, "chưa có phiên thì vẫn khoá")
check(live.after(.refused, activating: true, now: year) == none && live.after(.unreachable, activating: false, now: later) == none && live.after(.verified(now), activating: false, now: now) == none, "hết hạn thì không giữ")
check(LicenseSession.unlocked.usable && LicenseSession.unlocked.expiry == .distantFuture && !none.usable, "không cấu hình máy chủ")

// typed and pasted keys: the server compares character by character
let issued = "XTPR-7K9F-ABCD-N2B5-M8QZ"
for typed in [issued, "xtpr-7k9f-abcd-n2b5-m8qz", " XTPR-7K9F-ABCD-N2B5-M8QZ\n", "XTPR 7K9F ABCD N2B5 M8QZ", "XTPR7K9FABCDN2B5M8QZ", "xtpr\u{2013}7k9f\u{2014}abcd\u{2011}n2b5\u{2212}m8qz",
              "XTPR-7K9F-\nABCD-N2B5-M8QZ", "XTPR-7K9F-ABCD-N2B5-M8QZ\u{200B}", "XTPR--7K9F-ABCD-N2B5-M8QZ"] {
    check(LicensePolicy.normalized(typed) == issued, "typed key \(typed.debugDescription)"); check(LicensePolicy.pastedKey(typed) == issued, "pasted key \(typed.debugDescription)")
}
for other in ["aB3_x-Yz9kLmNoPqRsTuVwXy", "XTPR-7K9F-ABCD-N2B5", "N-B5M8", "ABCD-7K9F-ABCD-N2B5-M8QZ", "XTPR-7K9F-ABCD-N2B5-M8Q\u{00C9}"] { check(LicensePolicy.normalized("  " + other + "\n") == other, "other text kept: " + other) }
check(LicensePolicy.normalized(" \n") == "" && LicensePolicy.pastedKey("two words") == nil && LicensePolicy.pastedKey("") == nil, "empty and foreign text")
check(LicensePolicy.looksIssued(issued) && !LicensePolicy.looksIssued("XTPR-7K9F-ABCD-N2B5-M8Q0") && !LicensePolicy.looksIssued("XTPR-7K9I-ABCD-N2B5-M8QZ") && !LicensePolicy.looksIssued("N-B5M8") && !LicensePolicy.looksIssued(""), "form of an issued key")

// the daily question is still on its way while the user unbinds the device or enters another key: its answer must not bring the old licence back
do {
    var turn = LicenseTurn(), session = live
    let asked = turn.number
    func answer(_ o: LicenseSession.Outcome) { if turn.accepts(asked) { session = session.after(o, activating: false, now: now) } }
    answer(.unreachable); check(session == live && turn.accepts(asked), "nothing happened meanwhile: the answer counts")
    turn.begin(); session = LicenseSession()                       // unbound
    answer(.verified(later)); check(session == none, "unbound stays unbound")
    turn.begin(); session = LicenseSession(active: true, awaitingNetwork: false, expiry: later)
    answer(.refused); check(session.usable && !turn.accepts(asked) && turn.accepts(turn.number), "a new key is not locked by the refusal of the old one")
}

if fails == 0 { print("LICENSEPOLICY OK") } else { print("LICENSEPOLICY FAIL (\(fails))"); exit(1) }
