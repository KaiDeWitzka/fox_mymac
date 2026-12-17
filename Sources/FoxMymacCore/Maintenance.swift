import Foundation

/// Reine Parser für `pmset -g assertions` und `pmset -g log` (B19, nur lesend).
public enum SleepParsing {

    /// Aktive Sleep-Blocker aus `pmset -g assertions`: nur Assertion-Zeilen mit Wert 1,
    /// Prozessname ist das letzte Token der Zeile.
    public static func activeBlockers(fromAssertions output: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "PreventUserIdle(?:System|Display)Sleep\\s+(\\d)") else { return [] }
        var blockers: [String] = []
        for line in output.split(separator: "\n") {
            let s = String(line)
            guard let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
                  match.numberOfRanges > 1,
                  let valueRange = Range(match.range(at: 1), in: s),
                  s[valueRange] == "1",
                  let owner = s.split(separator: " ").last, !owner.isEmpty else { continue }
            blockers.append(String(owner))
        }
        return Array(NSOrderedSet(array: blockers).compactMap { $0 as? String })
    }

    /// Die letzten `maxEntries` Sleep-/Wake-Zeilen aus `pmset -g log`.
    public static func recentEvents(fromLog output: String, maxEntries: Int = 30) -> [String] {
        let events = output.split(separator: "\n").compactMap { line -> String? in
            let s = String(line).trimmingCharacters(in: .whitespaces)
            guard s.contains("Entering Sleep") || s.contains("Wake reason") || s.contains("Entering DarkWake") else { return nil }
            return s
        }
        return Array(events.suffix(maxEntries))
    }
}

/// Fest verdrahtete Wartungsbefehle (E30–E32). Keine freien Eingaben, keine Shell-Strings.
public enum MaintenanceCommands {
    public static let lsregisterPath = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
    public static let qlmanagePath = "/usr/bin/qlmanage"
    public static let killallPath = "/usr/bin/killall"

    /// E30: LaunchServices-Datenbank neu aufbauen (kill + re-register local/user).
    public static func rebuildLaunchServices() -> (path: String, arguments: [String]) {
        (lsregisterPath, ["-kill", "-r", "-domain", "local", "-domain", "user"])
    }

    /// E31: QuickLook-Cache zurücksetzen.
    public static func resetQuickLookCache() -> (path: String, arguments: [String]) {
        (qlmanagePath, ["-r", "cache"])
    }

    /// E32: Finder, Dock und Menüleiste neu starten.
    public static func restartFinderDock() -> [(path: String, arguments: [String])] {
        ["Finder", "Dock", "SystemUIServer"].map { (killallPath, [$0]) }
    }
}
