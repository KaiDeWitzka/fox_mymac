import Foundation
import Observation
import FoxMymacCore

/// W17: Verdachts-Check D30–D33 – nur lesend, keine Netzanfragen.
@MainActor
@Observable
final class SuspicionService {
    var items: [Suspicion] = []
    var isLoading = false
    var statusMessage = ""

    func load(launchAgents: [LaunchAgentEntry]) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = String(localized: "Verdachts-Check läuft …")

        let result = await Task.detached {
            Self.measure(launchAgents: launchAgents)
        }.value
        items = result
        statusMessage = result.isEmpty
            ? String(localized: "Keine Auffälligkeiten gefunden.")
            : String(localized: "\(result.count) verdächtige Einträge – nur lesend, nichts wurde geändert.")
    }

    nonisolated private static func measure(launchAgents: [LaunchAgentEntry]) -> [Suspicion] {
        // D30: User-Crontab + System-Periodic (nur auflisten)
        let crontab = ShellRunner.run("/usr/bin/crontab", ["-l"]) ?? ""
        let cronEntries = SuspicionScan.parseCrontab(crontab)

        // D31: Quarantäne-Attribute in ~/Downloads (begrenzt auf 300 Dateien)
        var quarantined: [(name: String, path: String)] = []
        let downloads = NSHomeDirectory() + "/Downloads"
        if let files = try? FileManager.default.contentsOfDirectory(atPath: downloads).prefix(300) {
            for file in files {
                let path = downloads + "/" + file
                let xattr = ShellRunner.run("/usr/bin/xattr", ["-l", path]) ?? ""
                if SuspicionScan.isQuarantined(xattrOutput: xattr) {
                    quarantined.append((file, path))
                }
            }
        }

        // D32: unsignierte Start-Agents (codesign pro Programm, nur lesend)
        var unsigned: [(name: String, path: String)] = []
        for agent in launchAgents {
            guard let program = agent.program, agent.programExists == true else { continue }
            let result = ShellRunner.runWithStatus("/usr/bin/codesign", ["-dv", program])
            let level = SuspicionScan.signatureLevel(codesignOutput: result.output ?? "", exitStatus: result.exitStatus)
            if level == .unsigned || level == .adhoc {
                unsigned.append((agent.label, agent.path))
            }
        }

        return SuspicionScan.build(cronEntries: cronEntries, quarantinedDownloads: quarantined, unsignedAgents: unsigned)
    }
}
