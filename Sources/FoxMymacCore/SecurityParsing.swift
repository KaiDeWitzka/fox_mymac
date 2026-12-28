import Foundation

public enum SecurityLevel: String, Sendable {
    case ok
    case warn
    case off
    case info
}

/// Welche Ausgaben die App eindeutig versteht. Alles andere steht im Protokoll.
public enum SecurityCheck: String, CaseIterable, Sendable {
    case fileVault = "FileVault", firewall = "Firewall", gatekeeper = "Gatekeeper", sip = "SIP"
    case autoUpdates = "automatic updates", screenLock = "screen lock"

    public func recognizes(_ output: String) -> Bool {
        let expected: [String] = switch self {
        case .fileVault: ["FileVault is On", "FileVault is Off"]
        case .firewall: ["State = 0", "State = 1", "State = 2"]
        case .gatekeeper: ["assessments enabled", "assessments disabled"]
        case .sip: ["status: enabled", "status: disabled"]
        case .autoUpdates: ["turned on", "turned off"]
        case .screenLock: ["screenLock delay is", "screenLock is off"]
        }
        return expected.contains { output.contains($0) }
    }
}

/// Reine Parser für die Ausgaben der Sicherheits-Bordmittel (C21–C24, B6).
public enum SecurityParsing {

    /// `fdesetup status` – „FileVault is On.“ vs. „FileVault is Off.“
    public static func fileVault(from output: String) -> SecurityLevel {
        output.contains("FileVault is On") ? .ok : .off
    }

    /// `socketfilterfw --getglobalstate` – „State = 1“ (an), „State = 2“ (blockiert alles Eingehende)
    /// oder „State = 0“ (aus).
    public static func firewall(from output: String) -> SecurityLevel {
        if output.contains("State = 1") || output.contains("State = 2") { return .ok }
        if output.contains("State = 0") { return .off }
        return .info
    }

    /// `spctl --status` – „assessments enabled“ heißt Gatekeeper aktiv.
    public static func gatekeeper(from output: String) -> SecurityLevel {
        output.contains("assessments enabled") ? .ok : .warn
    }

    /// `csrutil status` – SIP aktiv?
    public static func sip(from output: String) -> SecurityLevel {
        let lower = output.lowercased()
        if lower.contains("enabled") && !lower.contains("disabled") { return .ok }
        return .warn
    }

    /// `softwareupdate --schedule` – „Automatic checking for updates is turned on“.
    /// Die Einstellungsdatei taugt nicht: Der Schlüssel fehlt dort, solange niemand ihn geändert hat.
    public static func autoUpdates(from output: String) -> SecurityLevel {
        if output.contains("turned on") { return .ok }
        return output.contains("turned off") ? .warn : .info
    }

    public static func autoUpdatesText(_ level: SecurityLevel) -> String {
        switch level {
        case .ok: String(localized: "macOS sucht automatisch nach Updates.")
        case .warn, .off: String(localized: "macOS sucht nicht automatisch nach Updates.")
        case .info: String(localized: "macOS hat keine eindeutige Auskunft gegeben.")
        }
    }

    /// `sysadminctl -screenLock status` – „screenLock delay is 300 seconds“, „screenLock delay is
    /// immediate“ oder „screenLock is off“. `askForPassword` gibt es in aktuellen Versionen nicht mehr.
    public static func screenLock(from output: String) -> SecurityLevel {
        if output.contains("screenLock delay is") { return .ok }
        return output.contains("screenLock is off") ? .warn : .info
    }

    public static func screenLockText(from output: String) -> String {
        switch screenLock(from: output) {
        case .ok:
            guard let range = output.range(of: #"delay is \d+"#, options: .regularExpression),
                  let seconds = Int(output[range].dropFirst("delay is ".count)), seconds > 0 else {
                return String(localized: "Das Passwort wird sofort verlangt.")
            }
            let delay = Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
            return String(localized: "Das Passwort wird nach \(delay) verlangt.")
        case .warn, .off: return String(localized: "Es wird kein Passwort verlangt.")
        case .info: return String(localized: "macOS hat keine eindeutige Auskunft gegeben.")
        }
    }

    /// `profiles list` – Profilnamen aus nummerierten Zeilen („  1) <name>“).
    public static func profileNames(from output: String) -> [String] {
        output.split(separator: "\n").compactMap { line in
            guard let regex = try? NSRegularExpression(pattern: "^\\s*\\d+\\)\\s+(.+)$"),
                  let match = regex.firstMatch(in: String(line), range: NSRange(line.startIndex..., in: line)),
                  let range = Range(match.range(at: 1), in: line) else { return nil }
            return String(line[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    /// `profiles status -type enrollment` – MDM-Enrollment-Statuszeile.
    public static func enrollmentStatus(from output: String) -> String {
        output.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespaces) }.first ?? ""
    }

    /// `systemextensionsctl list` – Zeilen im Format „<teamID> (<bundleID>) <version>“.
    public static func systemExtensions(from output: String) -> [String] {
        output.split(separator: "\n").compactMap { line in
            let trimmed = String(line).trimmingCharacters(in: .whitespaces)
            guard trimmed.contains("(") && trimmed.contains(")") else { return nil }
            return trimmed
        }
    }

    /// Neuester XProtect-Eintrag aus `system_profiler SPInstallHistoryDataType -json`.
    public static func xprotectLastUpdate(from installHistoryJSON: String) -> String? {
        guard let items = SystemOutputParsing.itemsArray(fromProfilerJSON: installHistoryJSON) else { return nil }
        let dates = items.compactMap { item -> String? in
            guard let name = item["displayName"] as? String, name.contains("XProtect") else { return nil }
            return item["installDate"] as? String
        }
        return dates.max()
    }

    /// Label aus einer LaunchAgent-/Daemon-plist.
    public static func launchAgentLabel(fromPlist data: Data) -> String? {
        guard let obj = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let dict = obj as? [String: Any] else { return nil }
        return dict["Label"] as? String
    }
}
