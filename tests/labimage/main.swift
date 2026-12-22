// tests/labimage — phần thuần của iOS/LabImage.swift chạy THẬT trên Linux: trần ảnh, phép xoay một phần tư vòng, bản tệp tạm. Giải mã/vẽ thật cần ImageIO (chỉ trên máy Apple).
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL [\(line)]: \(what)") } }
func why(_ body: () throws -> Void) -> ImageBudget.Failure? { do { try body(); return nil } catch { return error as? ImageBudget.Failure } }
check(why { try ImageBudget.check(bytes: ImageBudget.maxBytes) } == nil && why { try ImageBudget.check(bytes: ImageBudget.maxBytes + 1) } == .heavy(128), "trần dung lượng")
check(why { try ImageBudget.check(width: 12_032, height: 9_024, type: "public.jpeg") } == nil && why { try ImageBudget.check(width: 16_320, height: 12_240, type: "public.heic") } == nil, "ảnh điện thoại 108 MP / 200 MP")
check(why { try ImageBudget.check(width: 10_000, height: 10_000, type: "public.png") } == nil && why { try ImageBudget.check(width: 10_001, height: 10_000, type: "public.png") } == .large(10_001, 10_000) && why { try ImageBudget.check(width: 12_032, height: 9_024, type: nil) } == .large(12_032, 9_024), "dạng phải giải mã đủ điểm")
check(why { try ImageBudget.check(width: Int.max, height: 2, type: nil) } == .large(.max, 2) && why { try ImageBudget.check(width: 0, height: 5, type: nil) } == .unreadable, "kích thước vô lý trong tệp")

// xoay: đối chiếu với định nghĩa trên lưới điểm ảnh (hàng 0 ở TRÊN)
for (w, h) in [(3, 2), (1, 5), (4, 4)] {
    for clockwise in [true, false] {
        let t = QuarterTurn(clockwise: clockwise, width: w, height: h)
        check(t.width == h && t.height == w, "đổi chiều")
        for row in 0 ..< h { for col in 0 ..< w {
            let (x, y) = t.map(Double(col) + 0.5, Double(h - row) - 0.5)                    // tâm điểm ảnh, gốc dưới-trái
            let r = Double(w) - y - 0.5, c = x - 0.5
            check((r, c) == (clockwise ? (Double(col), Double(h - 1 - row)) : (Double(w - 1 - col), Double(row))), "\(w)x\(h) \(clockwise) (\(row),\(col)) -> (\(r),\(c))")
        } }
        let back = QuarterTurn(clockwise: !clockwise, width: h, height: w), p = t.map(0.25, 1.75), q = back.map(p.0, p.1)
        check(q == (0.25, 1.75), "xoay đi xoay lại về chỗ cũ")
    }
}

let fm = FileManager.default, dir = fm.temporaryDirectory.appendingPathComponent("labimage-\(getpid())"); try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
let src = dir.appendingPathComponent("ảnh.png"); try! Data("nội dung".utf8).write(to: src)
var held: PhotoScratch? = try! PhotoScratch(copying: src); let temp = held!.url, bytes = try! held!.mapped()
check(temp.pathExtension == "png" && temp.path != src.path && fm.fileExists(atPath: temp.path), "bản tạm riêng, giữ đuôi")
try! Data().write(to: src); held = nil
check(!fm.fileExists(atPath: temp.path) && String(decoding: bytes, as: UTF8.self) == "nội dung", "tự xoá khi hết dùng; dữ liệu đã ánh xạ vẫn đọc được, tệp gốc bị cắt không ảnh hưởng")
try! fm.createSymbolicLink(at: dir.appendingPathComponent("l.png"), withDestinationURL: src)
check(why { _ = try PhotoScratch(copying: dir) } == .unreadable && why { _ = try PhotoScratch(copying: dir.appendingPathComponent("l.png")) } == .unreadable && (try? PhotoScratch(copying: dir.appendingPathComponent("không"))) == nil, "chỉ nhận tệp thường")
let f = fopen(dir.appendingPathComponent("lớn.png").path, "w")!; fseek(f, ImageBudget.maxBytes, SEEK_SET); fputc(0, f); fclose(f)
check(why { _ = try PhotoScratch(copying: dir.appendingPathComponent("lớn.png")) } == .heavy(128), "tệp quá lớn bị từ chối trước khi chép")
try? fm.removeItem(at: dir)
if fails == 0 { print("LABIMAGE OK") } else { print("LABIMAGE FAIL (\(fails))"); exit(1) }
