import Foundation

/// Reine Parser für `pmset -g assertions` und `pmset -g log` (B19, nur lesend).
public enum SleepParsing {

    /// Aktive Sleep-Blocker aus `pmset -g assertions`: Prozessnamen, die
    /// PreventUserIdleSystemSleep / PreventUserIdleDisplaySleep halten.
    public static func activeBlockers(fromAssertions output: String) -> [String] {
        var blockers: [String] = []
        for line in output.split(separator: "\n") {
            let s = String(line)
            guard s.contains("PreventUserIdleSystemSleep") || s.contains("PreventUserIdleDisplaySleep") else { continue }
            if let owner = s.split(separator: " ").last, !owner.isEmpty {
                blockers.append(String(owner))
            }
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
