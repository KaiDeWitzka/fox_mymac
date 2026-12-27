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
        case .autoUpdates: ["AutomaticCheckEnabled = "]
        case .screenLock: ["askForPassword = "]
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

    /// `socketfilterfw --getglobalstate` – „State = 1“ (an) vs. „State = 0“ (aus).
    public static func firewall(from output: String) -> SecurityLevel {
        if output.contains("State = 1") { return .ok }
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

    /// `defaults read com.apple.SoftwareUpdate` – automatische Updates an?
    public static func autoUpdates(from output: String) -> SecurityLevel {
        output.contains("AutomaticCheckEnabled = 1") ? .ok : .warn
    }

    /// `defaults read com.apple.screensaver` – Passwort bei Bildschirmsperre?
    public static func screenLock(from output: String) -> SecurityLevel {
        output.contains("askForPassword = 1") ? .ok : .warn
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
