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
    var latestBackup = ""
    var battery: (cycles: Int, health: String, conditionPercent: Int)?
    var hasBattery = false
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = String(localized: "Diagnose läuft …")

        let result = await Task.detached {
            (
                ShellRunner.run("/usr/sbin/diskutil", ["info", "disk0"]).flatMap(DiagnosticsParsing.smartStatus(fromDiskutilInfo:)) ?? String(localized: "unbekannt"),
                ShellRunner.run("/usr/sbin/diskutil", ["verifyVolume", "/"]).map { (DiagnosticsParsing.verifyVolumeSucceeded(from: $0), $0) } ?? (false, ""),
                Self.crashReports(),
                ShellRunner.run("/usr/bin/tmutil", ["latestbackup"]).map(DiagnosticsParsing.latestBackupPath(fromTmutil:)) ?? nil,
                ShellRunner.run("/usr/sbin/system_profiler", ["SPPowerDataType", "-json"]).flatMap(DiagnosticsParsing.batteryInfo(fromProfilerJSON:))
            )
        }.value

        smartStatus = result.0
        if result.0 == String(localized: "unbekannt") { AppLog.shared.note("SMART status: output not recognized") }
        if !result.1.0 { AppLog.shared.note("startup volume check: no success reported") }
        volumeCheckOK = result.1.0
        volumeCheckMessage = result.1.1
        crashSummary = result.2
        latestBackup = result.3 ?? String(localized: "kein Backup gefunden")
        battery = result.4
        hasBattery = result.4 != nil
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
