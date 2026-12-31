import Foundation

// MARK: - F35: Versteckte Einstellungen (defaults) mit Zurücksetzen

public struct HiddenSetting: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let domain: String
    public let key: String
    /// Wert, den fox_mymac setzt (als argv an `defaults write`).
    public let value: String
    public let type: String // "-bool" oder "-int"

    public init(id: String, title: String, domain: String, key: String, value: String, type: String) {
        self.id = id
        self.title = title
        self.domain = domain
        self.key = key
        self.value = value
        self.type = type
    }
}

public enum HiddenSettings {
    /// Feste Liste; Werte werden nur als argv übergeben, nie in einen Befehlstext eingesetzt.
    public static let all: [HiddenSetting] = [
        HiddenSetting(id: "screenshot-format", title: String(localized: "Bildschirmfoto als JPEG"), domain: "com.apple.screencapture", key: "type", value: "jpg", type: "-string"),
        HiddenSetting(id: "screenshot-location", title: String(localized: "Bildschirmfoto-Ordner: Schreibtisch"), domain: "com.apple.screencapture", key: "location", value: NSHomeDirectory() + "/Desktop", type: "-string"),
        HiddenSetting(id: "finder-hidden-files", title: String(localized: "Versteckte Dateien im Finder anzeigen"), domain: "com.apple.finder", key: "AppleShowAllFiles", value: "true", type: "-bool"),
        HiddenSetting(id: "finder-pathbar", title: String(localized: "Pfadleiste im Finder anzeigen"), domain: "com.apple.finder", key: "ShowPathbar", value: "true", type: "-bool"),
        HiddenSetting(id: "finder-extensions", title: String(localized: "Dateiendungen immer anzeigen"), domain: "com.apple.finder", key: "FXShowPosixPathInTitle", value: "true", type: "-bool"),
        HiddenSetting(id: "dock-autohide-delay", title: String(localized: "Dock-Ausblenden ohne Verzögerung"), domain: "com.apple.dock", key: "autohide-delay", value: "0", type: "-float"),
        HiddenSetting(id: "no-dsstore-network", title: String(localized: "Keine .DS_Store auf Netzlaufwerken"), domain: "com.apple.desktopservices", key: "DSDontWriteNetworkStores", value: "true", type: "-bool")
    ]

    /// `defaults read <domain> <key>` – argv only.
    public static func readCommand(_ s: HiddenSetting) -> (path: String, arguments: [String]) {
        ("/usr/bin/defaults", ["read", s.domain, s.key])
    }

    /// `defaults write <domain> <key> <type> <value>` – argv only.
    public static func writeCommand(_ s: HiddenSetting) -> (path: String, arguments: [String]) {
        ("/usr/bin/defaults", ["write", s.domain, s.key, s.type, s.value])
    }

    /// `defaults delete <domain> <key>` – wenn kein Ursprungswert existiert.
    public static func deleteCommand(_ s: HiddenSetting) -> (path: String, arguments: [String]) {
        ("/usr/bin/defaults", ["delete", s.domain, s.key])
    }
}
