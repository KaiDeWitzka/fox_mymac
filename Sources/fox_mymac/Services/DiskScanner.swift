import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class DiskScanner {
    var topLevel: [StorageEntry] = []
    var caches: [StorageEntry] = []
    var totalScannedBytes: Int64 = 0
    var isScanning = false
    var statusMessage = ""

    private var cacheRoot: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Caches", isDirectory: true)
    }

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }

        let home = URL(fileURLWithPath: NSHomeDirectory())
        statusMessage = String(localized: "Scanne Home-Verzeichnis …")
        let result = await Task.detached {
            Self.compute(home: home, cacheRoot: Self.cacheRoot(for: home))
        }.value
        topLevel = result.top.sorted { $0.sizeBytes > $1.sizeBytes }
        totalScannedBytes = result.total
        caches = result.caches.sorted { $0.sizeBytes > $1.sizeBytes }
        statusMessage = String(localized: "Fertig.")
    }

    nonisolated private static func cacheRoot(for home: URL) -> URL {
        home.appendingPathComponent("Library/Caches", isDirectory: true)
    }

    nonisolated private static func compute(home: URL, cacheRoot: URL) -> (top: [StorageEntry], caches: [StorageEntry], total: Int64) {
        let fm = FileManager.default
        var top: [StorageEntry] = []
        var total: Int64 = 0
        if let items = try? fm.contentsOfDirectory(at: home, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) {
            for item in items {
                let size = directorySize(at: item, fileManager: fm)
                top.append(StorageEntry(name: item.lastPathComponent, path: item.path, sizeBytes: size))
                total += size
            }
        }
        var cacheEntries: [StorageEntry] = []
        if let cacheItems = try? fm.contentsOfDirectory(at: cacheRoot, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for item in cacheItems {
                let size = directorySize(at: item, fileManager: fm)
                if size > 0 {
                    cacheEntries.append(StorageEntry(name: item.lastPathComponent, path: item.path, sizeBytes: size, isCache: true))
                }
            }
        }
        return (top, cacheEntries, total)
    }

    nonisolated private static func directorySize(at url: URL, fileManager: FileManager) -> Int64 {
        var total: Int64 = 0
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        for case let file as URL in enumerator {
            let values = try? file.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            if values?.isDirectory == false {
                total += Int64(values?.fileSize ?? 0)
            }
        }
        return total
    }

    @discardableResult
    func deleteCache(_ entry: StorageEntry) -> DeletionOutcome {
        var outcome = SafeDeleter(allowedRoots: [cacheRoot]).delete(paths: [entry.path])
        if outcome.deleted.contains(where: { $0.originalPath == entry.path }) {
            outcome.bytes = entry.sizeBytes
            caches.removeAll { $0.id == entry.id }
        }
        statusMessage = outcome.summary
        return outcome
    }
}
