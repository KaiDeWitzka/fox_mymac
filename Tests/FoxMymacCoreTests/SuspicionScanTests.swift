import XCTest
@testable import FoxMymacCore

final class SuspicionScanTests: XCTestCase {

    func testParseCrontabSkipsCommentsAndEmptyLines() {
        let out = "# comment\n\n0 3 * * * /usr/local/bin/backup.sh\n@daily /usr/bin/true\n"
        XCTAssertEqual(SuspicionScan.parseCrontab(out), ["0 3 * * * /usr/local/bin/backup.sh", "@daily /usr/bin/true"])
        XCTAssertTrue(SuspicionScan.parseCrontab("").isEmpty)
    }

    func testQuarantineDetection() {
        XCTAssertTrue(SuspicionScan.isQuarantined(xattrOutput: "file.txt:\n\tcom.apple.quarantine: 0081;65...;Safari\n"))
        XCTAssertFalse(SuspicionScan.isQuarantined(xattrOutput: "file.txt:\n\tcom.apple.metadata:kMDItemWhereFroms: (\"https://…\")\n"))
        XCTAssertFalse(SuspicionScan.isQuarantined(xattrOutput: ""))
    }

    func testSignatureLevels() {
        XCTAssertEqual(SuspicionScan.signatureLevel(codesignOutput: "Authority=Developer ID Application: Acme\nSignature=adhoc", exitStatus: 0), .signed)
        XCTAssertEqual(SuspicionScan.signatureLevel(codesignOutput: "Identifier=com.x\nSignature=adhoc", exitStatus: 0), .adhoc)
        XCTAssertEqual(SuspicionScan.signatureLevel(codesignOutput: "Identifier=com.x", exitStatus: 0), .unsigned)
        XCTAssertEqual(SuspicionScan.signatureLevel(codesignOutput: "a hopefully: code object is not signed at all", exitStatus: 1), .error)
    }

    func testBuildCreatesFindingsPerSource() {
        let s = SuspicionScan.build(
            cronEntries: ["0 3 * * * /x.sh"],
            quarantinedDownloads: [("a.dmg", "/Users/k/Downloads/a.dmg")],
            unsignedAgents: [("helper", "/Users/k/Library/LaunchAgents/helper")]
        )
        XCTAssertEqual(s.count, 3)
        XCTAssertEqual(Set(s.map(\.source)), ["cron", "quarantine", "signature"])
        XCTAssertTrue(s.allSatisfy { $0.severity == .needsYou })
        XCTAssertEqual(s.first { $0.source == "quarantine" }?.path, "/Users/k/Downloads/a.dmg")
    }
}
