import Observation
import SwiftUI

/// The three bundled interface languages. Arabic is always the first launch default.
enum AppLanguage: String, CaseIterable, Identifiable {
    case arabic = "ar"
    case english = "en"
    case german = "de"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .arabic: "العربية"
        case .english: "EN"
        case .german: "DE"
        }
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    var layoutDirection: LayoutDirection {
        self == .arabic ? .rightToLeft : .leftToRight
    }

    /// Localized note names for the live pitch readout.
    func noteName(_ note: String) -> String {
        switch self {
        case .arabic:
            switch note {
            case "C": "دو"
            case "C♯": "دو♯"
            case "D": "ري"
            case "D♯": "ري♯"
            case "E": "مي"
            case "F": "فا"
            case "F♯": "فا♯"
            case "G": "صول"
            case "G♯": "صول♯"
            case "A": "لا"
            case "A♯": "لا♯"
            case "B": "سي"
            default: note
            }
        case .german:
            switch note {
            case "C": "C"
            case "C♯": "Cis"
            case "D": "D"
            case "D♯": "Dis"
            case "E": "E"
            case "F": "F"
            case "F♯": "Fis"
            case "G": "G"
            case "G♯": "Gis"
            case "A": "A"
            case "A♯": "Ais"
            case "B": "H"
            default: note
            }
        case .english:
            note
        }
    }
}

/// Observable language state persisted in `UserDefaults` and injected at the app root.
@Observable
@MainActor
final class LocalizationManager {
    private let defaults: UserDefaults

    private(set) var language: AppLanguage = .arabic

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.string(forKey: Keys.selectedLanguage) ?? ""
        language = AppLanguage(rawValue: stored) ?? .arabic
    }

    func select(_ language: AppLanguage) {
        guard self.language != language else { return }
        self.language = language
        defaults.set(language.rawValue, forKey: Keys.selectedLanguage)
    }

    func text(_ key: Strings.Key) -> String {
        Strings.text(key, language: language)
    }

    func format(_ key: Strings.Key, _ arguments: CVarArg...) -> String {
        Strings.format(key, language: language, arguments: arguments)
    }

    private enum Keys {
        static let selectedLanguage = "selectedLanguage"
    }
}
