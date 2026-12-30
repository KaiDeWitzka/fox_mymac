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
        let root = "/System/Volumes/Data"
        let own = FullScanParsing.aggregateOtherUsers(entries, ownHome: root + NSHomeDirectory())
        if let tree = FullScanParsing.tree(from: own, root: root) {
            results.append(VolumeScan(name: String(localized: "Dieser Mac"), isInternal: true, tree: tree))
        }
        var unread: [String] = []
        for volume in volumes {
            let name = URL(fileURLWithPath: volume).lastPathComponent
            statusMessage = String(localized: "Scanne \(name) …")
            let scan = await Task.detached(operation: { Self.scanExternal(volume, handle: handle) }).value
            if cancelled {
                statusMessage = String(localized: "Scan abgebrochen.")
                return
            }
            if let tree = scan.tree {
                results.append(VolumeScan(name: name, isInternal: false, tree: tree))
            } else {
                unread.append(scan.reason.map { "\(name) (\($0))" } ?? name)
                if await Task.detached(operation: { DiskAccess.isDenied(volume: volume) }).value { deniedVolumes.insert(volume) }
            }
        }
        hasFailed = !unread.isEmpty
        statusMessage = unread.isEmpty
            ? String(localized: "Scan fertig.")
            : String(localized: "Scan fertig, aber nicht lesbar: \(unread.joined(separator: ", "))")
    }

    /// Misst ein externes Laufwerk zuerst als normaler Benutzer. Kommen dabei keine Messwerte zurück
    /// (z. B. verweigert macOS den Plattenzugriff), gibt es genau einen Retry mit Admin-Rechten
    /// (osascript, Pfad nur als argv). `du` meldet schon bei einem gesperrten Ordner Exit-Code 1;
    /// gescheitert ist der Scan nur ohne Messwerte.
    nonisolated private static func scanExternal(_ volume: String, handle: ScanProcessHandle) -> (tree: DuTreeNode?, reason: String?) {
        let user = AdminCommands.duExternal(volume: volume)
        let first = ShellRunner.execute(user.path, user.arguments, onStart: { handle.set($0) })
        handle.set(nil)
        if !FullScanParsing.parseDu(first.output).isEmpty {
            return finishExternal(volume, result: first, viaAdmin: false)
        }
        let admin = AdminCommands.duExternalAdmin(volume: volume)
        let second = ShellRunner.execute(admin.path, admin.arguments, onStart: { handle.set($0) })
        handle.set(nil)
        return finishExternal(volume, result: second, viaAdmin: true, fallbackReason: FullScanParsing.failureReason(fromDuErrors: first.errorOutput))
    }

    nonisolated private static func finishExternal(_ volume: String, result: CommandResult, viaAdmin: Bool, fallbackReason: String? = nil) -> (tree: DuTreeNode?, reason: String?) {
        let tree = FullScanParsing.tree(from: FullScanParsing.parseDu(result.output), root: volume)
        let reason = FullScanParsing.failureReason(fromDuErrors: result.errorOutput) ?? (tree == nil ? fallbackReason : nil)
        let unreadable = result.errorOutput.split(separator: "\n").count
        let seconds = String(format: "%.0f", result.seconds)
        if tree == nil {
            AppLog.shared.command("external volume scan\(viaAdmin ? " (admin)" : "")", exitStatus: result.exitStatus, seconds: result.seconds, error: reason ?? "no output")
        } else {
            AppLog.shared.summary("external volume scan\(viaAdmin ? " (admin)" : ""): \(seconds) s, \(unreadable) folders not readable\(reason.map { " (\($0))" } ?? "")")
        }
        return (tree, reason)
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
