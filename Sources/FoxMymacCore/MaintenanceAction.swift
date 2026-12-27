import Foundation

/// Wartungsaktionen (Katalog E30–E34) in Anzeigereihenfolge: erst ohne, dann mit Admin-Passwort.
public enum MaintenanceAction: String, CaseIterable, Identifiable, Sendable {
    case finderDock, quickLook, launchServices, flushDNS, reindexSpotlight

    public var id: Self { self }

    public var title: String {
        switch self {
        case .finderDock: String(localized: "Finder, Dock und Menüleiste neu starten")
        case .quickLook: String(localized: "QuickLook-Cache zurücksetzen")
        case .launchServices: String(localized: "LaunchServices neu aufbauen")
        case .flushDNS: String(localized: "DNS-Cache leeren")
        case .reindexSpotlight: String(localized: "Spotlight neu indizieren")
        }
    }

    public var detail: String {
        switch self {
        case .finderDock: String(localized: "Hilft, wenn Symbole oder Fenster hängen.")
        case .quickLook: String(localized: "Hilft bei falschen oder fehlenden Vorschaubildern.")
        case .launchServices: String(localized: "Hilft bei doppelten Einträgen unter „Öffnen mit“.")
        case .flushDNS: String(localized: "Hilft, wenn Webseiten nach einer Änderung nicht gefunden werden.")
        case .reindexSpotlight: String(localized: "Hilft bei fehlenden Suchtreffern. Dauert lange und belastet den Mac.")
        }
    }

    public var needsAdmin: Bool {
        switch self {
        case .flushDNS, .reindexSpotlight: true
        case .finderDock, .quickLook, .launchServices: false
        }
    }
}
