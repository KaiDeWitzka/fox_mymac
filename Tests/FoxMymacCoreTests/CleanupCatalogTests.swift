import XCTest
@testable import FoxMymacCore

final class CleanupCatalogTests: XCTestCase {

    let home = "/Users/test"

    func testCategoriesHaveExpectedIDs() {
        let cats = CleanupCatalog.categories(home: home)
        XCTAssertEqual(cats.map(\.id), ["a14-xcode", "a14-archives", "a15-caches", "a16-backups"])
    }

    func testAllRootsAreAllowed() {
        for cat in CleanupCatalog.categories(home: home) {
            for root in cat.roots {
                XCTAssertTrue(CleanupCatalog.isAllowedRoot(root, home: home), "nicht erlaubt: \(root)")
            }
        }
    }

    // Regression (W7-Funde): Dockers Datenordner enthält die virtuelle Platte mit allen Images,
    // Containern und Volumes und darf nie zum Verschieben angeboten werden.
    func testCatalogNeverOffersDockerData() {
        for cat in CleanupCatalog.categories(home: home) {
            for root in cat.roots {
                XCTAssertFalse(root.contains("com.docker.docker"), "Docker-Daten angeboten: \(root)")
            }
        }
    }

    // Regression (W7-Funde): ~/.cache als Ganzes ist zu breit (Modelle, fremde Caches).
    func testCatalogOffersNoBareDotCacheAndNoModels() {
        let roots = CleanupCatalog.categories(home: home).flatMap(\.roots)
        XCTAssertFalse(roots.contains(home + "/.cache"), "~/.cache als Ganzes angeboten")
        XCTAssertFalse(roots.contains { $0.contains("huggingface") }, "Modell-Cache angeboten")
    }

    // Regression (W7-Funde): Archive enthalten Release-Builds; nur einzeln und mit Warnung.
    func testArchivesHaveOwnSingleSelectionCategoryWithNote() throws {
        let cats = CleanupCatalog.categories(home: home)
        let archivesRoot = home + "/Library/Developer/Xcode/Archives"
        let xcode = try XCTUnwrap(cats.first { $0.id == "a14-xcode" })
        XCTAssertFalse(xcode.roots.contains(archivesRoot), "Archive gemeinsam mit DerivedData auswählbar")
        let archives = try XCTUnwrap(cats.first { $0.roots.contains(archivesRoot) }, "keine eigene Archiv-Kategorie")
        XCTAssertTrue(archives.singleSelection)
        XCTAssertNotNil(archives.note)
    }

    // Simulatoren nur über `xcrun simctl`, nie per Ordner.
    func testCatalogOffersNoSimulatorDevices() {
        let roots = CleanupCatalog.categories(home: home).flatMap(\.roots)
        XCTAssertFalse(roots.contains { $0.contains("CoreSimulator/Devices") })
    }

    func testSingleSelectionKeepsAtMostOneSelected() {
        let after = CleanupSelection.toggled([true, false, false], at: 2, to: true, singleSelection: true)
        XCTAssertEqual(after, [false, false, true])
    }

    func testMultiSelectionKeepsOthers() {
        let after = CleanupSelection.toggled([true, false, false], at: 2, to: true, singleSelection: false)
        XCTAssertEqual(after, [true, false, true])
    }

    func testDeselectInSingleSelection() {
        let after = CleanupSelection.toggled([false, true], at: 1, to: false, singleSelection: true)
        XCTAssertEqual(after, [false, false])
    }

    func testDisallowedRoots() {
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("relative/path", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/etc/passwd", home: home))
        XCTAssertFalse(CleanupCatalog.isAllowedRoot("/Users/other/x", home: home))
        XCTAssertTrue(CleanupCatalog.isAllowedRoot("/Library/LaunchAgents", home: home))
    }
}
