#if os(iOS)
import Foundation
import Security

enum WebTLS {
    enum ImportError: LocalizedError {
        case missing, invalid

        var errorDescription: String? {
            switch self {
            case .missing:
                return tr("Chưa có chứng chỉ TLS hoặc không đọc được Documents/webcontrol.p12.")
            case .invalid:
                return tr("Không nạp được chứng chỉ TLS. Kiểm tra mật khẩu, chứng chỉ và khoá riêng trong webcontrol.p12.")
            }
        }
    }

    private static func checked<T>(_ value: Any, as type: T.Type) -> T? { value as? T }

    static func loadIdentity(password: String) throws -> SecIdentity {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first,
              let data = try? Data(contentsOf: documents.appendingPathComponent("webcontrol.p12")) else {
            throw ImportError.missing
        }
        let options = [kSecImportExportPassphrase as String: password]
        var items: CFArray?
        guard SecPKCS12Import(data as CFData, options as CFDictionary, &items) == errSecSuccess,
              let records = items as? [[String: Any]], records.count == 1,
              let value = records.first?[kSecImportItemIdentity as String],
              CFGetTypeID(value as CFTypeRef) == SecIdentityGetTypeID(),
              let identity = checked(value, as: SecIdentity.self) else {
            throw ImportError.invalid
        }
        return identity
    }

    static func localIdentity(password: String) throws -> sec_identity_t {
        let identity = try loadIdentity(password: password)
        guard let local = sec_identity_create(identity) else { throw ImportError.invalid }
        return local
    }
}
#endif
