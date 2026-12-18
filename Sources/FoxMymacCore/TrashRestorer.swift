import Foundation

public enum RestoreError: Error, Equatable, Sendable {
    /// Objekt liegt nicht (mehr) im Papierkorb – z. B. Papierkorb wurde geleert.
    case notInTrash
    /// Am Ursprungsort existiert inzwischen wieder etwas; wird nie überschrieben.
    case destinationOccupied
    /// Verschieben aus dem Papierkorb fehlgeschlagen.
    case moveFailed(String)
}

/// Stellt Objekte aus dem Papierkorb an ihren Ursprungsort zurück (W8 „Rückgängig“).
/// Überschreibt nie: existiert am Ziel bereits etwas, schlägt die Wiederherstellung fehl.
public enum TrashRestorer {

    public static func restore(_ item: DeletedItem) -> Result<String, RestoreError> {
        guard let trashPath = item.trashPath,
              FileManager.default.fileExists(atPath: trashPath) else {
            return .failure(.notInTrash)
        }
        let destination = URL(fileURLWithPath: item.originalPath).standardizedFileURL
        if FileManager.default.fileExists(atPath: destination.path) {
            return .failure(.destinationOccupied)
        }
        do {
            try FileManager.default.moveItem(
                at: URL(fileURLWithPath: trashPath),
                to: destination
            )
            return .success(item.originalPath)
        } catch {
            return .failure(.moveFailed(error.localizedDescription))
        }
    }
}
