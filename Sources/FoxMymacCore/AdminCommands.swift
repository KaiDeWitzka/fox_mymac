import Foundation

/// Fest verdrahtete Admin-Befehle (E33, E34). Keine Benutzereingaben –
/// die Strings sind Konstanten und werden per osascript mit Admin-Rechten ausgeführt.
public enum AdminCommands {
    /// E33: DNS-Cache leeren.
    public static let flushDNSCache = "dscacheutil -flushcache; killall -HUP mDNSResponder"
    /// E34: Spotlight-Index für das Startvolume neu aufbauen (dauert lange, belastet das System).
    public static let reindexSpotlight = "mdutil -E /"

    /// A37: Komplett-Scan des Datenvolumes, nur messen. Ausgabe in KB, Tiefe 3, ein Volume (-x).
    /// `; true`: `du` meldet Exit-Code 1, sobald ein einziger Ordner nicht lesbar ist (auf jedem Mac
    /// der Fall). `do shell script` verwirft dann das ganze Ergebnis.
    public static let fullScanDataVolume = "du -x -k -d 3 /System/Volumes/Data 2>/dev/null; true"

    /// A37 osascript-Template für externe Laufwerke: Der Pfad kommt nur als argv an,
    /// nie in den Skripttext (quoted form of item 1 of argv).
    public static let duScriptTemplate = """
    on run argv
        do shell script "du -x -k -d 3 " & quoted form of (item 1 of argv) & " 2>/dev/null; true" with administrator privileges without altering line endings
    end run
    """

    /// osascript-Aufruf für einen gewählten Volume-Pfad (nur argv, siehe Template).
    public static func osascriptDu(volumePath: String) -> (path: String, arguments: [String]) {
        ("/usr/bin/osascript", ["-e", duScriptTemplate, volumePath])
    }

    /// osascript-Aufruf mit Admin-Abfrage. Der Befehl ist eine Konstante aus diesem Enum.
    /// Ohne `without altering line endings` macht AppleScript aus jedem LF ein CR.
    public static func osascriptAdmin(command: String) -> (path: String, arguments: [String]) {
        ("/usr/bin/osascript", ["-e", "do shell script \"\(command)\" with administrator privileges without altering line endings"])
    }
}

/// Ergebnis eines osascript-Aufrufs mit Admin-Abfrage.
public enum AdminCallResult: Equatable, Sendable {
    case success(String)
    case cancelledByUser
    case failed(String)

    /// AppleScript meldet „Abbrechen“ im Passwort-Dialog als Fehler -128.
    public static func evaluate(output: String, errorOutput: String, exitStatus: Int32) -> AdminCallResult {
        if exitStatus == 0 { return .success(output) }
        if errorOutput.contains("(-128)") { return .cancelledByUser }
        let message = errorOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        return .failed(message.isEmpty ? String(localized: "Exit-Code \(exitStatus)") : message)
    }
}

/// C9: Berechtigungs-Prüfungen.
public enum PermissionParsing {
    /// osascript-Test auf Automation (System Events): Fehler -1743 / „not allowed“ = nicht erteilt.
    public static func automationGranted(fromOsascriptOutput output: String?, exitStatus: Int32) -> Bool {
        if exitStatus == 0 { return true }
        guard let output else { return false }
        return !(output.contains("-1743") || output.contains("not allowed") || output.contains("Not authorized"))
    }
}
