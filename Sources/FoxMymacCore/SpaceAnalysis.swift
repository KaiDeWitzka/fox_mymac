import Foundation

// MARK: - A36: Speicher-Analyse mit Vorschlägen (reine Regeln, keine Dateisystemzugriffe)

/// Einzelne Fundstelle eines Vorschlags (Datei oder Ordner mit Größe).
public struct SpaceItem: Identifiable, Equatable, Sendable {
    public let path: String
    public let bytes: Int64

    public var id: String { path }
    public var name: String { (path as NSString).lastPathComponent }

    public init(path: String, bytes: Int64) {
        self.path = path
        self.bytes = bytes
    }
}

public struct SpaceSuggestion: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let reason: String
    public let estimatedBytes: Int64
    /// Sidebar-ID des Zielbereichs, z. B. "cleanup"; `nil` = nur Hinweis/Im Finder zeigen.
    public let targetSection: String?
    public let actionTitle: String
    /// Pfad für „Im Finder zeigen“.
    public let finderPath: String?
    /// `true`: Darunter kann Wichtiges sein, vor dem Löschen ansehen. `false`: entbehrlich oder schon gelöscht.
    public let needsReview: Bool
    /// Woraus sich die Ersparnis zusammensetzt, größte zuerst.
    public var items: [SpaceItem] = []

    public init(id: String, title: String, reason: String, estimatedBytes: Int64, targetSection: String?, actionTitle: String, finderPath: String? = nil, needsReview: Bool = false) {
        self.id = id
        self.title = title
        self.reason = reason
        self.estimatedBytes = estimatedBytes
        self.targetSection = targetSection
        self.actionTitle = actionTitle
        self.finderPath = finderPath
        self.needsReview = needsReview
    }
}

public struct SpaceAnalysisInput: Equatable, Sendable {
    public var xcodeBytes: Int64
    public var archiveBytes: Int64
    public var cacheBytes: Int64
    public var backupBytes: Int64
    public var oldestBackupAgeDays: Int
    public var oldDownloadsBytes: Int64
    public var installerBytes: Int64
    public var bigOldFilesBytes: Int64
    public var trashBytes: Int64
    public var logsBytes: Int64
    public var localSnapshotsCount: Int
    /// Fundstellen je Vorschlags-ID (z. B. "a36-bigold").
    public var items: [String: [SpaceItem]] = [:]

    public init(xcodeBytes: Int64 = 0, archiveBytes: Int64 = 0, cacheBytes: Int64 = 0, backupBytes: Int64 = 0, oldestBackupAgeDays: Int = 0, oldDownloadsBytes: Int64 = 0, installerBytes: Int64 = 0, bigOldFilesBytes: Int64 = 0, trashBytes: Int64 = 0, logsBytes: Int64 = 0, localSnapshotsCount: Int = 0) {
        self.xcodeBytes = xcodeBytes
        self.archiveBytes = archiveBytes
        self.cacheBytes = cacheBytes
        self.backupBytes = backupBytes
        self.oldestBackupAgeDays = oldestBackupAgeDays
        self.oldDownloadsBytes = oldDownloadsBytes
        self.installerBytes = installerBytes
        self.bigOldFilesBytes = bigOldFilesBytes
        self.trashBytes = trashBytes
        self.logsBytes = logsBytes
        self.localSnapshotsCount = localSnapshotsCount
    }
}

public enum SpaceAnalysis {
    public static let gb: Int64 = 1_000_000_000
    public static let mb: Int64 = 1_000_000
    public static let oldBackupDays = 180

    /// Fest geregelte Ausschlüsse für „große, lange nicht geöffnete Dateien“.
    /// Diese Liste entscheidet in FoxMymacCore, nie die KI oder die UI.
    public static func isExcludedFromLargeFiles(path: String, isCloudOnly: Bool) -> Bool {
        if isCloudOnly { return true }
        if path.contains("/Library/") { return true } // inkl. Fotos-/Musik-Mediathek, Docker, Caches
        if path.contains("/.Trash") { return true }
        // Jede Pfadkomponente prüfen, nicht nur die letzte: Die großen Dateien liegen *in* den
        // Paketen (z. B. VM.vmwarevm/disk.vmdk). Ohne installierte App erkennt macOS den Ordner
        // nicht als Paket, dann greift .skipsPackageDescendants beim Durchsuchen nicht.
        let excludedPackages: Set<String> = [
            "vmwarevm", "utm", "pvm", "pvmp",                  // virtuelle Maschinen
            "photoslibrary", "musiclibrary", "tvlibrary",      // Mediatheken
            "imovielibrary", "fcpbundle"                        // Videoschnitt
        ]
        return URL(fileURLWithPath: path).pathComponents.contains { component in
            excludedPackages.contains((component as NSString).pathExtension.lowercased())
        }
    }

    /// Wendet die Regeltabelle auf gemessene Werte an.
    public static func suggestions(from input: SpaceAnalysisInput) -> [SpaceSuggestion] {
        var result: [SpaceSuggestion] = []

        if input.xcodeBytes > gb {
            result.append(SpaceSuggestion(id: "a36-xcode", title: String(localized: "Xcode-Abfälle (DerivedData, DeviceSupport)"),
                reason: String(localized: "Alte Build-Daten, gefahrlos weg"), estimatedBytes: input.xcodeBytes,
                targetSection: "cleanup", actionTitle: String(localized: "Aufräumen öffnen")))
        }
        if input.archiveBytes > gb {
            result.append(SpaceSuggestion(id: "a36-archives", title: String(localized: "Xcode-Archives"),
                reason: String(localized: "können Release-Builds enthalten – einzeln prüfen"), estimatedBytes: input.archiveBytes,
                targetSection: "cleanup", actionTitle: String(localized: "Aufräumen öffnen (mit Warnung)"), needsReview: true))
        }
        if input.cacheBytes > 500 * mb {
            result.append(SpaceSuggestion(id: "a36-caches", title: String(localized: "Paketmanager- und Programm-Caches"),
                reason: String(localized: "werden bei Bedarf neu aufgebaut"), estimatedBytes: input.cacheBytes,
                targetSection: "cleanup", actionTitle: String(localized: "Aufräumen öffnen")))
        }
        if input.oldestBackupAgeDays > oldBackupDays {
            result.append(SpaceSuggestion(id: "a36-backups", title: String(localized: "iPhone-/iPad-Backups (älter als 180 Tage)"),
                reason: String(localized: "ältestes Backup: \(input.oldestBackupAgeDays) Tage"), estimatedBytes: input.backupBytes,
                targetSection: "cleanup", actionTitle: String(localized: "Aufräumen öffnen"), needsReview: true))
        }
        if input.oldDownloadsBytes > 500 * mb {
            result.append(SpaceSuggestion(id: "a36-downloads", title: String(localized: "Alte Downloads (älter als 90 Tage)"),
                reason: String(localized: "Downloads-Ordner entrümpeln"), estimatedBytes: input.oldDownloadsBytes,
                targetSection: "downloads", actionTitle: String(localized: "Downloads öffnen"), needsReview: true))
        }
        if input.installerBytes > 0 {
            result.append(SpaceSuggestion(id: "a36-installer", title: String(localized: "Installer bereits installierter Apps"),
                reason: String(localized: ".dmg/.pkg in Downloads, App liegt in /Applications"), estimatedBytes: input.installerBytes,
                targetSection: "downloads", actionTitle: String(localized: "Downloads öffnen")))
        }
        if input.bigOldFilesBytes > gb {
            result.append(SpaceSuggestion(id: "a36-bigold", title: String(localized: "Große, lange nicht geöffnete Dateien"),
                reason: String(localized: "> 1 GB und letzter Zugriff vor über 365 Tagen"), estimatedBytes: input.bigOldFilesBytes,
                targetSection: nil, actionTitle: String(localized: "Im Finder zeigen"), finderPath: NSHomeDirectory(), needsReview: true))
        }
        if input.trashBytes > gb {
            result.append(SpaceSuggestion(id: "a36-trash", title: String(localized: "Papierkorb"),
                reason: String(localized: "wird nie von fox_mymac geleert – im Finder leeren"), estimatedBytes: input.trashBytes,
                targetSection: nil, actionTitle: String(localized: "Im Finder zeigen"), finderPath: NSHomeDirectory() + "/.Trash"))
        }
        if input.logsBytes > 200 * mb {
            result.append(SpaceSuggestion(id: "a36-logs", title: String(localized: "Alte Log-Dateien"),
                reason: String(localized: "> 200 MB alte Logs"), estimatedBytes: input.logsBytes,
                targetSection: "logs", actionTitle: String(localized: "Log-Dateien öffnen")))
        }
        if input.localSnapshotsCount >= 1 {
            result.append(SpaceSuggestion(id: "a36-tm", title: String(localized: "Lokale Time-Machine-Schnappschüsse"),
                reason: String(localized: "\(input.localSnapshotsCount) lokale Snapshots – nur ein Hinweis, macOS räumt sie selbst auf"),
                estimatedBytes: 0, targetSection: nil, actionTitle: String(localized: "Nur Hinweis")))
        }
        for index in result.indices {
            result[index].items = (input.items[result[index].id] ?? []).sorted { $0.bytes > $1.bytes }
        }
        return byRisk(result)
    }

    /// Erst Unbedenkliches, dann was man prüfen muss; innerhalb davon das Größte zuerst.
    static func byRisk(_ suggestions: [SpaceSuggestion]) -> [SpaceSuggestion] {
        suggestions.sorted {
            $0.needsReview == $1.needsReview ? $0.estimatedBytes > $1.estimatedBytes : $1.needsReview
        }
    }

    /// Eine Datei zählt nur im ersten passenden Vorschlag: Ein alter Installer in „Downloads“ stand sonst
    /// in zwei oder drei Listen, und der Plan versprach mehr, als frei wird.
    public static func withoutDuplicates(_ input: SpaceAnalysisInput) -> SpaceAnalysisInput {
        var result = input
        var seen = Set<String>()
        func claim(_ id: String) -> Int64 {
            let kept = (input.items[id] ?? []).filter { seen.insert($0.path).inserted }
            result.items[id] = kept
            return kept.reduce(0) { $0 + $1.bytes }
        }
        result.installerBytes = claim("a36-installer")
        result.oldDownloadsBytes = claim("a36-downloads")
        result.bigOldFilesBytes = claim("a36-bigold")
        return result
    }

    /// Zählt Schnappschüsse in der Ausgabe von `tmutil listlocalsnapshots /`; die Kopfzeile
    /// („Snapshots for disk /:“) zählt nicht mit.
    public static func snapshotCount(fromTmutil output: String?) -> Int {
        (output ?? "").split(separator: "\n")
            .filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("com.apple.") }
            .count
    }

    /// Mit Ziel: so viele Schritte, bis es erreicht ist, Unbedenkliches zuerst. Ohne Ziel: alle.
    public static func plan(_ suggestions: [SpaceSuggestion], targetBytes: Int64?) -> (selected: [SpaceSuggestion], rest: [SpaceSuggestion]) {
        let sorted = byRisk(suggestions)
        guard let target = targetBytes, target > 0 else { return (sorted, []) }
        var selected: [SpaceSuggestion] = []
        var sum: Int64 = 0
        for s in sorted where s.estimatedBytes > 0 {
            guard sum < target else { break }
            selected.append(s)
            sum += s.estimatedBytes
        }
        let selectedIDs = Set(selected.map(\.id))
        return (selected, sorted.filter { !selectedIDs.contains($0.id) })
    }
}
