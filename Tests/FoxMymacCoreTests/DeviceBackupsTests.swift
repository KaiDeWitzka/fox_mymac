import XCTest
@testable import FoxMymacCore

final class DeviceBackupsTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("fox_mymac-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        try FileManager.default.removeItem(at: root)
    }

    private func add(_ id: String, _ info: [String: Any]) throws {
        let folder = root.appendingPathComponent(id)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: folder.appendingPathComponent("Info.plist"))
    }

    func testNenntGeraetUndDatumNeuestesZuerst() throws {
        let old = Date(timeIntervalSince1970: 1_797_000_000), new = Date(timeIntervalSince1970: 1_798_000_000)
        try add("a", ["Device Name": "Beispiel-iPad", "Product Type": "iPad13,4", "Last Backup Date": old])
        try add("b", ["Device Name": "Beispiel-iPhone", "Product Type": "iPhone16,1", "Last Backup Date": new])
        try FileManager.default.createDirectory(at: root.appendingPathComponent("leer"), withIntermediateDirectories: true)

        let result = DeviceBackups.check(root: root.path)
        XCTAssertEqual(result, .found([
            DeviceBackup(id: "b", name: "Beispiel-iPhone", kind: "iPhone", date: new),
            DeviceBackup(id: "a", name: "Beispiel-iPad", kind: "iPad", date: old)
        ]))
        XCTAssertTrue(result.text.hasPrefix("Beispiel-iPhone: "))
        XCTAssertTrue(result.text.hasSuffix("(+1)"))
        XCTAssertTrue(result.isRecent(now: new))
        XCTAssertFalse(result.isRecent(now: new.addingTimeInterval(25 * 86_400)))  // das iPad ist dann zu alt
    }

    func testKeinBackupKeinZugriffUndFehlendesLaufwerk() throws {
        XCTAssertEqual(DeviceBackups.check(root: root.path), .found([]))
        XCTAssertEqual(DeviceBackups.check(root: root.path + "/fehlt"), .found([]))

        let link = root.appendingPathComponent("Backup").path
        try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: "/Volumes/gibt-es-nicht/Backup")
        XCTAssertEqual(DeviceBackups.check(root: link), .notConnected)

        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: root.path)
        XCTAssertEqual(DeviceBackups.check(root: root.path), .needsAccess)
    }
}
