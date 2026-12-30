import XCTest
@testable import FoxMymacCore

final class ExternalDrivesTests: XCTestCase {
    private var root: URL!
    private let old = Date(timeIntervalSinceNow: -400 * 86_400)

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("fox_mymac-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    private func add(_ path: String, kb: Int = 64, changed: Date? = nil) throws {
        let url = root.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 1, count: kb * 1024).write(to: url)
        if let changed { try FileManager.default.setAttributes([.modificationDate: changed], ofItemAtPath: url.path) }
    }

    private func names(_ hits: [String: [SpaceItem]], _ id: String) -> [String] { (hits[id] ?? []).map(\.name).sorted() }

    func testFindetPapierkorbAbbilderUndAlteGrosseDateien() throws {
        try add(".Trashes/501/weg/film.mov")
        try add(".Trashes/502/fremd.mov")
        try add("Software/Tool.dmg", changed: old)
        try add("Filme/alt.mov", changed: old)
        try add("Filme/neu.mov")
        try add("Filme/klein.mov", kb: 4, changed: old)

        let hits = ExternalDrives.scan(root.path, userID: 501, minimumBytes: 32 * 1024)
        XCTAssertEqual(names(hits, "a36-ext-trash"), ["weg"])
        XCTAssertEqual(names(hits, "a36-ext-images"), ["Tool.dmg"])
        XCTAssertEqual(names(hits, "a36-ext-bigold"), ["alt.mov"])  // Tool.dmg zählt nicht doppelt

        let list = ExternalDrives.suggestions(from: hits, root: root.path)
        XCTAssertEqual(list.first?.id, "a36-ext-trash")
        XCTAssertEqual(list.map(\.needsReview), [false, true, true])
    }

    func testLaesstBackupsMediathekenUndSystemInRuhe() throws {
        try add("System/Library/kern.bin", changed: old)
        try add("Applications/gross.bin", changed: old)
        try add("Mac.sparsebundle/bands/0", changed: old)
        try add("Mac.sparseimage", changed: old)
        try add("Fotos.photoslibrary/originals/a.heic", changed: old)
        try add("VM.utm/disk.img", changed: old)
        try add("Daten/gross.bin", changed: old)
        let hits = ExternalDrives.scan(root.path, minimumBytes: 32 * 1024)
        XCTAssertEqual(hits.keys.sorted(), ["a36-ext-bigold"])
        XCTAssertEqual(hits["a36-ext-bigold"]?.map(\.name), ["gross.bin"])
        XCTAssertTrue(hits["a36-ext-bigold"]?.first?.path.hasSuffix("/Daten/gross.bin") == true)
    }

    func testAbbrechenLiefertNichts() throws {
        try add("Tool.dmg")
        XCTAssertTrue(ExternalDrives.scan(root.path, isCancelled: { true }).isEmpty)
    }

    func testErkenntTimeMachine() throws {
        XCTAssertFalse(ExternalDrives.holdsTimeMachine(root.path))
        try add("backup_manifest.plist")
        XCTAssertTrue(ExternalDrives.holdsTimeMachine(root.path))
    }
}
