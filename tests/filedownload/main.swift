// tests/filedownload — FileDownload (iOS/FileDownload.swift): phần Foundation thuần (URL hợp lệ, tên an toàn,
// đích không ghi đè) chạy THẬT trên Linux. Phần mạng (URLSession.bytes) chỉ có trên Darwin — CHƯA test iPhone.
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }

check(FileDownload.validURL("https://example.com/a.lua") != nil, "https hợp lệ")
check(FileDownload.validURL("  http://example.com/x  ") != nil, "http + khoảng trắng")
check(FileDownload.validURL("ftp://example.com/x") == nil, "ftp bị từ chối")
check(FileDownload.validURL("file:///etc/passwd") == nil, "file:// bị từ chối")
check(FileDownload.validURL("https:///nohost") == nil, "thiếu host")
check(FileDownload.validURL("không phải url") == nil, "chuỗi rác")

let u = URL(string: "https://example.com/dir/script.lua")!
check(FileDownload.safeName(suggested: nil, url: u) == "script.lua", "tên từ URL")
check(FileDownload.safeName(suggested: "a/b.txt", url: u) == "a_b.txt", "'/' -> '_'")
check(FileDownload.safeName(suggested: "..", url: u) == "download", "..")
check(FileDownload.safeName(suggested: ".hidden", url: u) == "hidden", "không tạo tệp ẩn")
check(FileDownload.safeName(suggested: "a\u{0}b\nc", url: u) == "a_b_c", "ký tự điều khiển")
check(FileDownload.safeName(suggested: "", url: URL(string: "https://example.com/")!) == "download", "rỗng")
check(FileDownload.safeName(suggested: String(repeating: "ồ", count: 150), url: u).utf8.count <= 200, "<= 200 byte")
check(FileDownload.safeName(suggested: "Báo cáo.pdf", url: u) == "Báo cáo.pdf", "Unicode giữ nguyên")

let dir = URL(fileURLWithPath: "/d")
var taken: Set<String> = ["/d/a.zip", "/d/a 2.zip", "/d/noext"]
check(FileDownload.uniqueURL(in: dir, name: "b.zip", exists: { taken.contains($0) }).path == "/d/b.zip", "chưa có")
check(FileDownload.uniqueURL(in: dir, name: "a.zip", exists: { taken.contains($0) }).path == "/d/a 3.zip", "a 3.zip")
check(FileDownload.uniqueURL(in: dir, name: "noext", exists: { taken.contains($0) }).path == "/d/noext 2", "không đuôi")
taken.removeAll()

// copyBounded: chép đủ, vượt trần -> lỗi + không để lại tệp tạm/đích, không ghi đè
let work = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("fdl-\(getpid())")
let fm = FileManager.default
try? fm.removeItem(at: work)
try! fm.createDirectory(at: work.appendingPathComponent("dst"), withIntermediateDirectories: true)
let src = work.appendingPathComponent("src.bin")
let payload = Data((0..<(3 << 20)).map { UInt8($0 & 0xFF) })          // 3 MiB, nhiều khối 1 MiB
try! payload.write(to: src)
let dstDir = work.appendingPathComponent("dst")
let okTarget = dstDir.appendingPathComponent("a.bin")
do { try FileDownload.copyBounded(from: src, to: okTarget, limit: 4 << 20) } catch { check(false, "chép đủ: \(error)") }
check((try? Data(contentsOf: okTarget)) == payload, "nội dung chép khớp")
var threw = false
do { try FileDownload.copyBounded(from: src, to: dstDir.appendingPathComponent("b.bin"), limit: (3 << 20) - 1) } catch { threw = true }
check(threw, "vượt trần 1 byte -> lỗi")
check(!fm.fileExists(atPath: dstDir.appendingPathComponent("b.bin").path), "không tạo đích khi vượt trần")
threw = false
do { try FileDownload.copyBounded(from: src, to: okTarget, limit: 4 << 20) } catch { threw = true }
check(threw, "đích đã có -> lỗi (không ghi đè)")
check((try? Data(contentsOf: okTarget)) == payload, "đích cũ giữ nguyên")
let leftovers = ((try? fm.contentsOfDirectory(atPath: dstDir.path)) ?? []).filter { $0.hasPrefix(".import-") }
check(leftovers.isEmpty, "không còn tệp tạm: \(leftovers)")
threw = false
do { try FileDownload.copyBounded(from: work.appendingPathComponent("không-có"), to: dstDir.appendingPathComponent("c"), limit: 10) } catch { threw = true }
check(threw, "nguồn không tồn tại -> lỗi")
try? fm.removeItem(at: work)
// R39: tệp ẩn = byte "." đầu (kể cả "." + dấu kết hợp là MỘT Character)
check(FileDownload.safeName(suggested: ".\u{0301}x", url: URL(string: "https://h/a")!) == "\u{0301}x", "R39: bỏ '.' đầu theo byte")
check(FileDownload.safeName(suggested: "..\u{0301}", url: URL(string: "https://h/a")!) == "\u{0301}", "R39: bỏ mọi '.' đầu")

if fails == 0 { print("FILEDOWNLOAD OK") } else { print("FILEDOWNLOAD FAIL (\(fails))"); exit(1) }
