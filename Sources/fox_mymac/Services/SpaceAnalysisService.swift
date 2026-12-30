import Foundation
import Observation
import FoxMymacCore

/// A36: misst (nur lesend) und leitet Vorschläge über SpaceAnalysis (FoxMymacCore) ab.
@MainActor
@Observable
final class SpaceAnalysisService {
    var suggestions: [SpaceSuggestion] = []
    /// Richtet sich immer nach dem aktuellen Ziel, auch wenn es nach der Analyse geändert wird.
    var planned: [SpaceSuggestion] { SpaceAnalysis.plan(suggestions, targetBytes: targetBytes).selected }
    var targetGB = ""
    var isAnalyzing = false
    /// Externe Laufwerke zur Auswahl; Time-Machine-Laufwerke stehen nur mit Namen in `backupDrives`.
    var drives: [ExternalDrive] = []
    var backupDrives: [String] = []
    /// Pfad des gewählten Laufwerks, `nil` = eigener Benutzerordner. Ergebnisse gelten nur dafür.
    var selectedDrive: String? {
        didSet {
            guard selectedDrive != oldValue else { return }
            suggestions = []
            statusMessage = ""
        }
    }
    private var measuring: Task<[SpaceSuggestion], Never>?
    var statusMessage = ""

    var targetBytes: Int64? {
        guard let gb = Int64(targetGB.trimmingCharacters(in: .whitespaces)), gb > 0 else { return nil }
        return gb * SpaceAnalysis.gb
    }

    func loadDrives() async {
        let found = await Task.detached { ExternalDrives.available() }.value
        drives = found.usable
        backupDrives = found.backups
        // Während der Messung bleibt die Auswahl stehen; `analyze` meldet dann, dass nichts lesbar war.
        if !isAnalyzing, let path = selectedDrive, !drives.contains(where: { $0.path == path }) { selectedDrive = nil }
    }

    func cancel() { measuring?.cancel() }

    func analyze() async {
        guard !isAnalyzing else { return }
        isAnalyzing = true
        statusMessage = String(localized: "Speicher wird analysiert …")
        defer { isAnalyzing = false }

        let drive = drives.first { $0.path == selectedDrive }
        if let drive, await Task.detached(operation: { DiskAccess.isDenied(volume: drive.path) }).value {
            suggestions = []
            statusMessage = String(localized: "macOS verweigert den Zugriff auf dieses Laufwerk.")
            return
        }
        let task = Task.detached { () -> [SpaceSuggestion] in
            if let drive { return ExternalDrives.suggestions(for: drive, isCancelled: { Task.isCancelled }) }
            return SpaceAnalysis.suggestions(from: Self.measure())
        }
        measuring = task
        let found = await task.value
        measuring = nil
        if task.isCancelled {
            statusMessage = String(localized: "Analyse abgebrochen.")
            return
        }
        suggestions = found
        let sum = suggestions.reduce(0) { $0 + $1.estimatedBytes }
        statusMessage = suggestions.isEmpty
            ? String(localized: "Keine Vorschläge.")
            : String(localized: "\(suggestions.count) Vorschläge, gesamt \(ByteCountFormatter.string(fromByteCount: sum, countStyle: .file)).")
    }

    /// Misst ohne Admin: Katalog-Wurzeln, Downloads, Papierkorb, große alte Dateien, Logs, tmutil.
    nonisolated private static func measure() -> SpaceAnalysisInput {
        let home = NSHomeDirectory()
        let fm = FileManager.default

        func rootSize(_ path: String) -> Int64 {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else { return 0 }
            return DirectorySizer.size(at: URL(fileURLWithPath: path))
        }

        var hits: [String: [SpaceItem]] = [:]

        /// Misst Ordner, merkt sie als Fundstellen und gibt die Summe zurück.
        func measureRoots(_ id: String, _ paths: [String]) -> Int64 {
            let found = paths.map { SpaceItem(path: $0, bytes: rootSize($0)) }.filter { $0.bytes > 0 }
            hits[id, default: []] += found
            return found.reduce(0) { $0 + $1.bytes }
        }

        /// Merkt die direkten Inhalte eines Ordners als Fundstellen und gibt die Summe zurück.
        func measureContents(_ id: String, _ path: String) -> Int64 {
            let children = (try? fm.contentsOfDirectory(at: URL(fileURLWithPath: path), includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey], options: [.skipsHiddenFiles])) ?? []
            let found = children.map { child -> SpaceItem in
                let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
                let bytes = values?.isDirectory == true ? DirectorySizer.size(at: child) : Int64(values?.fileSize ?? 0)
                return SpaceItem(path: child.path, bytes: bytes)
            }.filter { $0.bytes > 0 }
            hits[id, default: []] += found
            return found.reduce(0) { $0 + $1.bytes }
        }

        let archives = measureContents("a36-archives", home + "/Library/Developer/Xcode/Archives")
        let xcode = measureRoots("a36-xcode", [
            home + "/Library/Developer/Xcode/DerivedData",
            home + "/Library/Developer/Xcode/iOS DeviceSupport",
            home + "/Library/Developer/CoreSimulator/Caches"
        ])
        let caches = measureRoots("a36-caches", [
            home + "/Library/Caches/Homebrew",
            home + "/Library/Caches/pip",
            home + "/Library/Caches/org.swift.swiftpm",
            home + "/.npm",
            home + "/.cache/uv",
            home + "/.cache/pre-commit"
        ])

        // Backups: Größe + Alter des ältesten Backups
        var backupBytes: Int64 = 0
        var oldestBackupAgeDays = 0
        let backupDir = home + "/Library/Application Support/MobileSync/Backup"
        if let items = try? fm.contentsOfDirectory(atPath: backupDir) {
            for item in items {
                guard let date = (try? fm.attributesOfItem(atPath: backupDir + "/" + item)[.modificationDate]) as? Date,
                      let age = Calendar.current.dateComponents([.day], from: date, to: Date()).day,
                      age > SpaceAnalysis.oldBackupDays else { continue }
                // Neuere Backups zählen nicht zur Ersparnis.
                backupBytes += measureRoots("a36-backups", [backupDir + "/" + item])
                oldestBackupAgeDays = max(oldestBackupAgeDays, age)
            }
        }

        // Downloads: älter als 90 Tage + Installer (.dmg/.pkg) bereits installierter Apps
        var oldDownloads: Int64 = 0
        var installerBytes: Int64 = 0
        let cutoff90 = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        let downloadsDir = home + "/Downloads"
        if let items = try? fm.contentsOfDirectory(at: URL(fileURLWithPath: downloadsDir), includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]) {
            let installed = (try? fm.contentsOfDirectory(atPath: "/Applications")) ?? []
            for item in items {
                let values = try? item.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let size = Int64(values?.fileSize ?? 0)
                if let date = values?.contentModificationDate, date < cutoff90 {
                    oldDownloads += size
                    if size > 0 { hits["a36-downloads", default: []].append(SpaceItem(path: item.path, bytes: size)) }
                }
                let ext = item.pathExtension.lowercased()
                if ext == "dmg" || ext == "pkg" {
                    let appName = item.deletingPathExtension().lastPathComponent + ".app"
                    if installed.contains(appName) {
                        installerBytes += size
                        hits["a36-installer", default: []].append(SpaceItem(path: item.path, bytes: size))
                    }
                }
            }
        }

        // Große, lange nicht geöffnete Dateien im Home (ohne Library, ohne Ausschlüsse)
        var bigOld: Int64 = 0
        let cutoff365 = Calendar.current.date(byAdding: .day, value: -365, to: Date()) ?? Date()
        let topDirs = ["Documents", "Desktop", "Movies", "Music", "Pictures", "Downloads"].map { home + "/" + $0 }
        for dir in topDirs {
            guard let enumerator = fm.enumerator(at: URL(fileURLWithPath: dir), includingPropertiesForKeys: [.fileSizeKey, .contentAccessDateKey, .isDirectoryKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
            for case let file as URL in enumerator {
                let values = try? file.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentAccessDateKey])
                guard values?.isDirectory == false,
                      let size = values?.fileSize, size > SpaceAnalysis.gb,
                      let accessed = values?.contentAccessDate, accessed < cutoff365,
                      !SpaceAnalysis.isExcludedFromLargeFiles(path: file.path, isCloudOnly: false) else { continue }
                bigOld += Int64(size)
                hits["a36-bigold", default: []].append(SpaceItem(path: file.path, bytes: Int64(size)))
            }
        }

        let trash = measureContents("a36-trash", home + "/.Trash")
        let logs = measureContents("a36-logs", home + "/Library/Logs")
        let snapshots = SpaceAnalysis.snapshotCount(
            fromTmutil: ShellRunner.run("/usr/bin/tmutil", ["listlocalsnapshots", "/"])
        )

        var input = SpaceAnalysisInput(
            xcodeBytes: xcode, archiveBytes: archives, cacheBytes: caches,
            backupBytes: backupBytes, oldestBackupAgeDays: oldestBackupAgeDays,
            oldDownloadsBytes: oldDownloads, installerBytes: installerBytes,
            bigOldFilesBytes: bigOld, trashBytes: trash, logsBytes: logs,
            localSnapshotsCount: snapshots
        )
        input.items = hits
        return SpaceAnalysis.withoutDuplicates(input)
    }
}
