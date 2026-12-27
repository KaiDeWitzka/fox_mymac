import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class DownloadsCleaner {
    var entries: [LogFileEntry] = []
    var isScanning = false
    var statusMessage = ""
    var minAgeDays: Int = 30

    var downloadsURL: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads", isDirectory: true)
    }

    var selectedBytes: Int64 {
        entries.filter(\.isSelected).reduce(0) { $0 + $1.sizeBytes }
    }

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        statusMessage = String(localized: "Suche alte Downloads …")
        defer { isScanning = false }

        let root = downloadsURL
        let cutoff = Calendar.current.date(byAdding: .day, value: -minAgeDays, to: Date()) ?? Date()
        let found = await Task.detached {
            Self.collectOldFiles(in: root, cutoff: cutoff)
        }.value
        entries = found.sorted { $0.sizeBytes > $1.sizeBytes }
        statusMessage = String(localized: "\(entries.count) Dateien älter als \(minAgeDays) Tage im Downloads-Ordner.")
    }

    nonisolated private static func collectOldFiles(in root: URL, cutoff: Date) -> [LogFileEntry] {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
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
        var outcome = SafeDeleter(allowedRoots: [downloadsURL]).delete(paths: paths)
        let done = Set(outcome.deleted.map(\.originalPath))
        outcome.bytes = entries.filter { done.contains($0.path) }.reduce(0) { $0 + $1.sizeBytes }
        entries.removeAll { done.contains($0.path) }
        statusMessage = outcome.summary
        return outcome
    }
}
