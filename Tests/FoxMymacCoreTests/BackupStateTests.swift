import XCTest
@testable import FoxMymacCore

/// Regression: „kein Backup gefunden“ stand auch da, wenn nur die Platte fehlte oder der Zugriff.
final class BackupStateTests: XCTestCase {
    private let known = Date(timeIntervalSince1970: 1_798_000_000)

    private func plist(_ destination: String) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>Destinations</key><array>\(destination)</array></dict></plist>
        """
    }

    func testZieleMitUndOhneVerbindung() {
        let off = plist("<dict><key>Kind</key><string>Local</string><key>Name</key><string>Sicherung</string></dict>")
        XCTAssertEqual(BackupParsing.destinations(from: off), [.init(name: "Sicherung", mountPoint: nil)])
        let on = plist("<dict><key>Name</key><string>Sicherung</string><key>MountPoint</key><string>/Volumes/Sicherung</string></dict>")
        XCTAssertEqual(BackupParsing.destinations(from: on), [.init(name: "Sicherung", mountPoint: "/Volumes/Sicherung")])
        XCTAssertEqual(BackupParsing.destinations(from: plist("")), [])
        XCTAssertEqual(BackupParsing.destinations(from: "tmutil: No destinations configured."), [])
        XCTAssertNil(BackupParsing.destinations(from: "unerwartet"))
    }

    func testLetztesBackupOhneLaufwerk() {
        let xml = plist("<dict><key>SnapshotDates</key><array><date>2026-12-20T10:00:00Z</date><date>2026-12-24T10:00:00Z</date></array></dict>")
        XCTAssertEqual(BackupParsing.lastBackup(fromPreferences: Data(xml.utf8)), ISO8601DateFormatter().date(from: "2026-12-24T10:00:00Z"))
        XCTAssertNil(BackupParsing.lastBackup(fromPreferences: Data(plist("").utf8)))
    }

    func testAntwortenVonLatestbackup() {
        func state(_ output: String) -> BackupState { BackupParsing.state(fromLatestBackup: output, drive: "S", lastKnown: known) }
        XCTAssertEqual(state("tmutil: latestbackup requires Full Disk Access privileges."), .needsAccess)
        XCTAssertEqual(state("Error Domain=X Code=18 \"Failed to mount destination.\""), .notConnected(drive: "S", lastBackup: known))
        XCTAssertEqual(state("No backups found for host."), .empty(drive: "S"))
        XCTAssertEqual(state("etwas anderes"), .unknown)
        guard case .found(_, let date) = state("/Volumes/.timemachine/X/2026-12-24-113000.backup/2026-12-24-113000.backup\n") else { return XCTFail() }
        XCTAssertEqual(Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date),
                       DateComponents(year: 2026, month: 12, day: 24, hour: 11, minute: 30))
    }

    func testAktuellBisDreissigTage() {
        XCTAssertTrue(BackupState.notConnected(drive: "S", lastBackup: known).isRecent(now: known.addingTimeInterval(29 * 86_400)))
        XCTAssertFalse(BackupState.found(drive: "S", date: known).isRecent(now: known.addingTimeInterval(31 * 86_400)))
        XCTAssertFalse(BackupState.notConnected(drive: "S", lastBackup: nil).isRecent(now: known))
    }
}
