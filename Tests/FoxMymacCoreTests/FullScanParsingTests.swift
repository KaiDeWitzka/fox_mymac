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
        let kai = users?.children.first
        XCTAssertEqual(kai?.name, "kai")
        // Ebene 3 (Dokumente) bleibt, Ebene 4 (tief) wird abgeschnitten.
        XCTAssertEqual(kai?.children.first?.name, "Dokumente")
        XCTAssertTrue(kai?.children.first?.children.isEmpty ?? false)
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
        let entries = [DuEntry(kb: 50, path: "/System/Volumes/Data/Users/kaitest/Desktop")]
        let result = FullScanParsing.aggregateOtherUsers(entries, ownHome: "/System/Volumes/Data/Users/kai")
        XCTAssertFalse(result.contains { $0.path.contains("Desktop") })
        XCTAssertEqual(result.first?.kb, 50)
    }

    /// Der Baum ist ein reiner Werttyp (Sendable ohne veränderliche Eigenschaften).
    func testTreeNodeIsValueType() {
        let node = DuTreeNode(name: "a", path: "/a", kb: 1, children: [])
        let copy = DuTreeNode(name: "b", path: "/b", kb: 2, children: [node])
        XCTAssertEqual(node.children.count, 0)
        XCTAssertEqual(copy.children.first, node)
    }

    func testIsAllowedVolume() {
        let mounted = ["/Volumes/Backup", "/Volumes/USB Disk", "/Volumes/Link"]
        // Vorher prüfte die Funktion das echte Dateisystem; auf dem CI-Runner gibt es /Volumes/Backup nicht.
        let noLinks: (String) -> Bool = { $0 == "/Volumes/Link" }
        XCTAssertTrue(FullScanParsing.isAllowedVolume("/Volumes/Backup", mountedVolumes: mounted, isSymlink: noLinks))
        XCTAssertTrue(FullScanParsing.isAllowedVolume("/Volumes/USB Disk", mountedVolumes: mounted, isSymlink: noLinks))
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/Link", mountedVolumes: mounted, isSymlink: noLinks)) // Symlink
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/Backup/../USB Disk", mountedVolumes: mounted, isSymlink: noLinks))
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/", mountedVolumes: mounted))                       // Startvolume
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/../../etc", mountedVolumes: mounted))     // ..
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/Volumes/Netz", mountedVolumes: mounted))        // nicht eingehängt
        XCTAssertFalse(FullScanParsing.isAllowedVolume("/System/Volumes/Data", mountedVolumes: mounted))  // nicht /Volumes
    }

    /// Regression: Externe Laufwerke liefen über osascript mit Admin-Rechten. Das erbt den Vollzugriff der
    /// App nicht und lieferte nichts. Ein zweiter Admin-Aufruf hieße außerdem: noch einmal das Passwort.
    func testExterneLaufwerkeOhneAdmin() {
        let call = AdminCommands.duExternal(volume: "/Volumes/USB Disk")
        XCTAssertEqual(call.path, "/usr/bin/du")
        XCTAssertEqual(call.arguments, ["-x", "-k", "-d", "3", "/Volumes/USB Disk"])
        XCTAssertFalse(AdminCommands.fullScanDataVolume.contains("/Volumes/USB"))
    }

    /// Admin-Retry für externe Laufwerke: Pfad nur als argv, nie im Skripttext.
    func testExternesLaufwerkAdminRetryNurPerArgv() {
        let call = AdminCommands.duExternalAdmin(volume: "/Volumes/USB Disk")
        XCTAssertEqual(call.path, "/usr/bin/osascript")
        XCTAssertEqual(call.arguments.last, "/Volumes/USB Disk")
        XCTAssertFalse(call.arguments[1].contains("/Volumes/USB Disk"))
        XCTAssertTrue(call.arguments[1].contains("quoted form of (item 1 of argv)"))
        XCTAssertTrue(call.arguments[1].contains("with administrator privileges"))
        XCTAssertTrue(call.arguments[1].contains("; true")) // du-Exit 1 bei unlesbaren Ordnern nicht fatal
    }

    func testGrundOhnePfad() {
        XCTAssertEqual(FullScanParsing.failureReason(fromDuErrors: "du: /Volumes/A: B/x: Operation not permitted\ndu: y: Permission denied\n"), "Operation not permitted")
        XCTAssertNil(FullScanParsing.failureReason(fromDuErrors: ""))
    }

    func testOrdnerWerdenErklaert() {
        let home = "/Users/beispiel"
        XCTAssertEqual(FolderHint.text(for: "/System/Volumes/Data/Users/beispiel", ownHome: home), "Dein Benutzerordner")
        XCTAssertNotNil(FolderHint.text(for: "/System/Volumes/Data/private", ownHome: home))
        XCTAssertNil(FolderHint.text(for: "/Volumes/A/private", ownHome: home))
    }
}
