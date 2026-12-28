import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class CleanupService {
    var categories: [CleanupCategory] = []
    var selectedCategory: CleanupCategory?
    var entries: [LogFileEntry] = []
    var isScanning = false
    var statusMessage = ""

    var selectedBytes: Int64 {
        entries.filter(\.isSelected).reduce(0) { $0 + $1.sizeBytes }
    }

    init() {
        categories = CleanupCatalog.categories(home: NSHomeDirectory())
        selectedCategory = categories.first
    }

    /// Setzt die Auswahl eines Eintrags; bei Kategorien mit Einzelauswahl bleibt höchstens einer gewählt.
    func setSelected(_ id: LogFileEntry.ID, _ value: Bool) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        let flags = CleanupSelection.toggled(
            entries.map(\.isSelected), at: index, to: value,
            singleSelection: selectedCategory?.singleSelection ?? false
        )
        for i in entries.indices { entries[i].isSelected = flags[i] }
    }

    func select(_ category: CleanupCategory) {
        selectedCategory = category
        Task { await scan() }
    }

    func scan() async {
        guard let category = selectedCategory, !isScanning else { return }
        isScanning = true
        statusMessage = String(localized: "Scanne \(category.title) …")
        defer { isScanning = false }

        let roots = category.roots
            .filter { CleanupCatalog.isAllowedRoot($0, home: NSHomeDirectory()) }
            .map { URL(fileURLWithPath: $0) }
        let found = await Task.detached {
            Self.collect(roots: roots)
        }.value
        entries = found.sorted { $0.sizeBytes > $1.sizeBytes }
        let missing = category.roots.filter { !FileManager.default.fileExists(atPath: $0) }
        statusMessage = found.isEmpty
            ? (missing.isEmpty ? String(localized: "Nichts gefunden.") : String(localized: "Nicht installiert/gefunden: \(missing.count) Ordner – übersprungen."))
            : String(localized: "\(found.count) Einträge, \(ByteCountFormatter.string(fromByteCount: found.reduce(0) { $0 + $1.sizeBytes }, countStyle: .file)) gesamt.")
    }

    nonisolated private static func collect(roots: [URL]) -> [LogFileEntry] {
        let fm = FileManager.default
        var found: [LogFileEntry] = []
        for root in roots {
            guard fm.fileExists(atPath: root.path),
                  let items = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.contentModificationDateKey]) else { continue }
            for item in items {
                let values = try? item.resourceValues(forKeys: [.contentModificationDateKey])
                found.append(LogFileEntry(
                    path: item.path,
                    // Backup-Ordner heißen wie die Gerätekennung; Name und Datum sagen, welches Backup es ist.
                    name: root.path == DeviceBackups.defaultRoot
                        ? DeviceBackups.read(folder: item.path).map { "\($0.name), \($0.dateText)" } ?? item.lastPathComponent
                        : item.lastPathComponent,
                    sizeBytes: DirectorySizer.size(at: item),
                    modified: values?.contentModificationDate ?? .distantPast
                ))
            }
        }
        return found
    }

    @discardableResult
    func deleteSelected() -> DeletionOutcome {
        guard let category = selectedCategory else {
            statusMessage = String(localized: "Keine Kategorie ausgewählt.")
            return DeletionOutcome()
        }
        let roots = category.roots.map { URL(fileURLWithPath: $0) }
        let paths = entries.filter(\.isSelected).map(\.path)
        var outcome = SafeDeleter(allowedRoots: roots).delete(paths: paths)
        let done = Set(outcome.deleted.map(\.originalPath))
        outcome.bytes = entries.filter { done.contains($0.path) }.reduce(0) { $0 + $1.sizeBytes }
        entries.removeAll { done.contains($0.path) }
        statusMessage = outcome.summary
        return outcome
    }
}
