import Foundation

// MARK: - Seitenleiste (UI-a): ohne UI testbare Auswahl-/Gruppierungslogik

public enum SidebarGroup: String, CaseIterable, Sendable {
    case cleanup = "Aufräumen"
    case startSecurity = "Start & Sicherheit"
    case system = "System"

    /// Text für die Oberfläche in der Sprache der App.
    public var title: String {
        switch self {
        case .cleanup: String(localized: "Aufräumen")
        case .startSecurity: String(localized: "Start & Sicherheit")
        case .system: String(localized: "System")
        }
    }
}

public struct SidebarItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let systemImage: String
    /// `nil` = Eintrag „Übersicht“ ganz oben ohne Gruppenüberschrift.
    public let group: SidebarGroup?

    public init(id: String, title: String, systemImage: String, group: SidebarGroup?) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.group = group
    }
}

public enum SidebarModel {
    public static let overview = SidebarItem(id: "dashboard", title: String(localized: "Übersicht"), systemImage: "square.grid.2x2", group: nil)

    public static var all: [SidebarItem] {
        [
            overview,
            SidebarItem(id: "storage", title: String(localized: "Speicher"), systemImage: "externaldrive", group: .cleanup),
            SidebarItem(id: "cleanup", title: String(localized: "Abfälle"), systemImage: "trash.slash", group: .cleanup),
            SidebarItem(id: "downloads", title: String(localized: "Downloads"), systemImage: "square.and.arrow.down", group: .cleanup),
            SidebarItem(id: "logs", title: String(localized: "Log-Dateien"), systemImage: "doc.text", group: .cleanup),
            SidebarItem(id: "loginItems", title: String(localized: "Login-Items"), systemImage: "person.badge.key", group: .startSecurity),
            SidebarItem(id: "security", title: String(localized: "Sicherheit"), systemImage: "checkmark.shield", group: .startSecurity),
            SidebarItem(id: "maintenance", title: String(localized: "Ruhezustand & Wartung"), systemImage: "moon.zzz", group: .system),
            SidebarItem(id: "diagnostics", title: String(localized: "Diagnose"), systemImage: "waveform.path.ecg", group: .system),
            SidebarItem(id: "system", title: String(localized: "Systeminfo"), systemImage: "cpu", group: .system),
            SidebarItem(id: "log", title: String(localized: "Protokoll"), systemImage: "list.bullet.rectangle", group: .system)
        ]
    }

    public static func items(in group: SidebarGroup) -> [SidebarItem] {
        all.filter { $0.group == group }
    }
}

// MARK: - Systemerweiterungen (C23, UI-a): strukturierter Parser für `systemextensionsctl list`

public enum ExtensionStatus: String, Sendable {
    case active = "Aktiv"
    case waitingForUser = "Wartet auf Freigabe"
    case uninstallOnReboot = "Weg nach Neustart"
    case unknown = "Unbekannt"

    /// Text für die Oberfläche in der Sprache der App.
    public var title: String {
        switch self {
        case .active: String(localized: "Aktiv")
        case .waitingForUser: String(localized: "Wartet auf Freigabe")
        case .uninstallOnReboot: String(localized: "Weg nach Neustart")
        case .unknown: String(localized: "Unbekannt")
        }
    }
}

public struct SystemExtensionEntry: Equatable, Identifiable, Sendable {
    public var id: String { "\(bundleID):\(version)" }
    public let name: String
    public let teamID: String
    public let bundleID: String
    public let version: String
    public let category: String
    public let status: ExtensionStatus
}

public enum SystemExtensionParsing {

    /// Parst `systemextensionsctl list`: Kategorie-Zeilen (`--- com.apple.system_extension.<typ>`)
    /// setzen den Typ, Eintragszeilen liefern Team-ID, Bundle-ID, Version, Status und Name.
    public static func parse(_ output: String) -> [SystemExtensionEntry] {
        var category = ""
        var entries: [SystemExtensionEntry] = []
        let entryRegex = try? NSRegularExpression(pattern: "^(\\w+)\\s+\\(([^)]+)\\)\\s+([0-9][^\\s]*(?:\\s*\\([^)]*\\))?)\\s+\\[([^]]+)\\]\\s*(.*)$")
        for line in output.split(separator: "\n") {
            let s = String(line)
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("---") || trimmed.hasPrefix("===") {
                if let range = trimmed.range(of: "com.apple.system_extension.") {
                    category = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                } else {
                    category = trimmed.replacingOccurrences(of: "===", with: "").replacingOccurrences(of: "---", with: "").trimmingCharacters(in: .whitespaces)
                }
                continue
            }
            guard let regex = entryRegex,
                  let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
                  match.numberOfRanges > 5 else { continue }
            func group(_ i: Int) -> String {
                guard let r = Range(match.range(at: i), in: trimmed) else { return "" }
                return String(trimmed[r])
            }
            let flags = group(4)
            let status: ExtensionStatus
            if flags.contains("waiting for user") {
                status = .waitingForUser
            } else if flags.contains("terminated") {
                status = .uninstallOnReboot
            } else if flags.contains("activated") && flags.contains("enabled") {
                status = .active
            } else {
                status = .unknown
            }
            entries.append(SystemExtensionEntry(
                name: group(5).trimmingCharacters(in: .whitespaces),
                teamID: group(1),
                bundleID: group(2),
                version: group(3),
                category: category,
                status: status
            ))
        }
        return entries
    }
}

// MARK: - Start-Objekte (B6, UI-a): plist-Spezifikation, launchctl-Status, codesign

public enum AgentStartKind: String, Sendable {
    case atLogin = "bei Anmeldung"
    case always = "immer an"
    case schedule = "Zeitplan"
    case onFileChange = "bei Dateiänderung"
    case onDemand = "bei Bedarf"

    /// Text für die Oberfläche in der Sprache der App.
    public var title: String {
        switch self {
        case .atLogin: String(localized: "bei Anmeldung")
        case .always: String(localized: "immer an")
        case .schedule: String(localized: "Zeitplan")
        case .onFileChange: String(localized: "bei Dateiänderung")
        case .onDemand: String(localized: "bei Bedarf")
        }
    }
}

public struct LaunchAgentSpec: Equatable, Sendable {
    public let label: String
    public let program: String?
    public let arguments: [String]
    public let startKind: AgentStartKind

    public init(label: String, program: String?, arguments: [String], startKind: AgentStartKind) {
        self.label = label
        self.program = program
        self.arguments = arguments
        self.startKind = startKind
    }
}

public enum LaunchAgentParsing {

    /// Wertet eine LaunchAgent-/Daemon-plist aus (Program/ProgramArguments, RunAtLoad, KeepAlive,
    /// StartInterval/StartCalendarInterval, WatchPaths).
    public static func spec(fromPlist data: Data) -> LaunchAgentSpec? {
        guard let obj = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let dict = obj as? [String: Any],
              let label = dict["Label"] as? String else { return nil }
        let program = dict["Program"] as? String
        let arguments = dict["ProgramArguments"] as? [String] ?? []
        let effectiveProgram = program ?? arguments.first
        let startKind: AgentStartKind
        if dict["RunAtLoad"] as? Bool == true {
            startKind = .atLogin
        } else if dict["KeepAlive"] as? Bool == true {
            startKind = .always
        } else if dict["StartInterval"] != nil || dict["StartCalendarInterval"] != nil {
            startKind = .schedule
        } else if (dict["WatchPaths"] as? [String])?.isEmpty == false {
            startKind = .onFileChange
        } else {
            startKind = .onDemand
        }
        return LaunchAgentSpec(label: label, program: effectiveProgram, arguments: arguments, startKind: startKind)
    }

    public struct LaunchStatus: Equatable, Sendable {
        public let running: Bool
        public let pid: Int?
        public let lastExitStatus: Int?

        public init(running: Bool, pid: Int?, lastExitStatus: Int?) {
            self.running = running
            self.pid = pid
            self.lastExitStatus = lastExitStatus
        }
    }

    /// `launchctl print <domain>/<label>`: Zeilen „pid = 86“ und „last exit code = 78: EX_CONFIG“.
    /// Ohne PID läuft der Dienst nicht; „(never exited)“ ergibt keinen Exit-Code.
    public static func status(fromLaunchctl output: String) -> LaunchStatus {
        func intValue(_ key: String) -> Int? {
            guard let regex = try? NSRegularExpression(pattern: "^\\s*\(key) = (-?\\d+)", options: [.anchorsMatchLines]),
                  let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
                  let range = Range(match.range(at: 1), in: output) else { return nil }
            return Int(output[range])
        }
        let pid = intValue("pid")
        return LaunchStatus(running: pid != nil, pid: pid, lastExitStatus: intValue("last exit code"))
    }

    public static func status(ofService target: String) -> LaunchStatus {
        let result = ShellRunner.execute("/bin/launchctl", ["print", target])
        return status(fromLaunchctl: result.exitStatus == 0 ? result.output : "")
    }

    /// Wer das Programm signiert hat. `codesign` schreibt seine Auskunft nach stderr, nicht nach stdout.
    public static func signer(ofProgram path: String) -> String? {
        let result = ShellRunner.execute("/usr/bin/codesign", ["-dv", "--verbose=2", path])
        return result.exitStatus == 0 ? codeSignInfo(from: result.errorOutput).authority : nil
    }

    /// `codesign -dv --verbose=2 <programm>`: Team-ID und Authority.
    public static func codeSignInfo(from output: String) -> (teamID: String?, authority: String?) {
        func line(_ key: String) -> String? {
            guard let regex = try? NSRegularExpression(pattern: "^\(key)=(.*)$", options: [.anchorsMatchLines]),
                  let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
                  let range = Range(match.range(at: 1), in: output) else { return nil }
            return String(output[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return (line("TeamIdentifier"), line("Authority"))
    }
}
