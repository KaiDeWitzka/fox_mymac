import XCTest
@testable import FoxMymacCore

final class DiskAccessTests: XCTestCase {
    func testGesperrterOrdnerUndProbe() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("fox_mymac-test-\(UUID().uuidString)")
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("probe")
        try Data("x".utf8).write(to: file)
        defer {
            try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
            try? fm.removeItem(at: root)
        }

        XCTAssertFalse(DiskAccess.isDenied(volume: root.path))
        XCTAssertFalse(DiskAccess.isDenied(volume: root.path + "/fehlt"))
        XCTAssertTrue(DiskAccess.canOpenAny([root.path + "/fehlt", file.path]))

        try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: root.path)
        XCTAssertTrue(DiskAccess.isDenied(volume: root.path))
        XCTAssertFalse(DiskAccess.canOpenAny([file.path]))
    }
}
