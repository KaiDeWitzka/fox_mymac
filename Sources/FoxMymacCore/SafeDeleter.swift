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
    /// Größe der verschobenen Objekte, falls der Aufrufer sie kennt (für das Protokoll).
    public var bytes: Int64 = 0

    public init() {}

    /// Kurzer Statustext für die Oberfläche.
    public var summary: String {
        var parts: [String] = []
        if !deleted.isEmpty {
            parts.append(deleted.count == 1
                ? String(localized: "1 Objekt in den Papierkorb gelegt.")
                : String(localized: "\(deleted.count) Objekte in den Papierkorb gelegt."))
        }
        if let first = failures.first {
            let name = URL(fileURLWithPath: first.path).lastPathComponent
            let more = failures.count > 1 ? String(localized: " (und \(failures.count - 1) weitere)") : ""
            parts.append(String(localized: "Nicht gelöscht: \(name)\(more) – \(first.reason)"))
        }
        return parts.isEmpty ? String(localized: "Nichts gelöscht.") : parts.joined(separator: " ")
    }
}

/// Legt Dateien und Ordner der Speicher- und Log-Ansichten in den Papierkorb (W1).
///
/// - Nur Pfade unterhalb von `allowedRoots` werden angefasst, die Wurzeln selbst nie.
/// - Ein Fehler bricht nicht ab: Jeder Pfad wird versucht, Fehler werden einzeln gemeldet.
/// - Es wird nie endgültig gelöscht; gelöschte Objekte lassen sich aus dem Papierkorb zurückholen.
public struct SafeDeleter: Sendable {
    public let allowedRoots: [URL]

    public init(allowedRoots: [URL]) {
        self.allowedRoots = allowedRoots
    }

    public func delete(paths: [String]) -> DeletionOutcome {
        var outcome = DeletionOutcome()
        for path in paths {
            let url = URL(fileURLWithPath: path).standardizedFileURL
            guard isInsideAllowedRoot(url) else {
                outcome.failures.append(DeletionFailure(path: path, reason: String(localized: "liegt außerhalb der erlaubten Ordner")))
                continue
            }
            do {
                let trashPath = try moveToTrash(url)
                outcome.deleted.append(DeletedItem(originalPath: path, trashPath: trashPath))
            } catch {
                outcome.failures.append(DeletionFailure(path: path, reason: error.localizedDescription))
            }
        }
        return outcome
    }

    func isInsideAllowedRoot(_ url: URL) -> Bool {
        let path = url.path
        return allowedRoots.contains { root in
            let rootPath = root.standardizedFileURL.path
            let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
            return path.hasPrefix(prefix) && path.count > prefix.count
        }
    }

    private func moveToTrash(_ url: URL) throws -> String? {
        #if os(macOS)
        var resulting: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &resulting)
        return resulting?.path
        #else
        // Kein Papierkorb verfügbar: lieber nicht löschen als endgültig löschen.
        throw CocoaError(.featureUnsupported)
        #endif
    }
}
