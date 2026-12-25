import Foundation
import Observation
import FoxMymacCore

/// A36: misst (nur lesend) und leitet Vorschläge über SpaceAnalysis (FoxMymacCore) ab.
@MainActor
@Observable
final class SpaceAnalysisService {
    var suggestions: [SpaceSuggestion] = []
    var planned: [SpaceSuggestion] = []
    var targetGB = ""
    var isAnalyzing = false
    var statusMessage = ""

    var targetBytes: Int64? {
        guard let gb = Int64(targetGB.trimmingCharacters(in: .whitespaces)), gb > 0 else { return nil }
        return gb * SpaceAnalysis.gb
    }

    func analyze() async {
        guard !isAnalyzing else { return }
        isAnalyzing = true
        statusMessage = "Speicher wird analysiert …"
        defer { isAnalyzing = false }

        let input = await Task.detached {
            Self.measure()
        }.value
        suggestions = SpaceAnalysis.suggestions(from: input)
        let plan = SpaceAnalysis.plan(suggestions, targetBytes: targetBytes)
        planned = plan.selected
        let sum = plan.selected.reduce(0) { $0 + $1.estimatedBytes }
        if let target = targetBytes {
            statusMessage = plan.selected.isEmpty
                ? "Keine Vorschläge."
                : "Mit \(plan.selected.count) Schritten etwa \(ByteCountFormatter.string(fromByteCount: sum, countStyle: .file)) frei (Ziel: \(ByteCountFormatter.string(fromByteCount: target, countStyle: .file)))."
        } else {
            statusMessage = "\(suggestions.count) Vorschläge, gesamt \(ByteCountFormatter.string(fromByteCount: suggestions.reduce(0) { $0 + $1.estimatedBytes }, countStyle: .file))."
        }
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

        let archives = rootSize(home + "/Library/Developer/Xcode/Archives")
        let xcode = rootSize(home + "/Library/Developer/Xcode/DerivedData")
            + rootSize(home + "/Library/Developer/Xcode/iOS DeviceSupport")
            + rootSize(home + "/Library/Developer/CoreSimulator/Caches")
        let caches = rootSize(home + "/Library/Caches/Homebrew")
            + rootSize(home + "/Library/Caches/pip")
            + rootSize(home + "/Library/Caches/org.swift.swiftpm")
            + rootSize(home + "/.npm")
            + rootSize(home + "/.cache/uv")
            + rootSize(home + "/.cache/pre-commit")

        // Backups: Größe + Alter des ältesten Backups
        var backupBytes: Int64 = 0
        var oldestBackupAgeDays = 0
        let backupDir = home + "/Library/Application Support/MobileSync/Backup"
        if let items = try? fm.contentsOfDirectory(atPath: backupDir) {
            for item in items {
                backupBytes += rootSize(backupDir + "/" + item)
                if let date = (try? fm.attributesOfItem(atPath: backupDir + "/" + item)[.modificationDate]) as? Date {
                    oldestBackupAgeDays = max(oldestBackupAgeDays, Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 0)
                }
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
                }
                let ext = item.pathExtension.lowercased()
                if ext == "dmg" || ext == "pkg" {
                    let appName = item.deletingPathExtension().lastPathComponent + ".app"
                    if installed.contains(appName) { installerBytes += size }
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
            }
        }

        let trash = rootSize(home + "/.Trash")
        let logs = rootSize(home + "/Library/Logs")
        let snapshots = ShellRunner.run("/usr/bin/tmutil", ["listlocalsnapshots", "/"])?
            .split(separator: "\n").filter { !$0.isEmpty }.count ?? 0

        return SpaceAnalysisInput(
            xcodeBytes: xcode, archiveBytes: archives, cacheBytes: caches,
            backupBytes: backupBytes, oldestBackupAgeDays: oldestBackupAgeDays,
            oldDownloadsBytes: oldDownloads, installerBytes: installerBytes,
            bigOldFilesBytes: bigOld, trashBytes: trash, logsBytes: logs,
            localSnapshotsCount: snapshots
        )
    }
}
