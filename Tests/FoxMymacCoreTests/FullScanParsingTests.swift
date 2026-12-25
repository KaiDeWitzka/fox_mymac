import XCTest
@testable import FoxMymacCore

final class FullScanParsingTests: XCTestCase {

    func testParseDuHandlesSpacesUmlautsAndBrokenLines() {
        let output = """
        1048576\t/System/Volumes/Data/Users
        512\t/System/Volumes/Data/Users/kai/Dokumente/w überhaupt.txt
        kaputt
        2048\t/System/Volumes/Data/Applications
        \t/leer
        """
        let entries = FullScanParsing.parseDu(output)
        XCTAssertEqual(entries.count, 3)
        XCTAssertEqual(entries[0], DuEntry(kb: 1048576, path: "/System/Volumes/Data/Users"))
        XCTAssertTrue(entries[1].path.contains("w überhaupt.txt"))
    }

    func testTreeBuildsMaxDepth3() {
        let entries = FullScanParsing.parseDu("""
        4096\t/Volumes/Data
        2048\t/Volumes/Data/Users
        1024\t/Volumes/Data/Users/kai
        512\t/Volumes/Data/Users/kai/Dokumente
        256\t/Volumes/Data/Users/kai/Dokumente/tief
        """)
        let tree = FullScanParsing.tree(from: entries, root: "/Volumes/Data", maxDepth: 3)
        XCTAssertEqual(tree?.name, "Data")
        let users = tree?.children.first { $0.name == "Users" }
        XCTAssertEqual(users?.children.first?.name, "kai")
        XCTAssertTrue(users?.children.first?.children.isEmpty ?? false) // Tiefe 4 abgeschnitten
    }

    func testAggregateOtherUsersSumsOnly() {
        let entries = [
            DuEntry(kb: 1000, path: "/System/Volumes/Data/Users/kai/x"),
            DuEntry(kb: 500, path: "/System/Volumes/Data/Users/anna/a"),
            DuEntry(kb: 700, path: "/System/Volumes/Data/Users/anna/b/c"),
            DuEntry(kb: 100, path: "/System/Volumes/Data/Applications")
        ]
        let result = FullScanParsing.aggregateOtherUsers(entries, ownHome: "/System/Volumes/Data/Users/kai")
        XCTAssertTrue(result.contains { $0.path.contains("Users/anna") && $0.kb == 1200 })
        XCTAssertFalse(result.contains { $0.path.contains("Users/anna/a") })
        XCTAssertTrue(result.contains { $0.path.contains("Users/kai/x") })
    }

    // MARK: Regressionen (Fix nach W14)

    /// du gibt Unterordner vor dem Elternordner aus; die Wurzel steht zuletzt.
    func testTreeRootSizeComesFromRootEntryNotFirstLine() {
        let entries = FullScanParsing.parseDu("""
        300\t/Volumes/Data/Users/kai
        1000\t/Volumes/Data/Users
        200\t/Volumes/Data/Applications
        5000\t/Volumes/Data
        """)
        let tree = FullScanParsing.tree(from: entries, root: "/Volumes/Data", maxDepth: 3)
        XCTAssertEqual(tree?.kb, 5000)
        XCTAssertEqual(tree?.children.first { $0.name == "Users" }?.kb, 1000)
    }

    /// Ein Zwischenknoten bekommt seine eigene Größe, auch wenn ein tieferer Eintrag ihn zuerst anlegt.
    func testTreeIntermediateNodeUsesOwnEntry() {
        let entries = [
            DuEntry(kb: 100, path: "/Volumes/Data/Users/kai/Musik"),
            DuEntry(kb: 900, path: "/Volumes/Data/Users/kai"),
            DuEntry(kb: 900, path: "/Volumes/Data")
        ]
        let tree = FullScanParsing.tree(from: entries, root: "/Volumes/Data", maxDepth: 3)
        let kai = tree?.children.first { $0.name == "Users" }?.children.first { $0.name == "kai" }
        XCTAssertEqual(kai?.kb, 900)
    }

    /// Echte du-Ausgabe enthält den Benutzerordner selbst und seine Unterordner.
    /// Summe = Größe des Benutzerordners, nicht die Summe aller Zeilen (doppelt gezählt).
    func testAggregateOtherUsersNoDoubleCountingAndNoNames() {
        let entries = FullScanParsing.parseDu("""
        300\t/System/Volumes/Data/Users/anna/Documents/Geheim
        500\t/System/Volumes/Data/Users/anna/Documents
        700\t/System/Volumes/Data/Users/anna/Pictures
        1200\t/System/Volumes/Data/Users/anna
        400\t/System/Volumes/Data/Users/kai/Musik
        """)
        let result = FullScanParsing.aggregateOtherUsers(entries, ownHome: "/System/Volumes/Data/Users/kai")
        let anna = result.filter { $0.path.contains("anna") }
        XCTAssertEqual(anna.count, 1)
        XCTAssertEqual(anna.first?.kb, 1200)
        XCTAssertFalse(result.contains { $0.path.contains("Documents") || $0.path.contains("Pictures") || $0.path.contains("Geheim") })
        XCTAssertTrue(result.contains { $0.path == "/System/Volumes/Data/Users/kai/Musik" })
    }

    /// Ein Konto, dessen Name mit dem eigenen beginnt, ist trotzdem ein anderes Konto.
    func testAggregateOtherUsersPrefixNameIsForeign() {
        let entries = [DuEntry(kb: 50, path: "/System/Volumes/Data/Users/kaiadmin/Desktop")]
        let result = FullScanParsing.aggregateOtherUsers(entries, ownHome: "/System/Volumes/Data/Users/kai")
        XCTAssertFalse(result.contains { $0.path.contains("Desktop") })
        XCTAssertEqual(result.first?.kb, 50)
    }

    /// Der Baum ist ein reiner Werttyp (Sendable ohne veränderliche Eigenschaften).
    func testTreeNodeIsValueType() {
        let node = DuTreeNode(name: "a", path: "/a", kb: 1, children: [])
        var copy = node
        copy = DuTreeNode(name: "b", path: "/b", kb: 2, children: [node])
        XCTAssertEqual(node.children.count, 0)
        XCTAssertEqual(copy.children.first, node)
    }

    func testIsAllowedVolume() {
        let mounted = ["/Volumes/Backup", "/Volumes/USB Disk"]
        XCTAssertTrue(FullScanParsing.isAllowedVolume("/Volumes/Backup", mountedVolumes: mounted))
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/", mountedVolumes: mounted))                       // Startvolume
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/../../etc", mountedVolumes: mounted))     // ..
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/Netz", mountedVolumes: mounted))        // nicht eingehängt
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/System/Volumes/Data", mountedVolumes: mounted))  // nicht /Volumes
    }

    func testFullScanCommandIsConstantWithoutInterpolation() {
        XCTAssertEqual(AdminCommands.fullScanDataVolume, "du -x -k -d 3 /System/Volumes/Data 2>/dev/null")
        let call = AdminCommands.osascriptDu(volumePath: "/Volumes/USB Disk")
        XCTAssertEqual(call.path, "/usr/bin/osascript")
        XCTAssertEqual(call.arguments.last, "/Volumes/USB Disk")                       // Pfad nur als argv
        XCTAssertFalse(call.arguments[1].contains("/Volumes/USB Disk"))                  // nie im Skripttext
        XCTAssertTrue(call.arguments[1].contains("quoted form of (item 1 of argv)"))
        XCTAssertTrue(call.arguments[1].contains("with administrator privileges"))
    }
}
