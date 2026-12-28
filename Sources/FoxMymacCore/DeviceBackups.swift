import Foundation

/// Ein iPhone- oder iPad-Backup, das der Finder angelegt hat.
public struct DeviceBackup: Equatable, Identifiable, Sendable {
    /// Ordnername des Backups.
    public let id: String
    public let name: String
    /// „iPhone“, „iPad“ …
    public let kind: String
    public let date: Date?

    public var dateText: String {
        date.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? String(localized: "Datum unbekannt")
    }
}

/// Finder-Backups auf diesem Mac. Aus `Info.plist` liest die App nur Name, Modell und Datum;
/// Telefonnummer, IMEI und Seriennummer stehen auch darin und bleiben unberührt.
public enum DeviceBackups: Equatable, Sendable {
    case needsAccess
    /// Der Backup-Ordner ist auf ein Laufwerk ausgelagert, das gerade fehlt.
    case notConnected
    /// Neueste zuerst; leer heißt: kein Backup.
    case found([DeviceBackup])

    public static var defaultRoot: String { NSHomeDirectory() + "/Library/Application Support/MobileSync/Backup" }

    public static func check(root: String = defaultRoot) -> DeviceBackups {
        let fm = FileManager.default
        for path in [root, (root as NSString).deletingLastPathComponent]
        where (try? fm.destinationOfSymbolicLink(atPath: path)) != nil && !fm.fileExists(atPath: path) {
            return .notConnected
        }
        do {
            let folders = try fm.contentsOfDirectory(atPath: root)
            return .found(folders.compactMap { read(folder: root + "/" + $0) }
                .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) })
        } catch CocoaError.fileReadNoPermission {
            return .needsAccess
        } catch {
            return .found([])
        }
    }

    public static func read(folder: String) -> DeviceBackup? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: folder + "/Info.plist")),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        let kind = String((info["Product Type"] as? String ?? "").prefix { $0.isLetter })
        let model = kind.isEmpty ? String(localized: "Gerät") : kind
        return DeviceBackup(id: (folder as NSString).lastPathComponent,
                            name: info["Device Name"] as? String ?? info["Display Name"] as? String ?? model,
                            kind: model, date: info["Last Backup Date"] as? Date)
    }

    /// Kurzfassung für die Übersicht: das neueste Backup mit Gerätenamen.
    public var text: String {
        switch self {
        case .needsAccess: return String(localized: "nicht lesbar, Festplattenvollzugriff fehlt")
        case .notConnected: return String(localized: "Laufwerk nicht verbunden")
        case .found(let list):
            guard let newest = list.first else { return String(localized: "kein Backup auf diesem Mac") }
            let text = "\(newest.name): \(newest.dateText)"
            return list.count == 1 ? text : text + " (+\(list.count - 1))"
        }
    }

    /// Jedes Backup höchstens 30 Tage alt.
    public func isRecent(now: Date = Date()) -> Bool {
        guard case .found(let list) = self, !list.isEmpty else { return false }
        return list.allSatisfy { now.timeIntervalSince($0.date ?? .distantPast) <= 30 * 86_400 }
    }
}
