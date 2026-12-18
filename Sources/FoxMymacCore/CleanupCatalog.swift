import Foundation

public struct CleanupCategory: Equatable, Sendable {
    public let id: String
    public let title: String
    public let roots: [String]

    public init(id: String, title: String, roots: [String]) {
        self.id = id
        self.title = title
        self.roots = roots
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
