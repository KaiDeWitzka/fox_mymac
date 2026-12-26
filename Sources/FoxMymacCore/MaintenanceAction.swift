import Foundation

/// Wartungsaktionen in Anzeigereihenfolge: erst ohne, dann mit Admin-Passwort.
public enum MaintenanceAction: String, CaseIterable, Identifiable, Sendable {
    case finderDock, quickLook, launchServices, flushDNS, reindexSpotlight

    public var id: Self { self }

    public var title: String {
        switch self {
        case .finderDock: "Finder, Dock und Menüleiste neu starten"
        case .quickLook: "QuickLook-Cache zurücksetzen"
        case .launchServices: "LaunchServices neu aufbauen"
        case .flushDNS: "DNS-Cache leeren"
        case .reindexSpotlight: "Spotlight neu indizieren"
        }
    }

    public var detail: String {
        switch self {
        case .finderDock: "Hilft, wenn Symbole oder Fenster hängen. (E32)"
        case .quickLook: "Hilft bei falschen oder fehlenden Vorschaubildern. (E31)"
        case .launchServices: "Hilft bei doppelten Einträgen unter „Öffnen mit“. (E30)"
        case .flushDNS: "Hilft, wenn Webseiten nach einer Änderung nicht gefunden werden. (E33)"
        case .reindexSpotlight: "Hilft bei fehlenden Suchtreffern. Dauert lange und belastet den Mac. (E34)"
        }
    }

    public var needsAdmin: Bool {
        switch self {
        case .flushDNS, .reindexSpotlight: true
        case .finderDock, .quickLook, .launchServices: false
        }
    }
}
