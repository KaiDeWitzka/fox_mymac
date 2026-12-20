import XCTest
@testable import FoxMymacCore

/// Regression: In der Sicherheitsansicht hatten die Tabellen nur eine Mindesthöhe und zeigten
/// in der scrollenden Seite deshalb nur drei Zeilen. Die Höhe richtet sich jetzt nach der Zeilenzahl.
final class TableSizingTests: XCTestCase {

    func testHeightGrowsWithRows() {
        let three = TableSizing.height(rowCount: 3)
        let eight = TableSizing.height(rowCount: 8)
        XCTAssertEqual(three, TableSizing.headerHeight + 3 * TableSizing.rowHeight)
        XCTAssertEqual(eight, TableSizing.headerHeight + 8 * TableSizing.rowHeight)
        XCTAssertGreaterThan(eight, three)
    }

    func testHeightShowsMoreThanThreeRows() {
        // Vorher: feste Mindesthöhe 120 pt, also Kopfzeile plus etwa drei Zeilen.
        XCTAssertGreaterThan(TableSizing.height(rowCount: 10), 120 + TableSizing.rowHeight)
    }

    func testHeightIsCappedAtMaxVisibleRows() {
        let capped = TableSizing.height(rowCount: 200)
        XCTAssertEqual(capped, TableSizing.headerHeight + Double(TableSizing.maxVisibleRows) * TableSizing.rowHeight)
        XCTAssertEqual(TableSizing.height(rowCount: 5, maxVisibleRows: 2),
                       TableSizing.headerHeight + 2 * TableSizing.rowHeight)
    }

    func testEmptyAndInvalidInputKeepOneRow() {
        let one = TableSizing.headerHeight + TableSizing.rowHeight
        XCTAssertEqual(TableSizing.height(rowCount: 0), one)
        XCTAssertEqual(TableSizing.height(rowCount: -4), one)
        XCTAssertEqual(TableSizing.height(rowCount: 3, maxVisibleRows: 0), one)
    }
}
