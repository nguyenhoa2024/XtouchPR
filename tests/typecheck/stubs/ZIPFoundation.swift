// SDK GIẢ (chỉ chữ ký) — phần ZIPFoundation mà XtouchPR dùng.
import Foundation
public final class Archive: Sequence {
    public enum AccessMode { case create, read, update }
    public init(url: URL, accessMode: AccessMode) throws {}
    public struct Iterator: IteratorProtocol { public mutating func next() -> Entry? { nil } }
    public func makeIterator() -> Iterator { Iterator() }
    public subscript(_ path: String) -> Entry? { nil }
    public func addEntry(with: String, fileURL: URL, compressionMethod: CompressionMethod = .none, bufferSize: Int = 16384, progress: Progress? = nil) throws {}
    public func addEntry(with: String, relativeTo: URL, compressionMethod: CompressionMethod = .none, bufferSize: Int = 16384, progress: Progress? = nil) throws {}
    public func addEntry(with: String, type: Entry.EntryType, uncompressedSize: Int64, modificationDate: Date = Date(), permissions: UInt16? = nil, compressionMethod: CompressionMethod = .none, bufferSize: Int = 16384, progress: Progress? = nil, provider: (Int64, Int) throws -> Data) throws {}
    @discardableResult public func extract(_ e: Entry, to: URL, bufferSize: Int = 16384, skipCRC32: Bool = false, progress: Progress? = nil) throws -> UInt32 { 0 }
    @discardableResult public func extract(_ e: Entry, bufferSize: Int = 16384, skipCRC32: Bool = false, progress: Progress? = nil, consumer: (Data) throws -> Void) throws -> UInt32 { 0 }
}
public enum CompressionMethod { case none, deflate }
public struct Entry { public enum EntryType { case file, directory, symlink }; public var path: String { "" }; public var type: EntryType { .file }; public var uncompressedSize: UInt64 { 0 }; public var compressedSize: UInt64 { 0 }; public var checksum: UInt32 { 0 }; public var fileAttributes: [FileAttributeKey: Any] { [:] } }
