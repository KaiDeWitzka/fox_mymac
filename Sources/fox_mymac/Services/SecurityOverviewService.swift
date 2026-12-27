import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class SecurityOverviewService {
    var items: [SecurityItem] = []
    var profiles: [String] = []
    var enrollmentStatus = ""
    var extensions: [SystemExtensionEntry] = []
    var xprotectUpdate = ""
    var launchAgents: [LaunchAgentEntry] = []
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = String(localized: "Sicherheitsstatus wird geprüft …")

        let results = await Task.detached {
            Self.collectChecks()
        }.value
        items = results.items
        profiles = results.profiles
        enrollmentStatus = results.enrollmentStatus
        extensions = results.extensions
        xprotectUpdate = results.xprotectUpdate
        launchAgents = await Self.collectLaunchAgents()
        statusMessage = String(localized: "Sicherheitsübersicht geladen.")
    }

    nonisolated private static func collectChecks() -> (items: [SecurityItem], profiles: [String], enrollmentStatus: String, extensions: [SystemExtensionEntry], xprotectUpdate: String) {
        var items: [SecurityItem] = []

        if let out = ShellRunner.run("/usr/bin/fdesetup", ["status"]) {
            items.append(SecurityItem(title: "FileVault", level: SecurityParsing.fileVault(from: out),
                                      detail: out.trimmingCharacters(in: .whitespacesAndNewlines),
                                      settingsURL: "x-apple.systempreferences:com.apple.preference.security?FileVault"))
        }
        if let out = ShellRunner.run("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"]) {
            items.append(SecurityItem(title: "Firewall", level: SecurityParsing.firewall(from: out),
                                      detail: out.trimmingCharacters(in: .whitespacesAndNewlines),
                                      settingsURL: "x-apple.systempreferences:com.apple.preference.security?Firewall"))
        }
        if let out = ShellRunner.run("/usr/sbin/spctl", ["--status"]) {
            items.append(SecurityItem(title: "Gatekeeper", level: SecurityParsing.gatekeeper(from: out),
                                      detail: out.trimmingCharacters(in: .whitespacesAndNewlines),
                                      settingsURL: "x-apple.systempreferences:com.apple.preference.security?Gatekeeper"))
        }
        if let out = ShellRunner.run("/usr/bin/csrutil", ["status"]) {
            items.append(SecurityItem(title: "SIP (System Integrity Protection)", level: SecurityParsing.sip(from: out),
                                      detail: out.trimmingCharacters(in: .whitespacesAndNewlines), settingsURL: nil))
        }
        if let out = ShellRunner.run("/usr/bin/defaults", ["read", "com.apple.SoftwareUpdate"]) {
            items.append(SecurityItem(title: String(localized: "Automatische Updates"), level: SecurityParsing.autoUpdates(from: out),
                                      detail: "AutomaticCheckEnabled", settingsURL: "x-apple.systempreferences:com.apple.SoftwareUpdate"))
        }
        if let out = ShellRunner.run("/usr/bin/defaults", ["read", "com.apple.screensaver"]) {
            items.append(SecurityItem(title: String(localized: "Bildschirmsperre mit Passwort"), level: SecurityParsing.screenLock(from: out),
                                      detail: "askForPassword", settingsURL: "x-apple.systempreferences:com.apple.preference.security?ScreenLock"))
        }

        let profiles = ShellRunner.run("/usr/bin/profiles", ["list"]).map(SecurityParsing.profileNames(from:)) ?? []
        let enrollment = ShellRunner.run("/usr/bin/profiles", ["status", "-type", "enrollment"]).map(SecurityParsing.enrollmentStatus(from:)) ?? ""
        let extensions = ShellRunner.run("/usr/bin/systemextensionsctl", ["list"]).map(SystemExtensionParsing.parse) ?? []
        let xprotect = ShellRunner.run("/usr/sbin/system_profiler", ["SPInstallHistoryDataType", "-json"]).flatMap(SecurityParsing.xprotectLastUpdate(from:)) ?? ""

        return (items, profiles, enrollment, extensions, xprotect)
    }

    nonisolated private static func collectLaunchAgents() async -> [LaunchAgentEntry] {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let dirs: [(url: URL, location: String, domain: String)] = [
            (home.appendingPathComponent("Library/LaunchAgents", isDirectory: true), String(localized: "Benutzer"), "gui/\(getuid())"),
            (URL(fileURLWithPath: "/Library/LaunchAgents"), String(localized: "System"), "gui/\(getuid())"),
            (URL(fileURLWithPath: "/Library/LaunchDaemons"), String(localized: "System-Daemon"), "system")
        ]
        let fm = FileManager.default
        var agents: [LaunchAgentEntry] = []
        for dir in dirs {
            guard let files = try? fm.contentsOfDirectory(at: dir.url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { continue }
            for file in files where file.pathExtension == "plist" {
                let data = (try? Data(contentsOf: file)) ?? Data()
                let spec = LaunchAgentParsing.spec(fromPlist: data)
                let label = spec?.label ?? file.lastPathComponent
                let program = spec?.program
                let programExists = program.map { fm.fileExists(atPath: $0) }
                let signedBy: String? = program.flatMap { path in
                    guard programExists == true,
                          let out = ShellRunner.run("/usr/bin/codesign", ["-dv", "--verbose=2", path]) else { return nil }
                    return LaunchAgentParsing.codeSignInfo(from: out).authority
                }
                let launchctl = ShellRunner.run("/bin/launchctl", ["print", "\(dir.domain)/\(label)"])
                let status = launchctl.map(LaunchAgentParsing.status(fromLaunchctl:)) ?? LaunchAgentParsing.LaunchStatus(running: false, pid: nil, lastExitStatus: nil)
                agents.append(LaunchAgentEntry(
                    label: label,
                    path: file.path,
                    location: dir.location,
                    startKind: (spec?.startKind ?? .onDemand).title,
                    program: program,
                    programExists: programExists,
                    signedBy: signedBy,
                    running: status.running,
                    pid: status.pid,
                    lastExitStatus: status.lastExitStatus
                ))
            }
        }
        return agents.sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }
}
