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
        statusMessage = String(localized: "Lese Ruhezustand …")
        let result = await Task.detached {
            (
                ShellRunner.run(SleepParsing.pmsetPath, ["-g", "assertions"]).map(SleepParsing.activeBlockers(fromAssertions:)) ?? [],
                ShellRunner.run(SleepParsing.pmsetPath, ["-g", "log"]).map { SleepParsing.recentEvents(fromLog: $0) } ?? []
            )
        }.value
        blockers = result.0
        events = result.1
        statusMessage = blockers.isEmpty ? String(localized: "Aktuell keine Sleep-Blocker.") : String(localized: "\(blockers.count) aktive(r) Sleep-Blocker.")
    }
}

@MainActor
@Observable
final class MaintenanceService {
    var statusMessage = ""
    var isRunning = false
    /// Die letzte Aktion ist gescheitert; die Ansicht bietet dann das Protokoll an.
    var hasFailed = false

    func runRebuildLaunchServices() {
        run(MaintenanceCommands.rebuildLaunchServices(), name: String(localized: "LaunchServices neu aufgebaut"))
    }

    func runResetQuickLook() {
        run(MaintenanceCommands.resetQuickLookCache(), name: String(localized: "QuickLook-Cache zurückgesetzt"))
    }

    func runRestartFinderDock() {
        let cmds = MaintenanceCommands.restartFinderDock()
        isRunning = true
        defer { isRunning = false }
        for cmd in cmds {
            _ = ShellRunner.run(cmd.path, cmd.arguments)
        }
        hasFailed = false
        statusMessage = String(localized: "Finder, Dock und Menüleiste neu gestartet.")
    }

    /// E33 (Admin): DNS-Cache leeren – feste Konstante, osascript mit Admin-Abfrage.
    func runFlushDNSCache() {
        runAdmin(AdminCommands.flushDNSCache, label: "admin flush DNS cache", name: String(localized: "DNS-Cache geleert"))
    }

    /// E34 (Admin): Spotlight neu indizieren – dauert lange, belastet das System.
    func runReindexSpotlight() {
        runAdmin(AdminCommands.reindexSpotlight, label: "admin rebuild Spotlight index", name: String(localized: "Spotlight-Neuaufbau gestartet (dauert)"))
    }

    private func runAdmin(_ command: String, label: String, name: String) {
        isRunning = true
        defer { isRunning = false }
        let call = AdminCommands.osascriptAdmin(command: command)
        if ShellRunner.run(call.path, call.arguments, label: label) != nil {
            hasFailed = false
            statusMessage = name
        } else {
            hasFailed = true
            statusMessage = String(localized: "\(name) – abgebrochen oder fehlgeschlagen.")
        }
    }

    private func run(_ command: (path: String, arguments: [String]), name: String) {
        isRunning = true
        defer { isRunning = false }
        if ShellRunner.run(command.path, command.arguments) != nil || command.arguments.contains("-kill") {
            hasFailed = false
            statusMessage = name
        } else {
            hasFailed = true
            statusMessage = String(localized: "\(name) – Befehl fehlgeschlagen.")
        }
    }
}
