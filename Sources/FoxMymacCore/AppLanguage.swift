import Foundation

/// Sprache, in der macOS die App anzeigt: „de“ oder „en“. Sie folgt der Systemsprache und lässt sich
/// unter Systemeinstellungen → Allgemein → Sprache & Region → Programme pro App ändern.
public enum AppLanguage {
    public static var current: String { code(for: Bundle.main.preferredLocalizations.first) }

    static func code(for localization: String?) -> String {
        (localization ?? "de").hasPrefix("de") ? "de" : "en"
    }
}
