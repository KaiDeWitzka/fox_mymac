import Foundation
import Observation
import FoxMymacCore

/// Ergebnis für ein Laufwerk.
struct VolumeScan: Identifiable {
    let name: String
    let isInternal: Bool
    let tree: DuTreeNode
    var id: String { tree.path }
}

/// A37: Komplett-Scan, nur messen. Admin nur für den du-Befehl, Ergebnis nur im Speicher.
@MainActor
@Observable
final class FullScanService {
    var isScanning = false
    var statusMessage = ""
    var results: [VolumeScan] = []
    var includeExternals = false
    var availableVolumes: [String] = []
    var selectedVolumes: Set<String> = []
    var fdaGranted = false
    /// Gewählte Laufwerke, die macOS der App verweigert.
    var deniedVolumes: Set<String> = []
    /// Der letzte Scan ist gescheitert; die Ansicht bietet dann das Protokoll an.
    var hasFailed = false

    /// Hält den laufenden osascript-Prozess, damit „Abbrechen“ ihn beenden kann.
    private let handle = ScanProcessHandle()
    private var cancelled = false

    func checkFDA() {
        fdaGranted = DiskAccess.hasFullAccess()
    }

    func loadVolumes() {
        // mountedVolumeURLs wirft nicht, sondern liefert ein Optional.
        availableVolumes = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes])?
            .map(\.path)
            .filter { $0.hasPrefix("/Volumes/") } ?? []
    }

    /// Wählt ein Laufwerk und prüft gleich den Zugriff, damit das vor dem Scan auffällt.
    func select(_ volume: String, _ isOn: Bool) {
        if isOn { selectedVolumes.insert(volume) } else { selectedVolumes.remove(volume) }
        deniedVolumes.remove(volume)
        guard isOn else { return }
        Task {
            let denied = await Task.detached { DiskAccess.isDenied(volume: volume) }.value
            if denied && selectedVolumes.contains(volume) { deniedVolumes.insert(volume) }
        }
    }

    func startScan() async {
        guard !isScanning else { return }
        checkFDA()
        isScanning = true
        cancelled = false
        hasFailed = false
        if !fdaGranted { AppLog.shared.note("full scan: Full Disk Access missing, result will be incomplete") }
        results = []
        statusMessage = String(localized: "Scan läuft. Je nach Laufwerk dauert das einige Minuten.")
        let mounted = availableVolumes
        let volumes = includeExternals
            ? selectedVolumes.sorted().filter { FullScanParsing.isAllowedVolume($0, mountedVolumes: mounted) }
            : []
        defer { isScanning = false }

        let handle = handle
        let result = await Task.detached(operation: {
            Self.runScan(command: AdminCommands.fullScan(volumes: volumes), handle: handle)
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
        let root = "/System/Volumes/Data"
        let own = FullScanParsing.aggregateOtherUsers(FullScanParsing.entries(entries, under: root), ownHome: root + NSHomeDirectory())
        if let tree = FullScanParsing.tree(from: own, root: root) {
            results.append(VolumeScan(name: String(localized: "Dieser Mac"), isInternal: true, tree: tree))
        }
        var unread: [String] = []
        var denied: Set<String> = []
        for volume in volumes {
            let name = URL(fileURLWithPath: volume).lastPathComponent
            if let tree = FullScanParsing.tree(from: FullScanParsing.entries(entries, under: volume), root: volume) {
                results.append(VolumeScan(name: name, isInternal: false, tree: tree))
            } else {
                unread.append(name)
                if await Task.detached(operation: { DiskAccess.isDenied(volume: volume) }).value { denied.insert(volume) }
            }
        }
        deniedVolumes = denied
        hasFailed = !unread.isEmpty
        if !unread.isEmpty { AppLog.shared.note("full scan: \(unread.count) external volume(s) without result, \(denied.count) denied by macOS") }
        statusMessage = unread.isEmpty
            ? String(localized: "Scan fertig.")
            : String(localized: "Scan fertig, aber nicht lesbar: \(unread.joined(separator: ", "))")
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
