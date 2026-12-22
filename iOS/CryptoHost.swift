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
/// string.aes128_encrypt/decrypt — AES-128 ECB + PKCS7 (CommonCrypto). key16: đúng 16 byte (C đã đệm/cắt).
/// out phải >= n + 16 (mã hoá). Chế độ ECB khớp bản gốc: CHƯA XÁC MINH.
@_cdecl("moc_host_aes128_ecb")
func moc_host_aes128_ecb(_ encrypt: Int32, _ key16: UnsafePointer<UInt8>?, _ input: UnsafePointer<UInt8>?, _ n: Int,
                         _ output: UnsafeMutablePointer<UInt8>?, _ capacity: Int,
                         _ written: UnsafeMutablePointer<Int>?) -> Int32 {
    #if os(iOS)
    guard let key16, let output, let written, n >= 0, n <= 67_108_864, input != nil || n == 0 else { return 1 }
    if encrypt == 0 && (n == 0 || n % 16 != 0) { return 1 }
    guard capacity >= n + 16 else { return 1 }
    var moved = 0
    let empty: [UInt8] = [0]
    let status = empty.withUnsafeBufferPointer { e -> CCCryptorStatus in
        CCCrypt(CCOperation(encrypt != 0 ? kCCEncrypt : kCCDecrypt), CCAlgorithm(kCCAlgorithmAES),
                CCOptions(kCCOptionPKCS7Padding | kCCOptionECBMode), key16, kCCKeySizeAES128, nil,
                input.map(UnsafeRawPointer.init) ?? UnsafeRawPointer(e.baseAddress!), n, output, capacity, &moved)
    }
    guard status == kCCSuccess, moved <= capacity else { return 1 }
    written.pointee = moved
    return 0
    #else
    return 1
    #endif
}

/// openssl.cipher (Lua/extlibs/extlibs.c) — khối AES thô: ECB, không đệm, khoá 16/24/32 byte, n chia hết cho 16.
/// out >= n byte; input và output được phép trùng nhau. 0 = xong.
@_cdecl("moc_host_aes_ecb")
func moc_host_aes_ecb(_ encrypt: Int32, _ key: UnsafePointer<UInt8>?, _ keyLen: Int, _ input: UnsafePointer<UInt8>?, _ n: Int,
                      _ output: UnsafeMutablePointer<UInt8>?) -> Int32 {
    #if os(iOS)
    guard let key, let input, let output, keyLen == 16 || keyLen == 24 || keyLen == 32, n > 0, n % 16 == 0 else { return 1 }     // gọi theo từng khối: không cấp phát
    var moved = 0
    let status = CCCrypt(CCOperation(encrypt != 0 ? kCCEncrypt : kCCDecrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionECBMode),
                         key, keyLen, nil, input, n, output, n, &moved)
    return status == kCCSuccess && moved == n ? 0 : 1
    #else
    return 1
    #endif
}

/// string.from_gbk — giải mã GBK/GB18030 -> UTF-8 (CoreFoundation). *out cấp bằng malloc (C giải phóng).
@_cdecl("moc_host_from_gbk")
func moc_host_from_gbk(_ input: UnsafePointer<UInt8>?, _ n: Int,
                       _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                       _ outLen: UnsafeMutablePointer<Int>?) -> Int32 {
    #if os(iOS)
    guard let out, let outLen, n >= 0 else { return 1 }
    let data = input.map { Data(bytes: $0, count: n) } ?? Data()
    let cf = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue))
    guard let text = String(data: data, encoding: String.Encoding(rawValue: cf)) else { return 1 }
    let bytes = Array(text.utf8)
    guard let buffer = malloc(bytes.count + 1)?.assumingMemoryBound(to: CChar.self) else { return 1 }
    bytes.withUnsafeBufferPointer { src in
        if let base = src.baseAddress { memcpy(buffer, base, bytes.count) }
    }
    buffer[bytes.count] = 0
    out.pointee = buffer
    outLen.pointee = bytes.count
    return 0
    #else
    return 1
    #endif
}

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
