import Foundation
import Observation
import FoxMymacCore

/// A37: Komplett-Scan, nur messen. Admin nur für den du-Befehl, Ergebnis nur im Speicher.
@MainActor
@Observable
final class FullScanService {
    var isScanning = false
    var statusMessage = ""
    var tree: DuTreeNode?
    var includeExternals = false
    var availableVolumes: [String] = []
    var selectedVolumes: Set<String> = []
    var volumeResults: [(name: String, tree: DuTreeNode?)] = []
    var fdaGranted = false

    private var process: Process?

    func checkFDA() {
        fdaGranted = FileManager.default.isReadableFile(atPath: NSHomeDirectory() + "/Library/Mail")
    }

    func loadVolumes() {
        availableVolumes = (try? FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]))?
            .map(\.path)
            .filter { $0.hasPrefix("/Volumes/") } ?? []
    }

    func startScan() async {
        guard !isScanning else { return }
        checkFDA()
        isScanning = true
        tree = nil
        volumeResults = []
        defer { isScanning = false }

        let result = await Task.detached {
            Self.runScan(command: AdminCommands.osascriptAdmin(command: AdminCommands.fullScanDataVolume), volumePath: nil)
        }.value
        guard let result else {
            statusMessage = "Scan abgebrochen oder fehlgeschlagen."
            return
        }
        let ownHome = "/System/Volumes/Data/Users/" + NSHomeDirectory().split(separator: "/").last.map(String.init)!
        let aggregated = FullScanParsing.aggregateOtherUsers(FullScanParsing.parseDu(result), ownHome: ownHome)
        tree = FullScanParsing.tree(from: aggregated, root: "/System/Volumes/Data", maxDepth: 3)
        statusMessage = "Scan fertig: \(aggregated.count) Einträge."

        if includeExternals {
            let mounted = availableVolumes
            for volume in selectedVolumes where FullScanParsing.isAllowedVolume(volume, mountedVolumes: mounted) {
                statusMessage = "Scanne \(volume) …"
                let call = AdminCommands.osascriptDu(volumePath: volume)
                if let out = await Task.detached { Self.runScan(command: call, volumePath: volume) }.value {
                    volumeResults.append((URL(fileURLWithPath: volume).lastPathComponent,
                                           FullScanParsing.tree(from: FullScanParsing.parseDu(out), root: volume, maxDepth: 3)))
                }
            }
            statusMessage = "Scan fertig (inkl. externe Laufwerke)."
        }
    }

    func cancel() {
        process?.terminate()
    }

    /// Führt osascript mit Admin aus, du-Ausgabe landet in einer Temp-Datei (0600), wird gelesen und gelöscht.
    nonisolated private static func runScan(command: (path: String, arguments: [String]), volumePath: String?) -> String? {
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("fox_mymac-scan-\(UUID().uuidString).txt")
        FileManager.default.createFile(atPath: temp.path, contents: nil, attributes: [.posixPermissions: 0o600])
        defer { try? FileManager.default.removeItem(at: temp) }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: command.path)
        process.arguments = command.arguments
        let out = Pipe()
        process.standardOutput = out
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        try? data.write(to: temp)
        guard let fileData = try? Data(contentsOf: temp) else { return nil }
        return String(data: fileData, encoding: .utf8)
    }
}
