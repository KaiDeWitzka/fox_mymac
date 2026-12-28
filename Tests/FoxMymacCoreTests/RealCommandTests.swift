import XCTest
@testable import FoxMymacCore

/// Prüft die Parser gegen echte Ausgaben der Bordmittel statt gegen nachgebaute Beispiele.
final class RealCommandTests: XCTestCase {
    func testAppleProgrammGiltAlsSigniert() throws {
        let output = try XCTUnwrap(ShellRunner.run("/usr/bin/codesign", ["-dv", "--verbose=2", "/bin/ls"]))
        XCTAssertNotNil(LaunchAgentParsing.codeSignInfo(from: output).authority)
    }

    func testLaufenderDienstWirdErkannt() throws {
        let output = try XCTUnwrap(ShellRunner.run("/bin/launchctl", ["print", "system/com.apple.logd"]))
        let status = LaunchAgentParsing.status(fromLaunchctl: output)
        XCTAssertTrue(status.running)
        XCTAssertNotNil(status.pid)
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

    /// Nur zur Bestandsaufnahme, wird mit dem Fix entfernt.
    func testZeigeEchteAusgaben() {
        let commands: [(String, [String])] = [
            ("/usr/bin/sw_vers", []),
            ("/usr/bin/codesign", ["-dv", "--verbose=2", "/bin/ls"]),
            ("/bin/launchctl", ["print", "system/com.apple.logd"]),
            ("/bin/launchctl", ["print", "system/com.apple.bootinstalld"]),
            ("/usr/bin/pmset", ["-g", "assertions"]),
            ("/usr/sbin/sysadminctl", ["-screenLock", "status"]),
            ("/usr/bin/defaults", ["read", "com.apple.screensaver"]),
            ("/usr/sbin/softwareupdate", ["--schedule"]),
            ("/usr/bin/defaults", ["read", "com.apple.SoftwareUpdate"]),
            ("/usr/bin/defaults", ["read", "/Library/Preferences/com.apple.SoftwareUpdate"]),
            ("/usr/bin/fdesetup", ["status"]),
            ("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"]),
            ("/usr/sbin/spctl", ["--status"]),
            ("/usr/bin/csrutil", ["status"]),
            ("/usr/bin/systemextensionsctl", ["list"]),
            ("/usr/bin/profiles", ["list"]),
            ("/usr/bin/profiles", ["status", "-type", "enrollment"]),
            ("/usr/bin/tmutil", ["latestbackup"]),
            ("/usr/sbin/diskutil", ["info", "disk0"]),
            ("/usr/sbin/diskutil", ["verifyVolume", "/"])
        ]
        for (path, arguments) in commands {
            let result = ShellRunner.execute(path, arguments)
            print("@@ \(path) \(arguments) exit \(result.exitStatus) \(String(format: "%.1f", result.seconds)) s")
            for line in result.output.split(separator: "\n").prefix(70) { print("@o \(line)") }
            for line in result.errorOutput.split(separator: "\n").prefix(30) { print("@e \(line)") }
        }
        let log = ShellRunner.execute("/usr/bin/pmset", ["-g", "log"]).output
        for line in log.split(separator: "\n").filter({ $0.contains("Sleep") || $0.contains("Wake") }).prefix(25) { print("@l \(line)") }
    }
}
