import Foundation

// Vietnamese keys double as the fallback if a translation is missing.
func tr(_ key: String, bundle: Bundle = .main) -> String {
    bundle.localizedString(forKey: key, value: key, table: nil)
}
