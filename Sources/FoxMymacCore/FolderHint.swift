import Foundation

/// Erklärt die englischen Ordnernamen auf der obersten Ebene des Komplett-Scans.
public enum FolderHint {
    static let dataRoot = "/System/Volumes/Data"

    public static func text(for path: String, ownHome: String) -> String? {
        if path == dataRoot + ownHome { return String(localized: "Dein Benutzerordner") }
        switch path {
        case dataRoot + "/Users": return String(localized: "Benutzerordner aller Konten")
        case dataRoot + "/Applications": return String(localized: "Installierte Programme")
        case dataRoot + "/Library": return String(localized: "Gemeinsame Daten der Programme")
        case dataRoot + "/System": return String(localized: "Von macOS nachgeladene Bestandteile")
        case dataRoot + "/private": return String(localized: "Protokolle und temporäre Dateien des Systems")
        case dataRoot + "/opt": return String(localized: "Homebrew und andere Werkzeuge")
        default: return nil
        }
    }
}
