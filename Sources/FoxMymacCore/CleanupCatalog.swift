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
    /// Neue Auswahl nach dem Umschalten von `index`. Bei `singleSelection` wird beim Auswählen
    /// alles andere abgewählt, sodass höchstens ein Eintrag gewählt bleibt.
    public static func toggled(_ selected: [Bool], at index: Int, to value: Bool, singleSelection: Bool) -> [Bool] {
        guard selected.indices.contains(index) else { return selected }
        var result = selected
        if singleSelection && value {
            result = Array(repeating: false, count: selected.count)
        }
        result[index] = value
        return result
    }
}

/// Fest verdrahtete Aufräum-Kategorien (A14–A16). Nur absolute Pfade unter Home
/// oder /Library; fehlende Ordner werden zur Laufzeit übersprungen.
///
/// Bewusst NICHT enthalten (siehe docs/design/ui-v2.md, Abschnitt 7):
/// - Dockers Datenordner (`~/Library/Containers/com.docker.docker/Data`): enthält die virtuelle
///   Platte mit allen Images, Containern und Volumes. Aufräumen nur über `docker system prune`.
/// - `~/.cache` als Ganzes und Modell-Caches (`~/.cache/huggingface`): zu breit bzw. teuer.
/// - Simulator-Geräte (`CoreSimulator/Devices`): nur über `xcrun simctl delete unavailable`.
public enum CleanupCatalog {

    public static func categories(home: String) -> [CleanupCategory] {
        [
            CleanupCategory(id: "a14-xcode", title: String(localized: "Xcode & Simulator"), roots: [
                home + "/Library/Developer/Xcode/DerivedData",
                home + "/Library/Developer/Xcode/iOS DeviceSupport",
                home + "/Library/Developer/CoreSimulator/Caches"
            ]),
            CleanupCategory(
                id: "a14-archives",
                title: String(localized: "Xcode-Archive"),
                roots: [home + "/Library/Developer/Xcode/Archives"],
                note: String(localized: "Archive enthalten Release-Builds und die Symboldateien für Absturzberichte. Nur einzeln löschen, was du sicher nicht mehr brauchst."),
                singleSelection: true
            ),
            CleanupCategory(id: "a15-caches", title: String(localized: "Paketmanager-Caches"), roots: [
                home + "/Library/Caches/Homebrew",
                home + "/Library/Caches/pip",
                home + "/Library/Caches/org.swift.swiftpm",
                home + "/.npm",
                home + "/.cache/uv",
                home + "/.cache/pre-commit"
            ]),
            CleanupCategory(id: "a16-backups", title: String(localized: "iPhone-/iPad-Backups"), roots: [
                home + "/Library/Application Support/MobileSync/Backup"
            ]),
            CleanupCategory(
                id: "a18-models",
                title: String(localized: "KI-Modelldateien"),
                roots: [
                    home + "/.lmstudio/models",
                    home + "/.cache/huggingface/hub"
                ],
                note: String(localized: "Große Sprachmodelle belegen schnell mehrere GB. Nur einzeln in den Papierkorb legen, was du sicher nicht mehr brauchst."),
                singleSelection: true
            )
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
