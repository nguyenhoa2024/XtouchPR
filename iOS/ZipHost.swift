// ⚠️ ĐÃ THAY THẾ (V7, 2026-12-20): backend ZIP chính thức là iOS/ZipBackend.c (minizip-ng 4.0.7,
//    AES-256 + mật khẩu). File này BỊ LOẠI khỏi build trong project.yml (excludes: ZipHost.swift)
//    để tránh trùng ký hiệu moc_host_zip_*. Giữ lại để tham khảo; KHÔNG biên dịch. Nó cũng thiếu
//    moc_host_zip_open2 mà engine hiện gọi, nên không còn dùng được làm backend.
//
// ZipHost.swift — host THẬT cho zip.* của engine (hợp đồng C trong AutoBridge.c).
// Nhánh canImport(ZIPFoundation): dùng ZIPFoundation (deflate) — chỉ biên dịch khi có package (macOS+Xcode).
// Nhánh #else: stub trả lỗi để engine luôn link; KHÔNG giả PASS.
// LƯU Ý: toàn bộ logic AN TOÀN (chống zip-slip, ngân sách, ghi file khi extract) nằm Ở ENGINE C.
//        Host CHỈ là codec/container. SOURCE IMPLEMENTED — NATIVE BUILD PENDING (chưa compile trên Linux).
//
// Hợp đồng (mọi hàm trả 0 = OK, != 0 = lỗi):
//   moc_host_zip_open(path, flags, &handle)        flags bitmask: CREATE=1 EXCL=2 TRUNCATE=4 RDONLY=8
//   moc_host_zip_count(h, &n)
//   moc_host_zip_entry_name(h, idx, out, cap)      idx 0-based
//   moc_host_zip_entry_size(h, idx, &size)
//   moc_host_zip_read(h, idx, &buf, &len)          buf = malloc (engine free())
//   moc_host_zip_add(h, name, data, len)
//   moc_host_zip_close(h, discard)

import Foundation

private let MOC_ZIP_CREATE: Int32   = 1
private let MOC_ZIP_EXCL: Int32     = 2
private let MOC_ZIP_TRUNCATE: Int32 = 4
private let MOC_ZIP_RDONLY: Int32   = 8

#if canImport(ZIPFoundation)
import ZIPFoundation
#if canImport(Darwin)
import Darwin
#endif

private final class ZipBox {
    let archive: Archive
    var entries: [ZIPFoundation.Entry]
    init(archive: Archive) { self.archive = archive; self.entries = Array(archive) }
    func refresh() { entries = Array(archive) }
}

// Cấp phát buffer bằng malloc để engine free() đúng hợp đồng C.
private func cmalloc(_ bytes: [UInt8]) -> UnsafeMutablePointer<UInt8>? {
    let n = bytes.count
    guard let p = malloc(n == 0 ? 1 : n)?.assumingMemoryBound(to: UInt8.self) else { return nil }
    bytes.withUnsafeBytes { raw in
        if let base = raw.baseAddress, n > 0 { memcpy(p, base, n) }
    }
    return p
}

@_cdecl("moc_host_zip_open")
public func moc_host_zip_open(_ path: UnsafePointer<CChar>?, _ flags: Int32,
                              _ out: UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> Int32 {
    guard let path, let name = String(validatingUTF8: path), !name.isEmpty, let out else { return 1 }
    let url = URL(fileURLWithPath: name)
    let create = (flags & MOC_ZIP_CREATE) != 0
    let exists = FileManager.default.fileExists(atPath: url.path)
    let truncate = (flags & MOC_ZIP_TRUNCATE) != 0
    guard !(create && (flags & MOC_ZIP_RDONLY) != 0),
          !(exists && create && (flags & MOC_ZIP_EXCL) != 0) else { return 1 }
    // unlink cannot recursively delete a directory, even if the path changes.
    if create && exists && truncate {
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
              unlink(url.path) == 0 else { return 1 }
    }
    let mode: Archive.AccessMode = create ? .create : .read
    guard let archive = try? Archive(url: url, accessMode: mode) else { return 1 }
    let box = ZipBox(archive: archive)
    out.pointee = Unmanaged.passRetained(box).toOpaque()
    return 0
}

@_cdecl("moc_host_zip_count")
public func moc_host_zip_count(_ h: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<Int32>?) -> Int32 {
    guard let h = h, let out = out else { return 1 }
    let box = Unmanaged<ZipBox>.fromOpaque(h).takeUnretainedValue()
    box.refresh()
    guard let count = Int32(exactly: box.entries.count) else { return 1 }
    out.pointee = count
    return 0
}

@_cdecl("moc_host_zip_entry_name")
public func moc_host_zip_entry_name(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                                    _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    guard let h = h, let out = out else { return 1 }
    let box = Unmanaged<ZipBox>.fromOpaque(h).takeUnretainedValue()
    guard idx >= 0, Int(idx) < box.entries.count else { return 1 }
    let name = box.entries[Int(idx)].path
    guard !name.utf8.contains(0) else { return 1 }
    let bytes = Array(name.utf8)
    guard bytes.count + 1 <= cap else { return 1 }
    bytes.withUnsafeBufferPointer { b in
        for i in 0..<bytes.count { out[i] = CChar(bitPattern: b[i]) }
    }
    out[bytes.count] = 0
    return 0
}

@_cdecl("moc_host_zip_entry_size")
public func moc_host_zip_entry_size(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                                    _ out: UnsafeMutablePointer<Int>?) -> Int32 {
    guard let h = h, let out = out else { return 1 }
    let box = Unmanaged<ZipBox>.fromOpaque(h).takeUnretainedValue()
    guard idx >= 0, Int(idx) < box.entries.count else { return 1 }
    guard let size = Int(exactly: box.entries[Int(idx)].uncompressedSize) else { return 1 }
    out.pointee = size
    return 0
}

@_cdecl("moc_host_zip_read")
public func moc_host_zip_read(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                              _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                              _ outlen: UnsafeMutablePointer<Int>?) -> Int32 {
    guard let h = h, let out = out, let outlen = outlen else { return 1 }
    let box = Unmanaged<ZipBox>.fromOpaque(h).takeUnretainedValue()
    guard idx >= 0, Int(idx) < box.entries.count else { return 1 }
    var acc = [UInt8]()
    let entry = box.entries[Int(idx)]
    guard let size = Int(exactly: entry.uncompressedSize), size <= 64 * 1024 * 1024 else { return 1 }
    acc.reserveCapacity(size)
    do {
        let checksum = try box.archive.extract(entry) { chunk in
            guard chunk.count <= size - acc.count else { throw CocoaError(.fileReadTooLarge) }
            acc.append(contentsOf: chunk)
        }
        guard acc.count == size, checksum == entry.checksum else { return 1 }
    } catch { return 1 }
    guard let p = cmalloc(acc) else { return 1 }
    out.pointee = p
    outlen.pointee = acc.count
    return 0
}

@_cdecl("moc_host_zip_add")
public func moc_host_zip_add(_ h: UnsafeMutableRawPointer?, _ name: UnsafePointer<CChar>?,
                             _ data: UnsafePointer<UInt8>?, _ len: Int) -> Int32 {
    guard let h = h, let name = name else { return 1 }
    let box = Unmanaged<ZipBox>.fromOpaque(h).takeUnretainedValue()
    let path = String(cString: name)
    guard len >= 0, len == 0 || data != nil else { return 1 }
    let bytes = data.map { Data(bytes: $0, count: len) } ?? Data()
    do {
        try box.archive.addEntry(with: path, type: .file,
                                 uncompressedSize: Int64(len),
                                 provider: { (position: Int64, size: Int) -> Data in
            guard let start = Int(exactly: position), start >= 0, start <= bytes.count, size >= 0 else { throw CocoaError(.fileReadCorruptFile) }
            let end = start + min(size, bytes.count - start)
            return start < end ? bytes.subdata(in: start..<end) : Data()
        })
        box.refresh()
    } catch { return 1 }
    return 0
}

@_cdecl("moc_host_zip_close")
public func moc_host_zip_close(_ h: UnsafeMutableRawPointer?, _ discard: Int32) -> Int32 {
    guard let h = h else { return 1 }
    // ZIPFoundation ghi dần khi addEntry; release để giải phóng (discard chỉ mang tính tương thích hợp đồng).
    Unmanaged<ZipBox>.fromOpaque(h).release()
    return 0
}

#else   // ===== Không có ZIPFoundation (ví dụ môi trường Linux/swiftparse) — stub trả lỗi =====

@_cdecl("moc_host_zip_open")
public func moc_host_zip_open(_ path: UnsafePointer<CChar>?, _ flags: Int32,
                              _ out: UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> Int32 { return 1 }
@_cdecl("moc_host_zip_count")
public func moc_host_zip_count(_ h: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<Int32>?) -> Int32 { return 1 }
@_cdecl("moc_host_zip_entry_name")
public func moc_host_zip_entry_name(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                                    _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 { return 1 }
@_cdecl("moc_host_zip_entry_size")
public func moc_host_zip_entry_size(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                                    _ out: UnsafeMutablePointer<Int>?) -> Int32 { return 1 }
@_cdecl("moc_host_zip_read")
public func moc_host_zip_read(_ h: UnsafeMutableRawPointer?, _ idx: Int32,
                              _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                              _ outlen: UnsafeMutablePointer<Int>?) -> Int32 { return 1 }
@_cdecl("moc_host_zip_add")
public func moc_host_zip_add(_ h: UnsafeMutableRawPointer?, _ name: UnsafePointer<CChar>?,
                             _ data: UnsafePointer<UInt8>?, _ len: Int) -> Int32 { return 1 }
@_cdecl("moc_host_zip_close")
public func moc_host_zip_close(_ h: UnsafeMutableRawPointer?, _ discard: Int32) -> Int32 { return 1 }

#endif
