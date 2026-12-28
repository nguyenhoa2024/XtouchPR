import Foundation

// Vietnamese keys double as the fallback if a translation is missing.
func tr(_ key: String, bundle: Bundle = .main) -> String {
    bundle.localizedString(forKey: key, value: key, table: nil)
}

/// Searching labels as people type them on a phone: without accents, "đ" as "d", upper and lower case alike.
func looseMatch(_ text: String, _ words: String) -> Bool {
    func plain(_ s: String) -> String { s.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).replacingOccurrences(of: "đ", with: "d") }
    return plain(text).contains(plain(words))
}

/// Ngôn ngữ giao diện chọn trong ứng dụng (Interface Language của bản gốc). Ghi `AppleLanguages` của riêng ứng dụng: iOS đọc khoá này lúc khởi động nên cần mở lại.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, zh = "zh-Hans", zhHant = "zh-Hant", vi, ja, ko, es, ptBR = "pt-BR", ru, fr, de
    var id: String { rawValue }
    /// Tên hiện bằng chính ngôn ngữ đó.
    var name: String {
        switch self {
        case .system: return tr("Theo hệ thống")
        case .en: return "English"
        case .zh: return "简体中文"
        case .zhHant: return "繁體中文"
        case .vi: return "Tiếng Việt"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .es: return "Español"
        case .ptBR: return "Português (Brasil)"
        case .ru: return "Русский"
        case .fr: return "Français"
        case .de: return "Deutsch"
        }
    }
    static let key = "AppleLanguages", chosenKey = "interfaceLanguage"
    static var current: AppLanguage { UserDefaults.standard.string(forKey: chosenKey).flatMap(AppLanguage.init(rawValue:)) ?? .system }
    func apply(_ store: UserDefaults = .standard) {
        if self == .system { store.removeObject(forKey: Self.key); store.removeObject(forKey: Self.chosenKey) }
        else { store.set([rawValue], forKey: Self.key); store.set(rawValue, forKey: Self.chosenKey) }
    }
}
