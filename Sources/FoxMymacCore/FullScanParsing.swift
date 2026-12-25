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

public final class DuTreeNode: Sendable {
    public let name: String
    public let path: String
    public let kb: Int64
    public var children: [DuTreeNode] = []

    public init(name: String, path: String, kb: Int64) {
        self.name = name
        self.path = path
        self.kb = kb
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

    /// Baut einen Baum (max. Tiefe 3 relativ zum Scan-Root) aus flachen du-Einträgen.
    public static func tree(from entries: [DuEntry], root: String, maxDepth: Int = 3) -> DuTreeNode? {
        guard !entries.isEmpty else { return nil }
        let rootNode = DuTreeNode(name: URL(fileURLWithPath: root).lastPathComponent, path: root, kb: entries[0].kb)
        var nodes: [String: DuTreeNode] = [root: rootNode]
        let sorted = entries.sorted { $0.path < $1.path }
        for entry in sorted {
            let rel = entry.path.hasPrefix(root + "/") ? String(entry.path.dropFirst(root.count + 1)) : entry.path
            let components = rel.split(separator: "/").map(String.init)
            guard !components.isEmpty else { continue }
            var currentPath = root
            var parent = rootNode
            for (index, component) in components.enumerated() {
                currentPath += "/" + component
                let depth = index + 1
                if depth > maxDepth { break }
                if nodes[currentPath] == nil {
                    let node = DuTreeNode(name: component, path: currentPath, kb: entry.kb)
                    nodes[currentPath] = node
                    parent.children.append(node)
                }
                parent = nodes[currentPath]!
            }
        }
        return rootNode
    }

    /// Andere Benutzerkonten (/Users/<name>) werden zu je einer Summe aggregiert – keine Unterordner/Dateinamen.
    public static func aggregateOtherUsers(_ entries: [DuEntry], ownHome: String) -> [DuEntry] {
        var sums: [String: Int64] = [:]
        var rest: [DuEntry] = []
        for entry in entries {
            if entry.path.hasPrefix("/Users/"), !entry.path.hasPrefix(ownHome + "/"), entry.path != ownHome {
                let name = entry.path.split(separator: "/").count > 2 ? String(entry.path.split(separator: "/")[2]) : "?"
                sums["/Users/\(name)"] = (sums["/Users/\(name)"] ?? 0) + entry.kb
            } else {
                rest.append(entry)
            }
        }
        return rest + sums.sorted { $0.key < $1.key }.map { DuEntry(kb: $0.value, path: $0.key + " (Summe, andere Benutzerkonten)") }
    }

    /// Prüft unmittelbar vor dem Scan: jeder gewählte Pfad muss noch ein eingehängtes lokales Volume
    /// aus der FileManager-Liste sein (unter /Volumes, kein „..“, kein Symlink, nicht das Startvolume).
    public static func isAllowedVolume(_ path: String, mountedVolumes: [String]) -> Bool {
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        guard standardized.hasPrefix("/Volumes/"),
              !standardized.contains(".."),
              mountedVolumes.contains(standardized) else { return false }
        var isSymlink: ObjCBool = false
        guard FileManager.default.fileExists(atPath: standardized, isDirectory: nil),
              !FileManager.default.fileExists(atPath: standardized, isDirectory: &isSymlink) || !isSymlink.boolValue else { return false }
        return true
    }
}
