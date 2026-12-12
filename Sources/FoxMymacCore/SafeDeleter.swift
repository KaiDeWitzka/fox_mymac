import Foundation

public struct DeletedItem: Equatable, Sendable {
    public let originalPath: String
    /// Pfad im Papierkorb, falls das Objekt dorthin verschoben wurde.
    public let trashPath: String?

    public init(originalPath: String, trashPath: String?) {
        self.originalPath = originalPath
        self.trashPath = trashPath
    }
}

public struct DeletionFailure: Equatable, Sendable {
    public let path: String
    public let reason: String

    public init(path: String, reason: String) {
        self.path = path
        self.reason = reason
    }
}

public struct DeletionOutcome: Equatable, Sendable {
    public var deleted: [DeletedItem] = []
    public var failures: [DeletionFailure] = []

    public init() {}

    /// Kurzer Statustext für die Oberfläche.
    public var summary: String {
        var parts: [String] = []
        if !deleted.isEmpty {
            parts.append(deleted.count == 1
                ? "1 Objekt in den Papierkorb gelegt."
                : "\(deleted.count) Objekte in den Papierkorb gelegt.")
        }
        if let first = failures.first {
            let name = URL(fileURLWithPath: first.path).lastPathComponent
            let more = failures.count > 1 ? " (und \(failures.count - 1) weitere)" : ""
            parts.append("Nicht gelöscht: \(name)\(more) – \(first.reason)")
        }
        return parts.isEmpty ? "Nichts gelöscht." : parts.joined(separator: " ")
    }
}

/// Löscht Dateien und Ordner für die Speicher- und Log-Ansichten.
public struct SafeDeleter: Sendable {
    public let allowedRoots: [URL]

    public init(allowedRoots: [URL]) {
        self.allowedRoots = allowedRoots
    }

    // Stand vor W1, Verhalten aus LogCleaner.deleteSelected übernommen:
    // endgültig löschen, beim ersten Fehler abbrechen.
    public func delete(paths: [String]) -> DeletionOutcome {
        var outcome = DeletionOutcome()
        for path in paths {
            do {
                try FileManager.default.removeItem(atPath: path)
                outcome.deleted.append(DeletedItem(originalPath: path, trashPath: nil))
            } catch {
                break
            }
        }
        return outcome
    }
}
