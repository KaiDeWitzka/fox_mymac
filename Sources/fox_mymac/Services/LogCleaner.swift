import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class LogCleaner {
    var entries: [LogFileEntry] = []
    var isScanning = false
    var statusMessage = ""
    var minAgeDays: Int = 30

    private var scanRoots: [URL] {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        return [
            home.appendingPathComponent("Library/Logs", isDirectory: true),
            home.appendingPathComponent("Library/DiagnosticReports", isDirectory: true),
            home.appendingPathComponent("Library/Application Support/CrashReporter", isDirectory: true)
        ]
    }

    var selectedBytes: Int64 {
        entries.filter(\.isSelected).reduce(0) { $0 + $1.sizeBytes }
    }

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        statusMessage = String(localized: "Suche alte Log-Dateien …")
        defer { isScanning = false }

        let roots = scanRoots
        let cutoff = Calendar.current.date(byAdding: .day, value: -minAgeDays, to: Date()) ?? Date()
        let found = await Task.detached {
            Self.collectAll(roots: roots, cutoff: cutoff)
        }.value
        entries = found.sorted { $0.sizeBytes > $1.sizeBytes }
        statusMessage = String(localized: "\(entries.count) Dateien älter als \(minAgeDays) Tage gefunden.")
    }

    nonisolated private static func collectAll(roots: [URL], cutoff: Date) -> [LogFileEntry] {
        let fm = FileManager.default
        return roots.flatMap { collectEntries(in: $0, cutoff: cutoff, fileManager: fm) }
    }

    nonisolated private static func collectEntries(in root: URL, cutoff: Date, fileManager: FileManager) -> [LogFileEntry] {
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        var found: [LogFileEntry] = []
        for case let file as URL in enumerator {
            let values = try? file.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
            guard values?.isDirectory == false,
                  let modified = values?.contentModificationDate,
                  modified < cutoff else { continue }
            found.append(LogFileEntry(
                path: file.path,
                name: file.lastPathComponent,
                sizeBytes: Int64(values?.fileSize ?? 0),
                modified: modified
            ))
        }
        return found
    }

    @discardableResult
    func deleteSelected() -> DeletionOutcome {
        let paths = entries.filter(\.isSelected).map(\.path)
        var outcome = SafeDeleter(allowedRoots: scanRoots).delete(paths: paths)
        let done = Set(outcome.deleted.map(\.originalPath))
        outcome.bytes = entries.filter { done.contains($0.path) }.reduce(0) { $0 + $1.sizeBytes }
        entries.removeAll { done.contains($0.path) }
        statusMessage = outcome.summary
        return outcome
    }
}
