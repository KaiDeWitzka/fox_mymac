import Foundation

/// Laufwerk, für das man ein Sparziel setzen kann.
public struct ExternalDrive: Identifiable, Equatable, Sendable {
    public let path: String
    public let name: String
    public let freeBytes: Int64
    public var id: String { path }

    public init(path: String, name: String, freeBytes: Int64) {
        self.path = path
        self.name = name
        self.freeBytes = freeBytes
    }
}

/// Sparziel für externe Laufwerke: welche infrage kommen und was dort entbehrlich sein kann. Nur lesend.
public enum ExternalDrives {
    /// Verbundene externe Laufwerke. Time-Machine-Laufwerke stehen nur in `backups`: Dort von Hand zu
    /// löschen, kann Backups beschädigen.
    public static func available() -> (usable: [ExternalDrive], backups: [String]) {
        let keys: Set<URLResourceKey> = [.volumeNameKey, .volumeIsLocalKey, .volumeIsReadOnlyKey, .volumeAvailableCapacityKey]
        let volumes = (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: Array(keys), options: [.skipHiddenVolumes]) ?? [])
            .filter { $0.path.hasPrefix("/Volumes/") }
        guard !volumes.isEmpty else { return ([], []) }
        let info = ShellRunner.runWithStatus(BackupParsing.tmutilPath, ["destinationinfo", "-X"]).output ?? ""
        let destinations = Set((BackupParsing.destinations(from: info) ?? []).compactMap(\.mountPoint))

        var usable: [ExternalDrive] = []
        var backups: [String] = []
        for url in volumes {
            guard let values = try? url.resourceValues(forKeys: keys) else { continue }
            let name = values.volumeName ?? url.lastPathComponent
            if destinations.contains(url.path) || holdsTimeMachine(url.path) {
                backups.append(name)
            } else if values.volumeIsLocal == true, values.volumeIsReadOnly == false {  // kein Netzlaufwerk, kein geöffnetes DMG
                usable.append(ExternalDrive(path: url.path, name: name, freeBytes: Int64(values.volumeAvailableCapacity ?? 0)))
            }
        }
        return (usable.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }, backups.sorted())
    }

    /// Erkennt auch Time-Machine-Laufwerke anderer Macs.
    static func holdsTimeMachine(_ path: String) -> Bool {
        ["Backups.backupdb", "backup_manifest.plist"].contains { FileManager.default.fileExists(atPath: path + "/" + $0) }
    }

    static let imageExtensions: Set<String> = ["dmg", "pkg", "iso", "xip"]
    /// Backup-Pakete anderer Programme und Macs.
    static let backupPackages: Set<String> = ["sparsebundle", "backupbundle", "sparseimage"]
    /// Systemordner, falls auf dem Laufwerk ein macOS liegt.
    static let systemFolders: Set<String> = ["System", "Library", "Applications", "private", "usr", "bin", "sbin", "opt"]

    /// Fundstellen je Vorschlag. `isCancelled` wird bei jeder Datei gefragt, große Laufwerke dauern lange.
    static func scan(_ root: String, userID: uid_t = getuid(), now: Date = Date(), minimumBytes: Int64 = SpaceAnalysis.gb,
                     isCancelled: () -> Bool = { false }) -> [String: [SpaceItem]] {
        let fm = FileManager.default
        var hits: [String: [SpaceItem]] = [:]
        let trash = root + "/.Trashes/\(userID)"
        for name in (try? fm.contentsOfDirectory(atPath: trash)) ?? [] where name != ".DS_Store" {
            if isCancelled() { return [:] }
            let url = URL(fileURLWithPath: trash + "/" + name)
            let bytes = allocatedSize(url)
            if bytes > 0 { hits["a36-ext-trash", default: []].append(SpaceItem(path: url.path, bytes: bytes)) }
        }

        let hasSystem = fm.fileExists(atPath: root + "/System/Library")
        let cutoff = Calendar.current.date(byAdding: .day, value: -365, to: now) ?? now
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .contentModificationDateKey, .totalFileAllocatedSizeKey, .fileSizeKey]
        guard let files = fm.enumerator(at: URL(fileURLWithPath: root), includingPropertiesForKeys: Array(keys),
                                        options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return hits }
        for case let url as URL in files {
            if isCancelled() { return [:] }
            guard let values = try? url.resourceValues(forKeys: keys) else { continue }
            let kind = url.pathExtension.lowercased()
            if values.isDirectory == true {
                if backupPackages.contains(kind) || (hasSystem && files.level == 1 && systemFolders.contains(url.lastPathComponent)) {
                    files.skipDescendants()
                }
                continue
            }
            guard values.isRegularFile == true, !backupPackages.contains(kind),
                  !SpaceAnalysis.isExcludedFromLargeFiles(path: url.path, isCloudOnly: false) else { continue }
            let bytes = Int64(values.totalFileAllocatedSize ?? values.fileSize ?? 0)
            if imageExtensions.contains(kind) {
                if bytes > 0 { hits["a36-ext-images", default: []].append(SpaceItem(path: url.path, bytes: bytes)) }
            } else if bytes > minimumBytes, let changed = values.contentModificationDate, changed < cutoff {
                hits["a36-ext-bigold", default: []].append(SpaceItem(path: url.path, bytes: bytes))
            }
        }
        return hits
    }

    public static func suggestions(for drive: ExternalDrive, isCancelled: () -> Bool) -> [SpaceSuggestion] {
        suggestions(from: scan(drive.path, isCancelled: isCancelled), root: drive.path)
    }

    static func suggestions(from hits: [String: [SpaceItem]], root: String) -> [SpaceSuggestion] {
        func make(_ id: String, _ title: String, _ reason: String, path: String, needsReview: Bool) -> SpaceSuggestion? {
            guard let items = hits[id], !items.isEmpty else { return nil }
            var result = SpaceSuggestion(id: id, title: title, reason: reason, estimatedBytes: items.reduce(0) { $0 + $1.bytes },
                                         targetSection: nil, actionTitle: String(localized: "Im Finder zeigen"),
                                         finderPath: path, needsReview: needsReview)
            result.items = items.sorted { $0.bytes > $1.bytes }
            return result
        }
        return SpaceAnalysis.byRisk([
            make("a36-ext-trash", String(localized: "Papierkorb dieses Laufwerks"),
                 String(localized: "wird nie von fox_mymac geleert – im Finder leeren"), path: NSHomeDirectory() + "/.Trash", needsReview: false),
            make("a36-ext-images", String(localized: "Installer und Abbilder"),
                 String(localized: ".dmg, .pkg, .iso und .xip, meist erneut ladbar"), path: root, needsReview: true),
            make("a36-ext-bigold", String(localized: "Große, lange nicht geänderte Dateien"),
                 String(localized: "> 1 GB und seit über 365 Tagen unverändert"), path: root, needsReview: true)
        ].compactMap { $0 })
    }

    private static func allocatedSize(_ url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .totalFileAllocatedSizeKey, .fileSizeKey]
        let values = try? url.resourceValues(forKeys: keys)
        guard values?.isDirectory == true else { return Int64(values?.totalFileAllocatedSize ?? values?.fileSize ?? 0) }
        var sum: Int64 = 0
        if let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys)) {
            for case let file as URL in files {
                let item = try? file.resourceValues(forKeys: keys)
                if item?.isDirectory == false { sum += Int64(item?.totalFileAllocatedSize ?? item?.fileSize ?? 0) }
            }
        }
        return sum
    }
}
