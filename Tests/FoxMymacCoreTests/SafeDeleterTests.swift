import XCTest
@testable import FoxMymacCore

final class SafeDeleterTests: XCTestCase {
    private var root: URL!
    private var outside: URL!
    private var trashedPaths: [String] = []

    override func setUpWithError() throws {
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("fox_mymac-tests-\(UUID().uuidString)", isDirectory: true)
        root = base.appendingPathComponent("erlaubt", isDirectory: true)
        outside = base.appendingPathComponent("aussen", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        // Testdateien nicht im Papierkorb des Runners liegen lassen.
        for path in trashedPaths {
            try? FileManager.default.removeItem(atPath: path)
        }
        if let root {
            try? FileManager.default.removeItem(at: root.deletingLastPathComponent())
        }
    }

    private func makeFile(_ name: String, in directory: URL) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try Data("Platzhalter".utf8).write(to: url)
        return url
    }

    private func remember(_ outcome: DeletionOutcome) {
        trashedPaths += outcome.deleted.compactMap(\.trashPath)
    }

    func testDeleteMovesItemToTrashInsteadOfRemovingIt() throws {
        let file = try makeFile("alt.log", in: root)
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [file.path])
        remember(outcome)

        XCTAssertEqual(outcome.failures, [])
        XCTAssertEqual(outcome.deleted.map(\.originalPath), [file.path])
        let trashPath = try XCTUnwrap(outcome.deleted.first?.trashPath,
                                      "Datei wurde endgültig gelöscht statt in den Papierkorb gelegt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: trashPath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testDeleteContinuesAfterFailureAndReportsIt() throws {
        let missing = root.appendingPathComponent("fehlt.log")
        let existing = try makeFile("da.log", in: root)
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [missing.path, existing.path])
        remember(outcome)

        XCTAssertEqual(outcome.failures.map(\.path), [missing.path])
        XCTAssertEqual(outcome.deleted.map(\.originalPath), [existing.path])
        XCTAssertFalse(FileManager.default.fileExists(atPath: existing.path))
    }

    func testDeleteRefusesPathOutsideAllowedRoots() throws {
        let file = try makeFile("fremd.txt", in: outside)
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [file.path])
        remember(outcome)

        XCTAssertEqual(outcome.deleted, [])
        XCTAssertEqual(outcome.failures.map(\.path), [file.path])
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    func testDeleteRefusesTraversalOutOfAllowedRoot() throws {
        let file = try makeFile("fremd.txt", in: outside)
        let sneaky = root.path + "/../aussen/fremd.txt"
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [sneaky])
        remember(outcome)

        XCTAssertEqual(outcome.deleted, [])
        XCTAssertEqual(outcome.failures.count, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    func testDeleteRefusesAllowedRootItself() throws {
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [root.path])
        remember(outcome)

        XCTAssertEqual(outcome.deleted, [])
        XCTAssertEqual(outcome.failures.count, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.path))
    }

    func testSummaryNamesFirstFailure() {
        var outcome = DeletionOutcome()
        outcome.deleted = [DeletedItem(originalPath: "/a/eins.log", trashPath: "/t/eins.log")]
        outcome.failures = [
            DeletionFailure(path: "/a/zwei.log", reason: "Keine Berechtigung"),
            DeletionFailure(path: "/a/drei.log", reason: "Keine Berechtigung")
        ]
        XCTAssertEqual(outcome.summary,
                       "1 Objekt in den Papierkorb gelegt. Nicht gelöscht: zwei.log (und 1 weitere) – Keine Berechtigung")
    }
}
