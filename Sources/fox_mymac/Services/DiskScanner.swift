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

    private let fileManager = FileManager.default

    private var cacheRoot: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Caches", isDirectory: true)
    }

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        statusMessage = "Scanne Home-Verzeichnis …"
        defer { isScanning = false }

        let home = URL(fileURLWithPath: NSHomeDirectory())

        var top: [StorageEntry] = []
        var total: Int64 = 0
        if let items = try? fileManager.contentsOfDirectory(at: home, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) {
            for item in items {
                let name = item.lastPathComponent
                statusMessage = "Scanne \(name) …"
                let size = directorySize(at: item)
                top.append(StorageEntry(name: name, path: item.path, sizeBytes: size))
                total += size
                await Task.yield()
            }
        }
        topLevel = top.sorted { $0.sizeBytes > $1.sizeBytes }
        totalScannedBytes = total

        statusMessage = "Scanne App-Caches …"
        var cacheEntries: [StorageEntry] = []
        if let cacheItems = try? fileManager.contentsOfDirectory(at: cacheRoot, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for item in cacheItems {
                let size = directorySize(at: item)
                if size > 0 {
                    cacheEntries.append(StorageEntry(name: item.lastPathComponent, path: item.path, sizeBytes: size, isCache: true))
                }
            }
        }
        caches = cacheEntries.sorted { $0.sizeBytes > $1.sizeBytes }
        statusMessage = "Fertig."
    }

    func directorySize(at url: URL) -> Int64 {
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
        let outcome = SafeDeleter(allowedRoots: [cacheRoot]).delete(paths: [entry.path])
        if outcome.deleted.contains(where: { $0.originalPath == entry.path }) {
            caches.removeAll { $0.id == entry.id }
        }
        statusMessage = outcome.summary
        return outcome
    }
}
