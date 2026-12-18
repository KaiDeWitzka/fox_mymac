import XCTest
@testable import FoxMymacCore

final class TrashRestorerTests: XCTestCase {
    private var root: URL!
    private var trashedPaths: [String] = []

    override func setUpWithError() throws {
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("fox_mymac-undo-tests-\(UUID().uuidString)", isDirectory: true)
        root = base.appendingPathComponent("erlaubt", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        for path in trashedPaths {
            try? FileManager.default.removeItem(atPath: path)
        }
        if let root {
            try? FileManager.default.removeItem(at: root.deletingLastPathComponent())
        }
    }

    private func makeFile(_ name: String) throws -> URL {
        let url = root.appendingPathComponent(name)
        try Data("inhalt".utf8).write(to: url)
        return url
    }

    private func delete(_ url: URL) -> DeletedItem {
        let outcome = SafeDeleter(allowedRoots: [root]).delete(paths: [url.path])
        XCTAssertEqual(outcome.deleted.count, 1)
        XCTAssertEqual(outcome.failures.count, 0)
        if let trashPath = outcome.deleted.first?.trashPath {
            trashedPaths.append(trashPath)
        }
        return outcome.deleted[0]
    }

    func testRestorePutsFileBack() throws {
        let file = try makeFile("a.txt")
        let item = delete(file)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))

        let result = TrashRestorer.restore(item)
        guard case .success(let path) = result else {
            return XCTFail("erwartet success, got \(result)")
        }
        XCTAssertEqual(path, file.path)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "inhalt")
    }

    func testRestoreNeverOverwritesExistingFile() throws {
        let file = try makeFile("b.txt")
        let item = delete(file)
        // Am Ursprungsort entsteht inzwischen eine neue Datei.
        try Data("neu".utf8).write(to: file)

        let result = TrashRestorer.restore(item)
        guard case .failure(let error) = result else {
            return XCTFail("erwartet failure, got \(result)")
        }
        XCTAssertEqual(error, .destinationOccupied)
        // Originaldatei bleibt unberührt.
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "neu")
    }

    func testRestoreFailsWhenTrashWasEmptied() throws {
        let file = try makeFile("c.txt")
        let item = delete(file)
        if let trashPath = item.trashPath {
            try? FileManager.default.removeItem(atPath: trashPath)
            trashedPaths.removeAll { $0 == trashPath }
        }
        let result = TrashRestorer.restore(item)
        guard case .failure(let error) = result else {
            return XCTFail("erwartet failure, got \(result)")
        }
        XCTAssertEqual(error, .notInTrash)
    }
}
