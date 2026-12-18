import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class SleepService {
    var blockers: [String] = []
    var events: [String] = []
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = "Lese Ruhezustand …"
        let result = await Task.detached {
            (
                ShellRunner.run("/usr/sbin/pmset", ["-g", "assertions"]).map(SleepParsing.activeBlockers(fromAssertions:)) ?? [],
                ShellRunner.run("/usr/sbin/pmset", ["-g", "log"]).map { SleepParsing.recentEvents(fromLog: $0) } ?? []
            )
        }.value
        blockers = result.0
        events = result.1
        statusMessage = blockers.isEmpty ? "Aktuell keine Sleep-Blocker." : "\(blockers.count) aktive(r) Sleep-Blocker."
    }
}

@MainActor
@Observable
final class MaintenanceService {
    var statusMessage = ""
    var isRunning = false

    func runRebuildLaunchServices() {
        run(MaintenanceCommands.rebuildLaunchServices(), name: "LaunchServices neu aufgebaut")
    }

    func runResetQuickLook() {
        run(MaintenanceCommands.resetQuickLookCache(), name: "QuickLook-Cache zurückgesetzt")
    }

    func runRestartFinderDock() {
        let cmds = MaintenanceCommands.restartFinderDock()
        isRunning = true
        defer { isRunning = false }
        for cmd in cmds {
            _ = ShellRunner.run(cmd.path, cmd.arguments)
        }
        statusMessage = "Finder, Dock und Menüleiste neu gestartet."
    }

    /// E33 (Admin): DNS-Cache leeren – feste Konstante, osascript mit Admin-Abfrage.
    func runFlushDNSCache() {
        runAdmin(AdminCommands.flushDNSCache, name: "DNS-Cache geleert")
    }

    /// E34 (Admin): Spotlight neu indizieren – dauert lange, belastet das System.
    func runReindexSpotlight() {
        runAdmin(AdminCommands.reindexSpotlight, name: "Spotlight-Neuaufbau gestartet (dauert)")
    }

    private func runAdmin(_ command: String, name: String) {
        isRunning = true
        defer { isRunning = false }
        let call = AdminCommands.osascriptAdmin(command: command)
        if ShellRunner.run(call.path, call.arguments) != nil {
            statusMessage = name
        } else {
            statusMessage = "\(name) – abgebrochen oder fehlgeschlagen."
        }
    }

    private func run(_ command: (path: String, arguments: [String]), name: String) {
        isRunning = true
        defer { isRunning = false }
        if ShellRunner.run(command.path, command.arguments) != nil || command.arguments.contains("-kill") {
            statusMessage = name
        } else {
            statusMessage = "\(name) – Befehl fehlgeschlagen."
        }
    }
}
