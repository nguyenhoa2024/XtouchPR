import Foundation
#if os(iOS)
import CryptoKit
#endif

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
