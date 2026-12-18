import XCTest
@testable import FoxMymacCore

final class CleanupCatalogTests: XCTestCase {

    let home = "/Users/test"

    func testCategoriesHaveExpectedIDs() {
        let cats = CleanupCatalog.categories(home: home)
        XCTAssertEqual(cats.map(\.id), ["a14-xcode", "a15-caches", "a16-backups"])
    }

    func testAllRootsAreAllowed() {
        for cat in CleanupCatalog.categories(home: home) {
            for root in cat.roots {
                XCTAssertTrue(CleanupCatalog.isAllowedRoot(root, home: home), "nicht erlaubt: \(root)")
            }
        }
    }

    func testDisallowedRoots() {
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("relative/path", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/etc/passwd", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/Users/other/x", home: home))
        XCTAssertTrue(CleanupCatalog.isAllowedRoot("/Library/LaunchAgents", home: home))
    }
}
