import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class DiagnosticsService {
    var smartStatus = ""
    var volumeCheckOK: Bool?
    var volumeCheckMessage = ""
    var crashSummary: [(app: String, count: Int, latest: String)] = []
    /// `nil`, solange noch nicht geprüft.
    var backup: BackupState?
    /// iPhone- und iPad-Backups aus dem Finder.
    var deviceBackups: DeviceBackups?
    /// Das Backup-Laufwerk fehlt; die Ansicht fragt vor der Diagnose nach.
    var waitsForDrive = false
    private var askedForDrive = false
    var battery: (cycles: Int, health: String, conditionPercent: Int?)?
    var hasBattery = false
    var isLoading = false
    var statusMessage = ""

    /// Prüft zuerst das Backup-Laufwerk. Fehlt es, wartet die Diagnose einmal je App-Start auf die
    /// Entscheidung: anschließen oder ohne Laufwerk weitermachen.
    func start() async {
        guard !isLoading else { return }
        await checkBackup()
        if case .notConnected = backup, !askedForDrive {
            askedForDrive = true
            waitsForDrive = true
        } else {
            await load()
        }
    }

    /// Nach dem Anschließen: weiter nur, wenn das Laufwerk jetzt da ist.
    func retryDrive() async {
        await checkBackup()
        if case .notConnected = backup { return }
        await load()
    }

    /// Auch für „Alles prüfen“ in der Übersicht.
    func checkBackup() async {
        deviceBackups = await Task.detached { DeviceBackups.check() }.value
        backup = await Task.detached { BackupParsing.check() }.value
        if case .notConnected = backup { return }
        waitsForDrive = false
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        waitsForDrive = false
        defer { isLoading = false }
        statusMessage = String(localized: "Diagnose läuft …")

        let result = await Task.detached {
            (
                ShellRunner.run("/usr/sbin/diskutil", ["info", "disk0"]).flatMap(DiagnosticsParsing.smartStatus(fromDiskutilInfo:)) ?? String(localized: "unbekannt"),
                ShellRunner.run("/usr/sbin/diskutil", ["verifyVolume", "/"]).map { (DiagnosticsParsing.verifyVolumeSucceeded(from: $0), $0) } ?? (false, ""),
                Self.crashReports(),
                ShellRunner.run("/usr/sbin/system_profiler", ["SPPowerDataType", "-json"]).flatMap(DiagnosticsParsing.batteryInfo(fromProfilerJSON:))
            )
        }.value

        smartStatus = result.0
        if result.0 == String(localized: "unbekannt") { AppLog.shared.note("SMART status: output not recognized") }
        if !result.1.0 { AppLog.shared.note("startup volume check: no success reported") }
        volumeCheckOK = result.1.0
        volumeCheckMessage = result.1.1
        crashSummary = result.2
        battery = result.3
        hasBattery = result.3 != nil
        statusMessage = String(localized: "Diagnose abgeschlossen.")
    }

    nonisolated private static func crashReports() -> [(app: String, count: Int, latest: String)] {
        let fm = FileManager.default
        let dirs = [
            URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Logs/DiagnosticReports", isDirectory: true),
            URL(fileURLWithPath: "/Library/Logs/DiagnosticReports")
        ]
        var names: [String] = []
        for dir in dirs {
            if let files = try? fm.contentsOfDirectory(atPath: dir.path) {
                names.append(contentsOf: files.filter { $0.hasSuffix(".ips") || $0.hasSuffix(".panic") })
            }
        }
        return DiagnosticsParsing.crashReportSummary(from: names)
    }
}
