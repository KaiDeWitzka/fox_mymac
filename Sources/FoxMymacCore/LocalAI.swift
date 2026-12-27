import Foundation

// MARK: - G38: Lokale KI – harte Grenzen als reine, testbare Funktionen
//
// Die KI erklaert und fasst zusammen, sie entscheidet nichts. Sie sieht keine Dateiinhalte,
// keine Pfade anderer Benutzerkonten und hat nur lesende Tools.

public enum AIPrompt {
    /// Prompts sind Konstanten im Code. Benutzereingaben werden als Daten übergeben, nie als Anweisungen.
    /// Die KI antwortet in der Sprache der App: `localizedExplain` und `localizedSummary`.
    public static let explainInstructionEnglish = """
        You are an assistant in the macOS app fox_mymac. Explain the following entry in plain words:
        What is it, what is it typically for, what should one watch out for?
        Answer in English, 4 sentences at most. End with the note: “Generated automatically, may be wrong.”
        """
    public static let summaryInstructionEnglish = """
        Summarize the following storage suggestions in 2–3 sentences in English.
        Name the biggest savings first. End with the note: “Generated automatically, may be wrong.”
        """

    public static func localizedExplain(language: String = AppLanguage.current) -> String {
        language == "de" ? explainInstruction : explainInstructionEnglish
    }

    public static func localizedSummary(language: String = AppLanguage.current) -> String {
        language == "de" ? summaryInstruction : summaryInstructionEnglish
    }

    public static let explainInstruction = """
        Du bist ein Assistent in der macOS-App fox_mymac. Erkläre den folgenden Eintrag in einfachen Worten:
        Was ist das, wozu dient es typischerweise, worauf sollte man achten?
        Antworte auf Deutsch, maximal 4 Sätze. Füge am Ende den Hinweis hinzu: „Automatisch erzeugt, kann falsch sein.“
        """
    public static let summaryInstruction = """
        Fasse die folgenden Speicher-Vorschläge in 2–3 Sätzen auf Deutsch zusammen.
        Nenne die größten Hebel zuerst. Hinweis am Ende: „Automatisch erzeugt, kann falsch sein.“
        """
    public static let scanQuestionInstruction = """
        Beantworte die Frage des Nutzers zum Scan nur mit den übergebenen Scan-Daten (Namen, Größen, Datumsangaben).
        Du siehst keine Dateiinhalte und keine Pfade anderer Benutzer. Antworte auf Deutsch, kurz.
        """
}

/// Nur lesende Tools – die KI kann nichts auswählen, verschieben, löschen oder Einstellungen ändern.
public struct AIToolSpec: Equatable, Sendable {
    public let name: String
    public let readOnly: Bool
}

public enum LocalAI {
    /// Erlaubte Tool-Liste: ausschließlich lesend.
    public static let allowedTools: [AIToolSpec] = [
        AIToolSpec(name: "get_scan_overview", readOnly: true),
        AIToolSpec(name: "get_suggestions", readOnly: true)
    ]

    /// Baut den Erklär-Kontext aus Metadaten (Titel, Größe, Datum, Label, Bundle-ID, Signatur) –
    /// niemals Dateiinhalte, niemals Pfade anderer Benutzerkonten.
    public static func explainContext(title: String, detail: String, sizeBytes: Int64?, date: Date?, label: String? = nil, bundleID: String? = nil, signature: String? = nil) -> String {
        var lines = [String(localized: "Eintrag: \(title)")]
        if !detail.isEmpty { lines.append(String(localized: "Detail: \(detail)")) }
        if let size = sizeBytes { lines.append(String(localized: "Größe: \(ByteSize.text(size))")) }
        if let date { lines.append(String(localized: "Datum: \(date.formatted(date: .abbreviated, time: .omitted))")) }
        if let label { lines.append(String(localized: "Label: \(label)")) }
        if let bundleID { lines.append(String(localized: "Bundle-ID: \(bundleID)")) }
        if let signature { lines.append(String(localized: "Signatur: \(signature)")) }
        return lines.joined(separator: "\n")
    }

    /// Filtert Pfade anderer Benutzerkonten aus jedem Kontext heraus (harte Grenze).
    public static func stripForeignUserPaths(_ context: String, ownHome: String) -> String {
        context.split(separator: "\n").filter { line in
            !(line.contains("/Users/") && !line.contains(ownHome))
        }.joined(separator: "\n")
    }

    /// Alle Tool-Definitionen müssen lesend sein.
    public static func allToolsReadOnly(_ tools: [AIToolSpec]) -> Bool {
        tools.allSatisfy(\.readOnly)
    }
}
