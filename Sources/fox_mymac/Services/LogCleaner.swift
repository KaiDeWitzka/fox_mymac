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

    private let fileManager = FileManager.default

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
        statusMessage = "Suche alte Log-Dateien …"
        defer { isScanning = false }

        let cutoff = Calendar.current.date(byAdding: .day, value: -minAgeDays, to: Date()) ?? Date()
        var found: [LogFileEntry] = []
        for root in scanRoots {
            found.append(contentsOf: collectEntries(in: root, cutoff: cutoff))
            await Task.yield()
        }
        entries = found.sorted { $0.sizeBytes > $1.sizeBytes }
        statusMessage = "\(entries.count) Dateien älter als \(minAgeDays) Tage gefunden."
    }

    private func collectEntries(in root: URL, cutoff: Date) -> [LogFileEntry] {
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
        let outcome = SafeDeleter(allowedRoots: scanRoots).delete(paths: paths)
        let done = Set(outcome.deleted.map(\.originalPath))
        entries.removeAll { done.contains($0.path) }
        statusMessage = outcome.summary
        return outcome
    }
}
