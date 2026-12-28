import Foundation

/// Sprache, in der macOS die App anzeigt: „de“ oder „en“. Sie folgt der Systemsprache, solange in den
/// Einstellungen der App nichts anderes gewählt ist (siehe `LanguageChoice`).
public enum AppLanguage {
    public static var current: String { code(for: Bundle.main.preferredLocalizations.first) }

    static func code(for localization: String?) -> String {
        (localization ?? "de").hasPrefix("de") ? "de" : "en"
    }
}

/// Sprachwahl in den Einstellungen. Sie nutzt denselben Eintrag wie macOS unter „Sprache & Region“,
/// deshalb zeigen beide Stellen immer dasselbe an.
public enum LanguageChoice: String, CaseIterable, Identifiable, Sendable {
    case system, de, en

    static let key = "AppleLanguages"

    public var id: Self { self }

    /// Liest nur die Wahl für diese App. `UserDefaults.array(forKey:)` lieferte ohne eigene Wahl die
    /// Sprachen des ganzen Macs.
    public static func load(domain: String, from defaults: UserDefaults = .standard) -> LanguageChoice {
        guard let first = (defaults.persistentDomain(forName: domain)?[key] as? [String])?.first else { return .system }
        return AppLanguage.code(for: first) == "de" ? .de : .en
    }

    /// Wirkt ab dem nächsten Start der App.
    public func save(to defaults: UserDefaults = .standard) {
        if self == .system {
            defaults.removeObject(forKey: Self.key)
        } else {
            defaults.set([rawValue], forKey: Self.key)
        }
    }
}
