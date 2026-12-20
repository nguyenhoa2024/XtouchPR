import Foundation
import CryptoKit

struct LicenseReply: Decodable {
    let valid: Bool
    let expires: Double?
    let reason, expiresAt, signature, kid, issuedAt, licenseId: String?
    let perpetual: Bool?
}

enum LicenseVerifier {
    typealias Keys = [String: Curve25519.Signing.PublicKey]

    static func expiry(_ reply: LicenseReply, device: String, keys: Keys, now: Double) -> Double? {
        guard reply.valid, let until = reply.expires, until > now,
              reply.reason == nil || reply.reason == "ok" else { return nil }
        if reply.signature == nil && reply.kid == nil { return until }
        guard let signature = reply.signature, let kid = reply.kid, !kid.isEmpty else { return nil }
        guard let key = keys[kid] else { return until }
        guard let bytes = Data(base64Encoded: signature), bytes.count == 64,
              let payload = canonical(reply, device: device),
              key.isValidSignature(bytes, for: payload) else { return nil }
        // Mirror withLegacy in apiV1.ts. Only expiresAt is covered by the signature.
        guard let timestamp = reply.expiresAt else {
            return until == 4_859_740_800 ? until : nil // 2124-01-01 UTC
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = formatter.date(from: timestamp) ?? ISO8601DateFormatter().date(from: timestamp)
        guard let date, date.timeIntervalSince1970.rounded(.down) == until else { return nil }
        return until
    }

    static func canonical(_ reply: LicenseReply, device: String) -> Data? {
        guard let issued = reply.issuedAt, let id = reply.licenseId else { return nil }
        let hash = SHA256.hash(data: Data(device.utf8)).map { String(format: "%02x", $0) }.joined()
        let fields: [String: Any] = [
            "deviceHash": hash, "expiresAt": reply.expiresAt.map { $0 as Any } ?? NSNull(),
            "issuedAt": issued, "licenseId": id, "valid": reply.valid
        ]
        return try? JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    static func message(for reason: String?) -> String {
        switch reason {
        case "invalid", "not_found": return "Mã giấy phép không hợp lệ."
        case "expired": return "Giấy phép đã hết hạn."
        case "revoked": return "Giấy phép đã bị thu hồi."
        case "locked": return "Giấy phép đã bị khóa."
        case "device_limit": return "Đã đạt giới hạn thiết bị."
        case "device_unknown": return "Thiết bị chưa được kích hoạt."
        case "error": return "Không thể xác minh với máy chủ."
        default: return "Mã không hợp lệ, hết hạn, bị thu hồi hoặc đã gắn với thiết bị khác."
        }
    }
}

actor LicenseKeys {
    static let shared = LicenseKeys()
    private var cache: [URL: LicenseVerifier.Keys] = [:]
    private struct Directory: Decodable {
        struct Entry: Decodable {
            let kid, publicKey: String
            let active: Bool
        }
        let keys: [Entry]
    }

    func lookup(_ kid: String, base: URL) async -> LicenseVerifier.Keys {
        let known = cache[base] ?? [:]
        guard known[kid] == nil, base.scheme == "https" else { return known }
        let url = base.appendingPathComponent("keys")
        if let (data, response) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 12)),
           response.url == url, (response as? HTTPURLResponse)?.statusCode == 200,
           let directory = try? JSONDecoder().decode(Directory.self, from: data) {
            for entry in directory.keys where entry.active {
                if let key = Self.parse(entry.publicKey) {
                    cache[base, default: [:]][entry.kid] = key
                }
            }
        }
        return cache[base] ?? [:]
    }

    static func parse(_ pem: String) -> Curve25519.Signing.PublicKey? {
        let lines = pem.split(whereSeparator: { $0.isNewline })
        // RFC 8410 Ed25519 SubjectPublicKeyInfo with a 32-byte key.
        let header: [UInt8] = [0x30,0x2a,0x30,0x05,0x06,0x03,0x2b,0x65,0x70,0x03,0x21,0x00]
        guard lines.first == "-----BEGIN PUBLIC KEY-----", lines.last == "-----END PUBLIC KEY-----",
              let der = Data(base64Encoded: lines.dropFirst().dropLast().joined()),
              der.count == header.count + 32, der.starts(with: header) else { return nil }
        return try? Curve25519.Signing.PublicKey(rawRepresentation: der.suffix(32))
    }
}
