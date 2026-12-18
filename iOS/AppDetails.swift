import Foundation

enum AppDetails {
    static func version(in bundle: Bundle = .main) -> String {
        let value = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        guard let value, !value.isEmpty else { return "—" }
        return value
    }
}
