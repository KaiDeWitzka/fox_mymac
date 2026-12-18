import Foundation

/// Fest verdrahtete Admin-Befehle (E33, E34). Keine Benutzereingaben –
/// die Strings sind Konstanten und werden per osascript mit Admin-Rechten ausgeführt.
public enum AdminCommands {
    /// E33: DNS-Cache leeren.
    public static let flushDNSCache = "dscacheutil -flushcache; killall -HUP mDNSResponder"
    /// E34: Spotlight-Index für das Startvolume neu aufbauen (dauert lange, belastet das System).
    public static let reindexSpotlight = "mdutil -E /"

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
