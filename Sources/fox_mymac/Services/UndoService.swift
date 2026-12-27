import Foundation
import Observation
import FoxMymacCore

/// Hält die letzte Papierkorb-Aktion für „Rückgängig“ (W8, D-NEU):
/// statt Rückfrage erscheint ein Hinweis mit Rückgängig; ⌘Z/Bearbeiten › Widerrufen
/// stellen die Objekte aus dem Papierkorb wieder her (nie überschreibend).
@MainActor
@Observable
final class UndoService {
    var banner: String? = nil
    var canUndo = false
    private var lastDeleted: [DeletedItem] = []

    func record(_ outcome: DeletionOutcome) {
        lastDeleted = outcome.deleted
        canUndo = !outcome.deleted.isEmpty
        if !outcome.deleted.isEmpty {
            AppLog.shared.action("Trash: \(outcome.deleted.count) item(s), \(ByteSize.text(outcome.bytes))")
        }
        if !outcome.failures.isEmpty { AppLog.shared.note("Trash: \(outcome.failures.count) item(s) not moved") }
        if outcome.deleted.isEmpty {
            banner = outcome.summary
        } else {
            banner = outcome.deleted.count == 1
                ? String(localized: "1 Objekt in den Papierkorb gelegt.")
                : String(localized: "\(outcome.deleted.count) Objekte in den Papierkorb gelegt.")
        }
    }

    func undoLast() {
        guard !lastDeleted.isEmpty else { return }
        var restored = 0
        var problems: [String] = []
        for item in lastDeleted.reversed() {
            switch TrashRestorer.restore(item) {
            case .success:
                restored += 1
            case .failure(.destinationOccupied):
                problems.append(URL(fileURLWithPath: item.originalPath).lastPathComponent + String(localized: " (Ziel bereits belegt)"))
            case .failure(.notInTrash):
                problems.append(URL(fileURLWithPath: item.originalPath).lastPathComponent + String(localized: " (nicht mehr im Papierkorb)"))
            case .failure(.moveFailed(let reason)):
                problems.append(URL(fileURLWithPath: item.originalPath).lastPathComponent + " (\(reason))")
            }
        }
        lastDeleted = []
        canUndo = false
        AppLog.shared.action("Undo: \(restored) item(s) restored, \(problems.count) not")
        if restored > 0 && problems.isEmpty {
            banner = restored == 1 ? String(localized: "1 Objekt wiederhergestellt.") : String(localized: "\(restored) Objekte wiederhergestellt.")
        } else if restored > 0 {
            banner = String(localized: "\(restored) wiederhergestellt, \(problems.count) nicht: \(problems.joined(separator: ", "))")
        } else {
            banner = String(localized: "Wiederherstellen nicht möglich: \(problems.joined(separator: ", "))")
        }
    }

    func dismissBanner() {
        banner = nil
    }
}
