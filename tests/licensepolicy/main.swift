// tests/licensepolicy — LicensePolicy (iOS/LicensePolicy.swift) chạy THẬT trên Linux:
// typed keys, masks, what is stored after unbinding, the facts of the phone. The licence itself: tests/licenselease.
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }
func body(_ s: String) -> Data { Data(s.utf8) }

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

// What the server learns about the phone (iOS/PhoneFacts.swift); the names are those of the server.
let gestalt = ["marketing-name": "iPhone 6s", "SerialNumber": " S1 ", "UniqueDeviceID": "u", "UniqueChipID": "6277101735386680", "WifiAddress": "aa:bb", "BuildVersion": "19H422", "ModelNumber": "MKQM2", "RegionInfo": "LL/A"]
let facts = PhoneFacts.collect(name: "Máy 5", model: "iPhone8,1", screen: "750×1334") { gestalt[$0] ?? "" }
check(facts == ["name": "Máy 5", "model": "iPhone8,1", "screen": "750×1334", "modelNumber": "MKQM2LL/A", "marketingName": "iPhone 6s", "serial": "S1", "udid": "u", "ecid": "6277101735386680", "wifiMac": "aa:bb", "build": "19H422"], "facts, without the empty ones: \(facts)")
check(PhoneFacts.sent == ["name", "model", "marketingName", "modelNumber", "build", "serial", "udid", "screen"], "what leaves the phone")

// typed and pasted keys: the server compares character by character
let issued = "XTPR-7K9F-ABCD-N2B5-M8QZ"
for typed in [issued, "xtpr-7k9f-abcd-n2b5-m8qz", " XTPR-7K9F-ABCD-N2B5-M8QZ\n", "XTPR 7K9F ABCD N2B5 M8QZ", "XTPR7K9FABCDN2B5M8QZ", "xtpr\u{2013}7k9f\u{2014}abcd\u{2011}n2b5\u{2212}m8qz",
              "XTPR-7K9F-\nABCD-N2B5-M8QZ", "XTPR-7K9F-ABCD-N2B5-M8QZ\u{200B}", "XTPR--7K9F-ABCD-N2B5-M8QZ"] {
    check(LicensePolicy.normalized(typed) == issued, "typed key \(typed.debugDescription)"); check(LicensePolicy.pastedKey(typed) == issued, "pasted key \(typed.debugDescription)")
}
for other in ["aB3_x-Yz9kLmNoPqRsTuVwXy", "XTPR-7K9F-ABCD-N2B5", "N-B5M8", "ABCD-7K9F-ABCD-N2B5-M8QZ", "XTPR-7K9F-ABCD-N2B5-M8Q\u{00C9}"] { check(LicensePolicy.normalized("  " + other + "\n") == other, "other text kept: " + other) }
check(LicensePolicy.normalized(" \n") == "" && LicensePolicy.pastedKey("two words") == nil && LicensePolicy.pastedKey("") == nil, "empty and foreign text")
check(LicensePolicy.looksIssued(issued) && !LicensePolicy.looksIssued("XTPR-7K9F-ABCD-N2B5-M8Q0") && !LicensePolicy.looksIssued("XTPR-7K9I-ABCD-N2B5-M8QZ") && !LicensePolicy.looksIssued("N-B5M8") && !LicensePolicy.looksIssued(""), "form of an issued key")

if fails == 0 { print("LICENSEPOLICY OK") } else { print("LICENSEPOLICY FAIL (\(fails))"); exit(1) }
