import Foundation

/// Was die App über das Time-Machine-Backup weiß. „Nicht verbunden“ und „kein Zugriff“ sind etwas
/// anderes als „kein Backup“.
public enum BackupState: Equatable, Sendable {
    /// Time Machine hat kein Ziel.
    case notConfigured
    /// Ziel eingerichtet, aber gerade nicht erreichbar. `lastBackup` stammt aus den Time-Machine-Einstellungen.
    case notConnected(drive: String, lastBackup: Date?)
    /// Ziel erreichbar, der App fehlt der Festplattenvollzugriff.
    case needsAccess
    /// Ziel erreichbar, aber ohne fertiges Backup.
    case empty(drive: String)
    case found(drive: String, date: Date)
    /// macOS hat etwas geantwortet, das die App nicht versteht.
    case unknown

    public var text: String {
        switch self {
        case .notConfigured:
            String(localized: "Time Machine ist nicht eingerichtet")
        case .notConnected(_, let date?):
            String(localized: "Laufwerk nicht verbunden, letztes Backup: \(Self.format(date))")
        case .notConnected:
            String(localized: "Laufwerk nicht verbunden")
        case .needsAccess:
            String(localized: "nicht lesbar, Festplattenvollzugriff fehlt")
        case .empty:
            String(localized: "kein Backup gefunden")
        case .found(_, let date):
            Self.format(date)
        case .unknown:
            String(localized: "macOS hat keine eindeutige Auskunft gegeben.")
        }
    }

    /// Letztes bekanntes Backup höchstens 30 Tage alt.
    public func isRecent(now: Date = Date()) -> Bool {
        switch self {
        case .found(_, let date), .notConnected(_, let date?): now.timeIntervalSince(date) <= 30 * 86_400
        default: false
        }
    }

    private static func format(_ date: Date) -> String { date.formatted(date: .abbreviated, time: .shortened) }
}

public enum BackupParsing {
    public static let tmutilPath = "/usr/bin/tmutil"
    static let preferencesPath = "/Library/Preferences/com.apple.TimeMachine.plist"

    public struct Destination: Equatable, Sendable {
        public let name: String
        /// Fehlt, solange das Laufwerk nicht verbunden ist.
        public let mountPoint: String?
    }

    /// `tmutil destinationinfo -X`. `nil` heißt: Antwort nicht verstanden.
    static func destinations(from output: String) -> [Destination]? {
        if output.contains("No destinations configured") { return [] }
        guard let plist = try? PropertyListSerialization.propertyList(from: Data(output.utf8), format: nil) as? [String: Any] else { return nil }
        let entries = plist["Destinations"] as? [[String: Any]] ?? []
        return entries.map { Destination(name: $0["Name"] as? String ?? "Time Machine", mountPoint: $0["MountPoint"] as? String) }
    }

    /// Jüngstes Backup laut Time-Machine-Einstellungen; geht auch ohne das Laufwerk.
    static func lastBackup(fromPreferences data: Data) -> Date? {
        let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        let entries = plist?["Destinations"] as? [[String: Any]] ?? []
        return entries.flatMap { $0["SnapshotDates"] as? [Date] ?? [] }.max()
    }

    /// `tmutil latestbackup`. Der Exit-Code hilft nicht, er ist auch bei Fehlern manchmal 0.
    static func state(fromLatestBackup output: String, drive: String, lastKnown: Date?) -> BackupState {
        if output.contains("Full Disk Access") || output.contains("Operation not permitted") { return .needsAccess }
        if output.contains("Failed to mount") { return .notConnected(drive: drive, lastBackup: lastKnown) }
        if let range = output.range(of: #"\d{4}-\d{2}-\d{2}-\d{6}"#, options: .regularExpression) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd-HHmmss"
            if let date = formatter.date(from: String(output[range])) { return .found(drive: drive, date: date) }
        }
        if output.contains("No backup") || output.contains("No machine directory") { return .empty(drive: drive) }
        return .unknown
    }

    /// Fragt zuerst nur, welche Laufwerke eingerichtet und verbunden sind. Nach dem Backup selbst sucht
    /// die App erst, wenn eines davon verbunden ist.
    public static func check() -> BackupState {
        let info = ShellRunner.runWithStatus(tmutilPath, ["destinationinfo", "-X"]).output ?? ""
        guard let destinations = destinations(from: info) else { return .unknown }
        guard let first = destinations.first else { return .notConfigured }
        let lastKnown = (try? Data(contentsOf: URL(fileURLWithPath: preferencesPath))).flatMap(lastBackup(fromPreferences:))
        guard let connected = destinations.first(where: { $0.mountPoint != nil }) else {
            return .notConnected(drive: first.name, lastBackup: lastKnown)
        }
        let latest = ShellRunner.runWithStatus(tmutilPath, ["latestbackup"]).output ?? ""
        return state(fromLatestBackup: latest, drive: connected.name, lastKnown: lastKnown)
    }
}
