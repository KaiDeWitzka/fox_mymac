import Foundation

// MARK: - Befunde (UI-b): Modell + Sortierung als reine, testbare Funktionen

public enum FindingSeverity: String, Sendable {
    case needsYou = "Braucht dich"
    case canGo = "Kann weg"
    case ok = "In Ordnung"
}

public struct Finding: Identifiable, Equatable, Sendable {
    public let id: String
    public let severity: FindingSeverity
    public let title: String
    public let detail: String
    /// Genau eine Aktion pro Befund: springt in den passenden Sidebar-Bereich …
    public let targetSection: String?
    /// … oder öffnet die Systemeinstellungen.
    public let settingsURL: String?
    public let actionTitle: String
    public let source: String

    public init(id: String, severity: FindingSeverity, title: String, detail: String, targetSection: String? = nil, settingsURL: String? = nil, actionTitle: String, source: String) {
        self.id = id
        self.severity = severity
        self.title = title
        self.detail = detail
        self.targetSection = targetSection
        self.settingsURL = settingsURL
        self.actionTitle = actionTitle
        self.source = source
    }
}

public enum Findings {

    /// Gruppiert nach Dringlichkeit: „Braucht dich“, „Kann weg“, „In Ordnung“.
    public static func grouped(_ findings: [Finding]) -> (needsYou: [Finding], canGo: [Finding], ok: [Finding]) {
        (
            findings.filter { $0.severity == .needsYou }.sorted { $0.title < $1.title },
            findings.filter { $0.severity == .canGo }.sorted { $0.title < $1.title },
            findings.filter { $0.severity == .ok }.sorted { $0.title < $1.title }
        )
    }

    /// Baut Befunde aus den vorhandenen Ergebnissen (Sicherheit, Speicher, Aufräumen).
    public static func build(
        securityLevels: [(title: String, level: String, settingsURL: String?)],
        volumeFree: Int64?,
        volumeTotal: Int64,
        cleanupBytes: Int64,
        downloadsBytes: Int64,
        logsBytes: Int64
    ) -> [Finding] {
        var findings: [Finding] = []

        for item in securityLevels {
            switch item.level {
            case "ok":
                findings.append(Finding(id: "sec-\(item.title)", severity: .ok, title: item.title, detail: String(localized: "in Ordnung"), actionTitle: String(localized: "Anzeigen"), source: String(localized: "Sicherheit")))
            case "info":
                // macOS hat keine klare Auskunft gegeben: kein Befund, die Sicherheits-Ansicht erklärt es.
                break
            default:
                findings.append(Finding(id: "sec-\(item.title)", severity: .needsYou, title: item.title, detail: String(localized: "nicht optimal"), targetSection: "security", settingsURL: item.settingsURL, actionTitle: item.settingsURL != nil ? String(localized: "Einstellungen") : String(localized: "Anzeigen"), source: String(localized: "Sicherheit")))
            }
        }

        if let free = volumeFree, volumeTotal > 0, free < volumeTotal / 10 {
            findings.append(Finding(id: "volume", severity: .needsYou, title: String(localized: "Wenig Speicherplatz frei"),
                                    detail: String(localized: "\(ByteSize.text(free)) von \(ByteSize.text(volumeTotal)) verfügbar"), targetSection: "storage", actionTitle: String(localized: "Anzeigen"), source: String(localized: "Speicher")))
        }

        let categories: [(bytes: Int64, title: String, section: String)] = [
            (cleanupBytes, String(localized: "Abfälle (Xcode, Caches, Backups)"), "cleanup"),
            (downloadsBytes, String(localized: "alte Downloads"), "downloads"),
            (logsBytes, String(localized: "alte Log-Dateien"), "logs")
        ]
        for c in categories where c.bytes > 0 {
            findings.append(Finding(id: "clean-\(c.section)", severity: .canGo, title: c.title,
                                    detail: String(localized: "\(ByteSize.text(c.bytes)) können in den Papierkorb"), targetSection: c.section, actionTitle: String(localized: "Anzeigen"), source: String(localized: "Aufräumen")))
        }

        return findings
    }
}
