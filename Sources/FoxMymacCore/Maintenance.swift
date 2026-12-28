import Foundation

/// Reine Parser für `pmset -g assertions` und `pmset -g log` (B19, nur lesend).
public enum SleepParsing {

    public static let pmsetPath = "/usr/bin/pmset"

    /// Programme, die den Ruhezustand verhindern, aus dem Abschnitt „Listed by owning process“:
    /// `pid 99(name): [0x…] 00:02:22 PreventUserIdleSystemSleep named: "…"`.
    /// Dass macOS selbst (powerd) bei eingeschaltetem Bildschirm wach bleibt, ist kein Blocker.
    public static func activeBlockers(fromAssertions output: String) -> [String] {
        let pattern = #"^\s*pid \d+\((.+?)\): \[.*?\] \S+ (?:PreventUserIdleSystemSleep|PreventUserIdleDisplaySleep|PreventSystemSleep|NoIdleSleepAssertion|NoDisplaySleepAssertion) named: "(.*)""#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else { return [] }
        var blockers: [String] = []
        for match in regex.matches(in: output, range: NSRange(output.startIndex..., in: output)) {
            guard let nameRange = Range(match.range(at: 1), in: output),
                  let reasonRange = Range(match.range(at: 2), in: output) else { continue }
            let name = String(output[nameRange])
            if name == "powerd" && output[reasonRange].contains("while display is on") { continue }
            if !blockers.contains(name) { blockers.append(name) }
        }
        return blockers
    }

    /// Die letzten `maxEntries` Ruhe- und Aufwachzeiten aus `pmset -g log`. Die Art steht dort in der
    /// Spalte nach Datum, Uhrzeit und Zeitzone.
    public static func recentEvents(fromLog output: String, maxEntries: Int = 30) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: #"^\S+ \S+ [+-]\d{4} (?:Sleep|Wake|DarkWake)\s(?!Requests)"#) else { return [] }
        let events = output.split(separator: "\n").compactMap { line -> String? in
            let s = String(line).trimmingCharacters(in: .whitespaces)
            guard regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil else { return nil }
            return s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        }
        return Array(events.suffix(maxEntries))
    }
}

/// Fest verdrahtete Wartungsbefehle (E30–E32). Keine freien Eingaben, keine Shell-Strings.
public enum MaintenanceCommands {
    public static let lsregisterPath = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
    public static let qlmanagePath = "/usr/bin/qlmanage"
    public static let killallPath = "/usr/bin/killall"

    /// E30: Programme bei LaunchServices neu anmelden. Den kompletten Neuaufbau (`-kill`) hat Apple entfernt;
    /// macOS beendet den Befehl damit sofort mit Fehler.
    public static func reregisterApps() -> (path: String, arguments: [String]) {
        (lsregisterPath, ["-r", "-domain", "local", "-domain", "user"])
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
