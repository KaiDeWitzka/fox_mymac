import Foundation

// MARK: - A37: Komplett-Scan (nur messen, Admin nur für den Messbefehl)

public struct DuEntry: Equatable, Sendable {
    public let kb: Int64
    public let path: String

    public init(kb: Int64, path: String) {
        self.kb = kb
        self.path = path
    }
}

/// Knoten im Scan-Baum. Werttyp, damit er ohne veränderliche Eigenschaften `Sendable` ist
/// (eine Klasse mit `var children` ist im Swift-6-Sprachmodus ein Fehler).
public struct DuTreeNode: Equatable, Sendable {
    public let name: String
    public let path: String
    public let kb: Int64
    public let children: [DuTreeNode]

    public init(name: String, path: String, kb: Int64, children: [DuTreeNode] = []) {
        self.name = name
        self.path = path
        self.kb = kb
        self.children = children
    }
}

/// Nur beim Aufbau verwendet, verlässt `FullScanParsing.tree` nie.
private final class DuTreeBuilder {
    let name: String
    let path: String
    var kb: Int64
    var children: [DuTreeBuilder] = []

    init(name: String, path: String, kb: Int64) {
        self.name = name
        self.path = path
        self.kb = kb
    }

    func freeze() -> DuTreeNode {
        DuTreeNode(name: name, path: path, kb: kb, children: children.map { $0.freeze() })
    }
}

public enum FullScanParsing {

    /// Parst `du -x -k` Ausgabe: Zeilen „KB<TAB>Pfad“; Pfade mit Leerzeichen/Umlauten erlaubt, kaputte Zeilen werden übersprungen.
    public static func parseDu(_ output: String) -> [DuEntry] {
        output.split(separator: "\n").compactMap { line -> DuEntry? in
            let parts = line.split(separator: "\t", maxSplits: 1)
            guard parts.count == 2, let kb = Int64(parts[0].trimmingCharacters(in: .whitespaces)) else { return nil }
            let path = String(parts[1])
            guard !path.isEmpty else { return nil }
            return DuEntry(kb: kb, path: path)
        }
    }

    /// Grund aus der Fehlerausgabe von `du`, ohne Pfad, z. B. „Operation not permitted“.
    public static func failureReason(fromDuErrors errors: String) -> String? {
        errors.split(separator: "\n").first.flatMap { $0.components(separatedBy: ": ").last }
    }

    /// Baut einen Baum (max. Tiefe 3 relativ zum Scan-Root) aus flachen du-Einträgen.
    /// du gibt Unterordner vor dem Elternordner aus; jeder Knoten bekommt deshalb die Größe aus
    /// seinem eigenen Eintrag, nicht aus der ersten Zeile.
    public static func tree(from entries: [DuEntry], root: String, maxDepth: Int = 3) -> DuTreeNode? {
        guard !entries.isEmpty else { return nil }
        let sizes = Dictionary(entries.map { ($0.path, $0.kb) }, uniquingKeysWith: { first, _ in first })
        let rootNode = DuTreeBuilder(name: URL(fileURLWithPath: root).lastPathComponent, path: root, kb: sizes[root] ?? 0)
        var nodes: [String: DuTreeBuilder] = [root: rootNode]
        for entry in entries.sorted(by: { $0.path < $1.path }) where entry.path != root {
            guard entry.path.hasPrefix(root + "/") else { continue }
            let components = entry.path.dropFirst(root.count + 1).split(separator: "/").map(String.init)
            var currentPath = root
            var parent = rootNode
            for (index, component) in components.enumerated() {
                if index + 1 > maxDepth { break }
                currentPath += "/" + component
                if let existing = nodes[currentPath] {
                    parent = existing
                } else {
                    let node = DuTreeBuilder(name: component, path: currentPath, kb: sizes[currentPath] ?? entry.kb)
                    nodes[currentPath] = node
                    parent.children.append(node)
                    parent = node
                }
            }
        }
        if sizes[root] == nil {
            rootNode.kb = rootNode.children.reduce(0) { $0 + $1.kb }
        }
        return rootNode.freeze()
    }

    /// Andere Benutzerkonten werden zu je einer Summe aggregiert – keine Unterordner/Dateinamen.
    /// Erkennt `/Users/<name>` und `/System/Volumes/Data/Users/<name>`. Summe = Eintrag des
    /// Benutzerordners selbst; fehlt er, die obersten vorhandenen Einträge darunter (nie Eltern und
    /// Kinder zusammen, sonst doppelt gezählt).
    public static func aggregateOtherUsers(_ entries: [DuEntry], ownHome: String) -> [DuEntry] {
        var foreign: [String: [DuEntry]] = [:]
        var rest: [DuEntry] = []
        for entry in entries {
            if let home = userHome(of: entry.path), home != ownHome {
                foreign[home, default: []].append(entry)
            } else {
                rest.append(entry)
            }
        }
        let sums = foreign.map { home, list -> DuEntry in
            if let own = list.first(where: { $0.path == home }) {
                return DuEntry(kb: own.kb, path: home + String(localized: " (Summe, anderes Benutzerkonto)"))
            }
            let topmost = list.filter { candidate in
                !list.contains { other in other.path != candidate.path && candidate.path.hasPrefix(other.path + "/") }
            }
            return DuEntry(kb: topmost.reduce(0) { $0 + $1.kb }, path: home + String(localized: " (Summe, anderes Benutzerkonto)"))
        }
        return rest + sums.sorted { $0.path < $1.path }
    }

    /// `/…/Users/<name>` für einen Pfad in einem Benutzerordner, sonst `nil`.
    static func userHome(of path: String) -> String? {
        for prefix in ["/System/Volumes/Data/Users/", "/Users/"] where path.hasPrefix(prefix) {
            guard let name = path.dropFirst(prefix.count).split(separator: "/").first, !name.isEmpty else { return nil }
            return prefix + name
        }
        return nil
    }

    /// Prüft unmittelbar vor dem Scan: jeder gewählte Pfad muss noch ein eingehängtes lokales Volume
    /// aus der FileManager-Liste sein (unter /Volumes, kein „..“, kein Symlink, nicht das Startvolume).
    /// `isSymlink` ist austauschbar, damit der Test ohne echte Laufwerke läuft.
    public static func isAllowedVolume(_ path: String, mountedVolumes: [String],
                                       isSymlink: (String) -> Bool = FullScanParsing.isSymbolicLink) -> Bool {
        guard !path.contains("..") else { return false }
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        guard standardized.hasPrefix("/Volumes/"),
              mountedVolumes.contains(standardized),
              !isSymlink(standardized) else { return false }
        return true
    }

    /// `true`, wenn der Pfad selbst ein symbolischer Link ist (folgt dem Link nicht).
    public static func isSymbolicLink(_ path: String) -> Bool {
        (try? URL(fileURLWithPath: path).resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true
    }
}
