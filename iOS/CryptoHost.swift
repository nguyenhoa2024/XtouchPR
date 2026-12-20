import Foundation
#if os(iOS)
import CryptoKit
import CommonCrypto
import CoreFoundation
#endif

@_cdecl("moc_host_cfversion")
func moc_host_cfversion() -> Double {
    #if os(iOS)
    return kCFCoreFoundationVersionNumber
    #else
    return 0
    #endif
}

// op 0 generates a key, 1 seals, 2 opens. Output storage belongs to Lua.
@_cdecl("moc_host_gcm")
func moc_host_gcm(_ op: Int32, _ key: UnsafePointer<UInt8>?, _ k: Int,
                  _ input: UnsafePointer<UInt8>?, _ n: Int, _ iv: UnsafePointer<UInt8>?,
                  _ output: UnsafeMutablePointer<UInt8>?, _ capacity: Int) -> Int32 {
    #if os(iOS)
    guard let output, [16,24,32].contains(k), n >= 0 else { return 1 }
    do {
        let result: Data
        if op == 0 {
            result = SymmetricKey(size: .init(bitCount: k * 8)).withUnsafeBytes { Data($0) }
        } else {
            guard let key, let input else { return 1 }
            let secret = SymmetricKey(data: Data(bytes: key, count: k))
            let bytes = Data(bytes: input, count: n)
            let nonce = try iv.map { try AES.GCM.Nonce(data: Data(bytes: $0, count: 12)) }
            if op == 1 {
                let box = try AES.GCM.seal(bytes, using: secret, nonce: nonce)
                guard let combined = box.combined else { return 1 }
                result = nonce == nil ? combined : Data(combined.dropFirst(12))
            } else if op == 2 {
                let box = try AES.GCM.SealedBox(combined: iv.map { Data(bytes: $0, count: 12) + bytes } ?? bytes)
                result = try AES.GCM.open(box, using: secret)
            } else { return 1 }
        }
        guard result.count == capacity else { return 1 }
        result.copyBytes(to: output, count: capacity)
        return 0
    } catch { return 1 }
    #else
    return 1
    #endif
}

// CBC envelope = IV || ciphertext. Caller authenticates the envelope separately.
@_cdecl("moc_host_cbc")
func moc_host_cbc(_ op: Int32, _ key: UnsafeRawPointer?, _ k: Int,
                  _ input: UnsafeRawPointer?, _ n: Int, _ iv: UnsafeRawPointer?, _ v: Int,
                  _ output: UnsafeMutableRawPointer?, _ capacity: Int, _ written: UnsafeMutablePointer<Int>?) -> Int32 {
    written?.pointee = 0
    #if os(iOS)
    guard let written, let output, let key, [16,24,32].contains(k),
          (0...67108896).contains(n), input != nil || n == 0 else { return 1 }
    let encrypt = op == 1
    let vector: UnsafeRawPointer
    let source: UnsafeRawPointer?
    let count: Int
    if encrypt {
        guard let iv, v == 16, n <= 67108864 else { return 1 }
        vector = iv
        source = input
        count = n
    } else {
        guard op == 2, iv == nil, v == 0, n >= 32, n % 16 == 0, let input else { return 1 }
        vector = input
        source = input.advanced(by: 16)
        count = n - 16
    }
    let limit = encrypt ? (n / 16 + 2) * 16 : count
    guard capacity >= limit else { return 1 }
    var scratch = Data(count: limit)
    let offset = encrypt ? 16 : 0
    var moved = 0
    let status = scratch.withUnsafeMutableBytes { (buf: UnsafeMutableRawBufferPointer) -> CCCryptorStatus in
        guard let base = buf.baseAddress else { return CCCryptorStatus(kCCParamError) }
        if encrypt { base.copyMemory(from: vector, byteCount: 16) }
        return CCCrypt(CCOperation(encrypt ? kCCEncrypt : kCCDecrypt), CCAlgorithm(kCCAlgorithmAES),
                       CCOptions(kCCOptionPKCS7Padding), key, k, vector, source, count,
                       base.advanced(by: offset), limit - offset, &moved)
    }
    guard status == kCCSuccess, moved + offset <= limit else { return 1 }
    scratch.copyBytes(to: output.assumingMemoryBound(to: UInt8.self), count: moved + offset)
    written.pointee = moved + offset
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_p256")
func moc_host_p256(_ op: Int32, _ key: UnsafeRawPointer?, _ k: Int,
                   _ message: UnsafeRawPointer?, _ n: Int, _ signature: UnsafeRawPointer?, _ s: Int,
                   _ output: UnsafeMutablePointer<UInt8>?, _ capacity: Int) -> Int32 {
    #if os(iOS)
    guard let key, let output, (0...67108864).contains(n), message != nil || n == 0 else { return 1 }
    do {
        let data = message.map { Data(bytes: $0, count: n) } ?? Data()
        if op == 1 {
            guard k == 32, signature == nil, s == 0, capacity >= 64 else { return 1 }
            let signer = try P256.Signing.PrivateKey(rawRepresentation: Data(bytes: key, count: k))
            let raw = try signer.signature(for: data).rawRepresentation
            guard raw.count == 64 else { return 1 }
            raw.copyBytes(to: output, count: 64)
        } else {
            guard op == 2, k == 65, let signature, s == 64, capacity >= 1 else { return 1 }
            let verifier = try P256.Signing.PublicKey(x963Representation: Data(bytes: key, count: k))
            let sig = try P256.Signing.ECDSASignature(rawRepresentation: Data(bytes: signature, count: s))
            output.pointee = verifier.isValidSignature(sig, for: data) ? 1 : 0
        }
        return 0
    } catch { return 1 }
    #else
    return 1
    #endif
}
