import Foundation

public struct CleanupCategory: Equatable, Sendable {
    public let id: String
    public let title: String
    public let roots: [String]
    /// Warnhinweis, der über der Liste steht (z. B. bei Xcode-Archiven).
    public let note: String?
    /// Nur ein Eintrag gleichzeitig auswählbar.
    public let singleSelection: Bool

    public init(id: String, title: String, roots: [String], note: String? = nil, singleSelection: Bool = false) {
        self.id = id
        self.title = title
        self.roots = roots
        self.note = note
        self.singleSelection = singleSelection
    }
}

/// Auswahl-Logik der Aufräum-Liste, ohne UI testbar.
public enum CleanupSelection {
    // Stand vor dem Fix: setzt nur den einen Eintrag, ohne Rücksicht auf `singleSelection`.
    public static func toggled(_ selected: [Bool], at index: Int, to value: Bool, singleSelection: Bool) -> [Bool] {
        guard selected.indices.contains(index) else { return selected }
        var result = selected
        result[index] = value
        return result
    }
}

/// Fest verdrahtete Aufräum-Kategorien (A14–A16). Nur absolute Pfade unter Home
/// oder /Library; fehlende Ordner (z. B. Docker ohne Installation) werden zur Laufzeit übersprungen.
public enum CleanupCatalog {

    public static func categories(home: String) -> [CleanupCategory] {
        [
            CleanupCategory(id: "a14-xcode", title: "Xcode & Simulator (A14)", roots: [
                home + "/Library/Developer/Xcode/DerivedData",
                home + "/Library/Developer/Xcode/Archives",
                home + "/Library/Developer/Xcode/iOS DeviceSupport",
                home + "/Library/Developer/CoreSimulator/Caches"
            ]),
            CleanupCategory(id: "a15-caches", title: "Paketmanager & Container (A15)", roots: [
                home + "/Library/Caches/Homebrew",
                home + "/Library/Caches/pip",
                home + "/Library/Caches/org.swift.swiftpm",
                home + "/.npm",
                home + "/.cache",
                home + "/Library/Containers/com.docker.docker/Data"
            ]),
            CleanupCategory(id: "a16-backups", title: "iPhone-/iPad-Backups (A16)", roots: [
                home + "/Library/Application Support/MobileSync/Backup"
            ])
        ]
    }

    /// Erlaubt sind nur absolute Pfade, nicht „/“ selbst, und nur unter Home oder /Library.
    public static func isAllowedRoot(_ root: String, home: String) -> Bool {
        guard root.hasPrefix("/"), root != "/" else { return false }
        return root.hasPrefix(home + "/") || root.hasPrefix("/Library/")
    }
}

/// Rekursive Verzeichnisgröße – gemeinsame Basis für Scanner und Aufräumen.
public enum DirectorySizer {
    public static func size(at url: URL) -> Int64 {
        let fm = FileManager.default
        var total: Int64 = 0
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        for case let file as URL in enumerator {
            let values = try? file.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            if values?.isDirectory == false {
                total += Int64(values?.fileSize ?? 0)
            }
        }
        return total
    }
}
