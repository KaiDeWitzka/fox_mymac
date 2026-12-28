import XCTest
@testable import FoxMymacCore

/// Prüft die Parser gegen echte Ausgaben der Bordmittel statt gegen nachgebaute Beispiele.
final class RealCommandTests: XCTestCase {
    func testAppleProgrammGiltAlsSigniert() {
        XCTAssertNotNil(LaunchAgentParsing.signer(ofProgram: "/bin/ls"))
        XCTAssertNil(LaunchAgentParsing.signer(ofProgram: "/etc/hosts"))
    }

    func testLaufenderDienstWirdErkannt() {
        let status = LaunchAgentParsing.status(ofService: "system/com.apple.logd")
        XCTAssertTrue(status.running)
        XCTAssertNotNil(status.pid)
        XCTAssertFalse(LaunchAgentParsing.status(ofService: "system/com.example.gibt.es.nicht").running)
    }

    func testBlockerNenntDasProgramm() throws {
        let caffeinate = Process()
        caffeinate.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        caffeinate.arguments = ["-i", "-t", "60"]
        try caffeinate.run()
        defer { caffeinate.terminate() }
        Thread.sleep(forTimeInterval: 2)
        let output = try XCTUnwrap(ShellRunner.run("/usr/bin/pmset", ["-g", "assertions"]))
        let blockers = SleepParsing.activeBlockers(fromAssertions: output)
        XCTAssertTrue(blockers.contains("caffeinate"), "\(blockers)")
        XCTAssertFalse(blockers.contains("1"), "\(blockers)")
    }

    func testUpdatesUndBildschirmsperreLiefernEineEindeutigeAuskunft() throws {
        let schedule = try XCTUnwrap(ShellRunner.run("/usr/sbin/softwareupdate", ["--schedule"]))
        XCTAssertTrue(SecurityCheck.autoUpdates.recognizes(schedule), schedule)
        let lock = try XCTUnwrap(ShellRunner.runWithStatus("/usr/sbin/sysadminctl", ["-screenLock", "status"]).output)
        XCTAssertTrue(SecurityCheck.screenLock.recognizes(lock), lock)
    }

    /// Ein falscher Pfad scheitert still: `pmset` lag schon immer unter /usr/bin, die App suchte in /usr/sbin.
    func testAlleProgrammpfadeImQuelltextGibtEs() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let sources = try XCTUnwrap(FileManager.default.enumerator(at: root.appendingPathComponent("Sources"), includingPropertiesForKeys: nil))
        let regex = try NSRegularExpression(pattern: #""(/(?:usr|bin|sbin|System/Library/Frameworks)/[A-Za-z0-9/._-]+)""#)
        var paths = Set<String>()
        for case let url as URL in sources where url.pathExtension == "swift" {
            let text = try String(contentsOf: url, encoding: .utf8)
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                paths.insert(String(text[try XCTUnwrap(Range(match.range(at: 1), in: text))]))
            }
        }
        XCTAssertGreaterThan(paths.count, 10)
        for path in paths.sorted() {
            XCTAssertTrue(FileManager.default.isExecutableFile(atPath: path), "gibt es nicht: \(path)")
        }
    }

    func testWartungsbefehleLaufenDurch() {
        for command in [MaintenanceCommands.reregisterApps(), MaintenanceCommands.resetQuickLookCache()] {
            let result = ShellRunner.execute(command.path, command.arguments)
            XCTAssertEqual(result.exitStatus, 0, "\(command.arguments) \(result.output.prefix(1500)) \(result.errorOutput.prefix(1500))")
        }
    }

    /// Auf dem CI-Runner ist kein Time-Machine-Ziel eingerichtet; verstanden werden muss die Antwort trotzdem.
    func testZieleVonTimeMachineWerdenVerstanden() throws {
        let output = try XCTUnwrap(ShellRunner.runWithStatus(BackupParsing.tmutilPath, ["destinationinfo", "-X"]).output)
        XCTAssertNotNil(BackupParsing.destinations(from: output), output)
        XCTAssertNotEqual(BackupParsing.check(), .unknown)
    }
}
