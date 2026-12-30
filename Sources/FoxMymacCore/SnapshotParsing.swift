import Foundation

// MARK: - A17: Lokale Time-Machine-Snapshots (nur lesend; Löschen später via Admin)

public struct LocalSnapshot: Identifiable, Equatable, Sendable {
    public let id: String
    public let date: Date?

    public init(id: String, date: Date?) {
        self.id = id
        self.date = date
    }
}

public enum SnapshotParsing {
    /// Parst `tmutil listlocalsnapshots /` – Zeilen wie
    /// `com.apple.TimeMachine.2026-12-28-120000`. Kaputte Zeilen ohne Datum werden mit `date = nil` behalten.
    public static func parseList(_ output: String) -> [LocalSnapshot] {
        output.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { line in
                let date = Self.date(fromName: String(line))
                return LocalSnapshot(id: String(line), date: date)
            }
    }

    /// Datum aus dem Snapshot-Namen `com.apple.TimeMachine.YYYY-MM-DD-HHMMSS`.
    public static func date(fromName name: String) -> Date? {
        guard let range = name.range(of: #"\d{4}-\d{2}-\d{2}-\d{6}"#, options: .regularExpression) else { return nil }
        let parts = String(name[range]).split(separator: "-").map(String.init)
        guard parts.count == 4,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return nil }
        let time = parts[3]
        guard time.count == 6 else { return nil }
        var comps = DateComponents()
        comps.year = y; comps.month = m; comps.day = d
        comps.hour = Int(time.prefix(2)); comps.minute = Int(time.dropFirst(2).prefix(2)); comps.second = Int(time.dropFirst(4))
        return Calendar.current.date(from: comps)
    }
}
