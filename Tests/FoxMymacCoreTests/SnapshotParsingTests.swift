import XCTest
@testable import FoxMymacCore

final class SnapshotParsingTests: XCTestCase {

    func testParseList() {
        let out = """
        com.apple.TimeMachine.2026-12-28-120000
        com.apple.TimeMachine.2026-12-30-093000.local
        kaputte-zeile
        """
        let snaps = SnapshotParsing.parseList(out)
        XCTAssertEqual(snaps.count, 3)
        XCTAssertEqual(snaps[0].date?.timeIntervalSince1970, SnapshotParsing.date(fromName: "com.apple.TimeMachine.2026-12-28-120000")?.timeIntervalSince1970)
        XCTAssertNotNil(snaps[0].date)
        XCTAssertNil(snaps[2].date)
    }

    func testDateFromName() {
        let d = SnapshotParsing.date(fromName: "com.apple.TimeMachine.2026-12-30-093015")
        var comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d!)
        XCTAssertEqual([comps.year, comps.month, comps.day, comps.hour, comps.minute, comps.second].map { $0 ?? -1 }, [2026, 12, 30, 9, 30, 15])
        XCTAssertNil(SnapshotParsing.date(fromName: "kein-datum"))
    }
}
