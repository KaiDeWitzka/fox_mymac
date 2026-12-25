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
