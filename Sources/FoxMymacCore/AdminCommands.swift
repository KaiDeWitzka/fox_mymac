import Foundation

/// Fest verdrahtete Admin-Befehle (E33, E34). Keine Benutzereingaben –
/// die Strings sind Konstanten und werden per osascript mit Admin-Rechten ausgeführt.
public enum AdminCommands {
    /// E33: DNS-Cache leeren.
    public static let flushDNSCache = "dscacheutil -flushcache; killall -HUP mDNSResponder"
    /// E34: Spotlight-Index für das Startvolume neu aufbauen (dauert lange, belastet das System).
    public static let reindexSpotlight = "mdutil -E /"

    /// A37: Komplett-Scan des Datenvolumes, nur messen. Ausgabe in KB, Tiefe 3, ein Volume (-x).
    public static let fullScanDataVolume = "du -x -k -d 3 /System/Volumes/Data 2>/dev/null"

    /// A37 osascript-Template für externe Laufwerke: Der Pfad kommt nur als argv an,
    /// nie in den Skripttext (quoted form of item 1 of argv).
    public static let duScriptTemplate = """
    on run argv
        do shell script "du -x -k -d 3 " & quoted form of (item 1 of argv) & " 2>/dev/null" with administrator privileges
    end run
    """

    /// osascript-Aufruf für einen gewählten Volume-Pfad (nur argv, siehe Template).
    public static func osascriptDu(volumePath: String) -> (path: String, arguments: [String]) {
        ("/usr/bin/osascript", ["-e", duScriptTemplate, volumePath])
    }

    /// osascript-Aufruf mit Admin-Abfrage. Der Befehl ist eine Konstante aus diesem Enum.
    public static func osascriptAdmin(command: String) -> (path: String, arguments: [String]) {
        ("/usr/bin/osascript", ["-e", "do shell script \"\(command)\" with administrator privileges"])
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
