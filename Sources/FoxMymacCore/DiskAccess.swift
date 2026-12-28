import Foundation

/// Prüft, ob macOS der App den Zugriff erlaubt. Auch Admin-Rechte umgehen diese Sperre nicht.
public enum DiskAccess {
    /// Beide Dateien öffnet macOS nur mit Festplattenvollzugriff. Gelesen wird daraus nichts.
    /// (`~/Library/Mail` taugt nicht als Probe: Ohne Apple Mail gibt es den Ordner nicht.)
    static var probes: [String] {
        ["/Library/Preferences/com.apple.TimeMachine.plist",
         NSHomeDirectory() + "/Library/Application Support/com.apple.TCC/TCC.db"]
    }

    public static func hasFullAccess() -> Bool { canOpenAny(probes) }

    static func canOpenAny(_ paths: [String]) -> Bool {
        paths.contains { path in
            guard let handle = FileHandle(forReadingAtPath: path) else { return false }
            try? handle.close()
            return true
        }
    }

    /// `true`, wenn macOS das Auflisten des Laufwerks verweigert. Beim ersten Mal kann macOS nachfragen.
    public static func isDenied(volume: String) -> Bool {
        do {
            _ = try FileManager.default.contentsOfDirectory(atPath: volume)
            return false
        } catch CocoaError.fileReadNoPermission {
            return true
        } catch {
            return false
        }
    }
}
