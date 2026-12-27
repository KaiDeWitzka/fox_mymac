import Foundation
import Observation
import FoxMymacCore
#if canImport(FoundationModels)
import FoundationModels
#endif

/// G38: lokale KI ausschließlich auf dem Gerät (SystemLanguageModel.default),
/// kein Private Cloud Compute, keine Netzanfragen, keine Speicherung über die Sitzung hinaus.
@MainActor
@Observable
final class AIService {
    var available = false
    var unavailableReason = ""
    var isBusy = false
    var lastAnswer = ""

    init() { checkAvailability() }

    func checkAvailability() {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                available = true
            case .unavailable(let reason):
                unavailableReason = String(localized: "Apple Intelligence nicht verfügbar: \(String(describing: reason))")
            @unknown default:
                unavailableReason = String(localized: "Verfügbarkeit unbekannt")
            }
        } else {
            unavailableReason = String(localized: "Erfordert macOS 26 (Apple Intelligence).")
        }
        #else
        unavailableReason = String(localized: "FoundationModels auf diesem Ziel nicht verfügbar.")
        #endif
    }

    /// „Erklären“: Kontext besteht nur aus Metadaten (LocalAI.explainContext), nie Dateiinhalte.
    func explain(title: String, detail: String, sizeBytes: Int64? = nil) async {
        #if canImport(FoundationModels)
        guard #available(macOS 26, *), available else { return }
        isBusy = true
        defer { isBusy = false }
        let session = LanguageModelSession(instructions: AIPrompt.localizedExplain())
        let context = LocalAI.explainContext(title: title, detail: detail, sizeBytes: sizeBytes, date: nil)
        lastAnswer = (try? await session.respond(to: context))?.content ?? String(localized: "Keine Antwort möglich.")
        #endif
    }

    /// Zusammenfassung über die A36-Vorschläge (2–3 Sätze).
    func summarize(_ suggestions: [SpaceSuggestion]) async {
        #if canImport(FoundationModels)
        guard #available(macOS 26, *), available, !suggestions.isEmpty else { return }
        isBusy = true
        defer { isBusy = false }
        let session = LanguageModelSession(instructions: AIPrompt.localizedSummary())
        let data = suggestions.map { "\($0.title): \(ByteSize.text($0.estimatedBytes)) – \($0.reason)" }.joined(separator: "\n")
        lastAnswer = (try? await session.respond(to: data))?.content ?? String(localized: "Keine Antwort möglich.")
        #endif
    }
}
