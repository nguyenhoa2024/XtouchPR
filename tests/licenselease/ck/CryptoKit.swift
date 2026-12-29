// Stand-in for CryptoKit on Linux with the same names and formats; the cryptography is OpenSSL's. Only what iOS/LicenseLease.swift uses.
import CKShim
import Foundation
public struct CKError: Error {}
public struct SHA256Digest: Sequence { let bytes: [UInt8]; public func makeIterator() -> IndexingIterator<[UInt8]> { bytes.makeIterator() } }
public enum SHA256 { public static func hash(data: Data) -> SHA256Digest { var o = [UInt8](repeating: 0, count: 32); let d = [UInt8](data); ck_sha256(d, d.count, &o); return .init(bytes: o) } }
public enum Curve25519 { public enum Signing {
    public struct PublicKey {
        public let rawRepresentation: Data
        public init(rawRepresentation: Data) throws { guard rawRepresentation.count == 32 else { throw CKError() }; self.rawRepresentation = Data(rawRepresentation) }
        public func isValidSignature(_ s: Data, for d: Data) -> Bool { let b = [UInt8](d); return s.count == 64 && ck_ed_verify([UInt8](rawRepresentation), [UInt8](s), b, b.count) == 1 }
    }
    public struct PrivateKey {
        let raw: [UInt8]
        public init() { raw = (0 ..< 32).map { _ in .random(in: .min ... .max) } }
        public var publicKey: PublicKey { var p = [UInt8](repeating: 0, count: 32); _ = ck_ed_public(raw, &p); return try! PublicKey(rawRepresentation: Data(p)) }
        public func signature(for d: Data) throws -> Data { let b = [UInt8](d); var s = [UInt8](repeating: 0, count: 64); guard ck_ed_sign(raw, b, b.count, &s) == 1 else { throw CKError() }; return Data(s) }
    }
} }
public enum P256 { public enum Signing {
    public struct PublicKey { public let x963Representation: Data }
    public struct ECDSASignature { public let rawRepresentation: Data }
    public struct PrivateKey {
        public let rawRepresentation: Data
        public init() { var k = [UInt8](repeating: 0, count: 32); _ = ck_ec_new(&k); rawRepresentation = Data(k) }
        public init(rawRepresentation: Data) throws { var p = [UInt8](repeating: 0, count: 65); guard rawRepresentation.count == 32, ck_ec_public([UInt8](rawRepresentation), &p) == 1 else { throw CKError() }; self.rawRepresentation = rawRepresentation }
        public var publicKey: PublicKey { var p = [UInt8](repeating: 0, count: 65); _ = ck_ec_public([UInt8](rawRepresentation), &p); return .init(x963Representation: Data(p)) }
        public func signature(for d: Data) throws -> ECDSASignature { let b = [UInt8](d); var s = [UInt8](repeating: 0, count: 64); guard ck_ec_sign([UInt8](rawRepresentation), b, b.count, &s) == 1 else { throw CKError() }; return .init(rawRepresentation: Data(s)) }
    }
} }
