import Foundation

// MARK: - W17: Verdachts-Check D30–D33 (nur lesend, keine Netzanfragen)

public struct Suspicion: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let severity: FindingSeverity
    /// Datei/Ordner zum Anzeigen im Finder.
    public let path: String?
    /// D30/D31/D32
    public let source: String

    public init(id: String, title: String, detail: String, severity: FindingSeverity, path: String?, source: String) {
        self.id = id
        self.title = title
        self.detail = detail
        self.severity = severity
        self.path = path
        self.source = source
    }
}

public enum SignatureLevel: String, Sendable {
    case signed
    case adhoc
    case unsigned
    case error
}

public enum SuspicionScan {

    /// D30: aktive cron-Zeilen (keine Kommentare, keine Leerzeilen).
    public static func parseCrontab(_ output: String) -> [String] {
        output.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
            .map(String.init)
    }

    /// D31: Quarantäne-Attribut vorhanden?
    public static func isQuarantined(xattrOutput: String) -> Bool {
        xattrOutput.contains("com.apple.quarantine")
    }

    /// D32: Signatur-Stufe aus `codesign -dv` Ausgabe + Exit-Code.
    public static func signatureLevel(codesignOutput: String, exitStatus: Int32) -> SignatureLevel {
        if exitStatus != 0 { return .error }
        if codesignOutput.contains("Authority=") { return .signed }
        if codesignOutput.contains("Signature=adhoc") { return .adhoc }
        return .unsigned
    }

    /// Baut die Befund-Liste aus den gemessenen Werten (keine Dateisystemzugriffe).
    public static func build(
        cronEntries: [String],
        quarantinedDownloads: [(name: String, path: String)],
        unsignedAgents: [(name: String, path: String)]
    ) -> [Suspicion] {
        var result: [Suspicion] = []
        for entry in cronEntries {
            result.append(Suspicion(id: "d30-\(entry.hashValue)", title: "Cron-Job: \(entry)",
                detail: "Eingerichteter periodischer Task – prüfen, ob bekannt",
                severity: .needsYou, path: nil, source: "D30"))
        }
        for item in quarantinedDownloads {
            result.append(Suspicion(id: "d31-\(item.path)", title: "Download mit Quarantäne: \(item.name)",
                detail: "Aus dem Netz geladen und noch nicht von Gatekeeper geprüft",
                severity: .needsYou, path: item.path, source: "D31"))
        }
        for agent in unsignedAgents {
            result.append(Suspicion(id: "d32-\(agent.path)", title: "Unsignierter Start-Agent: \(agent.name)",
                detail: "Kein Entwickler-Signatur – Verdacht, kein Beweis",
                severity: .needsYou, path: agent.path, source: "D32"))
        }
        return result
    }
}
