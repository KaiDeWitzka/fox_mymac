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
    /// Der letzte Scan ist gescheitert; die Ansicht bietet dann das Protokoll an.
    var hasFailed = false

    /// Hält den laufenden osascript-Prozess, damit „Abbrechen“ ihn beenden kann.
    private let handle = ScanProcessHandle()
    private var cancelled = false

    func checkFDA() {
        fdaGranted = FileManager.default.isReadableFile(atPath: NSHomeDirectory() + "/Library/Mail")
    }

    func loadVolumes() {
        // mountedVolumeURLs wirft nicht, sondern liefert ein Optional.
        availableVolumes = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes])?
            .map(\.path)
            .filter { $0.hasPrefix("/Volumes/") } ?? []
    }

    func startScan() async {
        guard !isScanning else { return }
        checkFDA()
        isScanning = true
        cancelled = false
        hasFailed = false
        tree = nil
        if !fdaGranted { AppLog.shared.note("full scan: Full Disk Access missing, result will be incomplete") }
        volumeResults = []
        defer { isScanning = false }

        let handle = handle
        let result = await Task.detached(operation: {
            Self.runScan(command: AdminCommands.osascriptAdmin(command: AdminCommands.fullScanDataVolume), handle: handle)
        }).value
        if cancelled {
            statusMessage = String(localized: "Scan abgebrochen.")
            return
        }
        let output: String
        switch result {
        case .success(let text):
            output = text
        case .cancelledByUser:
            statusMessage = String(localized: "Scan abgebrochen: Kein Admin-Passwort eingegeben.")
            return
        case .failed(let reason):
            hasFailed = true
            statusMessage = String(localized: "Scan fehlgeschlagen: \(reason)")
            return
        }
        let entries = FullScanParsing.parseDu(output)
        guard !entries.isEmpty else {
            hasFailed = true
            AppLog.shared.note("full scan: output not recognized, \(output.utf8.count) bytes")
            statusMessage = String(localized: "Scan fehlgeschlagen: Es kamen keine Messwerte zurück.")
            return
        }
        let ownHome = "/System/Volumes/Data/Users/" + NSHomeDirectory().split(separator: "/").last.map(String.init)!
        let aggregated = FullScanParsing.aggregateOtherUsers(entries, ownHome: ownHome)
        tree = FullScanParsing.tree(from: aggregated, root: "/System/Volumes/Data", maxDepth: 3)
        statusMessage = String(localized: "Scan fertig: \(aggregated.count) Einträge.")

        if includeExternals {
            let mounted = availableVolumes
            for volume in selectedVolumes where FullScanParsing.isAllowedVolume(volume, mountedVolumes: mounted) {
                if cancelled { break }
                statusMessage = String(localized: "Scanne \(volume) …")
                let call = AdminCommands.osascriptDu(volumePath: volume)
                let out = await Task.detached(operation: { Self.runScan(command: call, handle: handle) }).value
                if !cancelled, case .success(let out) = out {
                    volumeResults.append((URL(fileURLWithPath: volume).lastPathComponent,
                                           FullScanParsing.tree(from: FullScanParsing.parseDu(out), root: volume, maxDepth: 3)))
                }
            }
            statusMessage = cancelled ? String(localized: "Scan abgebrochen.") : String(localized: "Scan fertig (inkl. externe Laufwerke).")
        }
    }

    /// Beendet osascript und verwirft das Ergebnis. Hinweis: Ein bereits mit Admin-Rechten
    /// laufendes `du` kann als normaler Benutzer nicht beendet werden; es misst nur und endet von selbst.
    func cancel() {
        cancelled = true
        handle.terminate()
    }

    /// Führt osascript mit Admin aus. Das Ergebnis bleibt im Speicher.
    nonisolated private static func runScan(command: (path: String, arguments: [String]), handle: ScanProcessHandle) -> AdminCallResult {
        let result = ShellRunner.execute(command.path, command.arguments, onStart: { handle.set($0) })
        handle.set(nil)
        let evaluated = AdminCallResult.evaluate(output: result.output, errorOutput: result.errorOutput, exitStatus: result.exitStatus)
        if evaluated == .cancelledByUser {
            AppLog.shared.note("full scan: password dialog cancelled")
        } else {
            AppLog.shared.command("admin full scan", exitStatus: result.exitStatus, seconds: result.seconds, error: result.errorOutput)
        }
        return evaluated
    }
}

/// Thread-sicherer Halter für den laufenden Prozess (Zugriff aus Task.detached und MainActor).
final class ScanProcessHandle: @unchecked Sendable {
    private let lock = NSLock()
    private var process: Process?

    func set(_ process: Process?) {
        lock.lock(); defer { lock.unlock() }
        self.process = process
    }

    func terminate() {
        lock.lock(); defer { lock.unlock() }
        if process?.isRunning == true { process?.terminate() }
    }
}
