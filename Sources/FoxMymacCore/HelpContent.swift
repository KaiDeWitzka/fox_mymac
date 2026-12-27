import Foundation

/// Ein Hilfethema. Die `id` entspricht der Seitenleisten-ID des Bereichs, den es erklärt;
/// „start“ und „privacy“ gehören zu keinem Bereich.
public struct HelpTopic: Codable, Equatable, Identifiable, Sendable {
    public struct Result: Codable, Equatable, Sendable {
        public let term: String
        public let meaning: String
    }

    public let id: String
    public let icon: String
    public let title: String
    /// Was der Bereich macht.
    public let text: String
    /// Was einzelne Ergebnisse bedeuten.
    public let results: [Result]
    public let tips: [String]

    /// Volltextsuche ohne Rücksicht auf Groß-/Kleinschreibung und Akzente.
    public func matches(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespaces)
        if needle.isEmpty { return true }
        let texts = [title, text] + results.flatMap { [$0.term, $0.meaning] } + tips
        return texts.contains { $0.localizedStandardContains(needle) }
    }
}

/// Die Hilfe liegt als `Help.json` je Sprache im App-Paket. Sie wird nie aus dem Netz geladen.
public struct HelpContent: Codable, Equatable, Sendable {
    public let topics: [HelpTopic]

    public static func load(from url: URL) throws -> HelpContent {
        try JSONDecoder().decode(HelpContent.self, from: Data(contentsOf: url))
    }

    /// `nil` ohne App-Paket (z. B. bei `swift run`).
    public static func bundled(in bundle: Bundle = .main) -> HelpContent? {
        bundle.url(forResource: "Help", withExtension: "json").flatMap { try? load(from: $0) }
    }
}
