import XCTest
@testable import FoxMymacCore

final class UiV2ParsingTests: XCTestCase {

    // MARK: Sidebar

    func testSidebarGroups() {
        XCTAssertNil(SidebarModel.overview.group)
        XCTAssertEqual(SidebarModel.items(in: .cleanup).map(\.id), ["storage", "cleanup", "downloads", "logs"])
        XCTAssertEqual(SidebarModel.items(in: .startSecurity).map(\.id), ["loginItems", "security"])
        XCTAssertEqual(SidebarModel.items(in: .system).map(\.id), ["maintenance", "diagnostics", "system", "log"])
        XCTAssertEqual(SidebarModel.all.count, 11)
    }

    // MARK: systemextensionsctl

    private let sampleExtensions = """
    2 extensions
    --- com.apple.system_extension.endpoint_security
    TEAMID12345 (com.example.es) 1.2.3 [activated enabled] Example Endpoint Security
    OTHERTEAM99 (com.example.net) 4.5.6 [activated waiting for user] Example Filter
    --- com.apple.system_extension.driver
    DRIVERTEAM1 (com.example.kext) 2.0 (17) [terminated waiting to uninstall on reboot] Example Treiber
    """

    func testSystemExtensionsParseAllFields() {
        let entries = SystemExtensionParsing.parse(sampleExtensions)
        guard entries.count == 3 else {
            return XCTFail("erwartet 3 Eintraege, erhielt \(entries.count): \(entries)")
        }

        let es = entries[0]
        XCTAssertEqual(es.name, "Example Endpoint Security")
        XCTAssertEqual(es.teamID, "TEAMID12345")
        XCTAssertEqual(es.bundleID, "com.example.es")
        XCTAssertEqual(es.version, "1.2.3")
        XCTAssertEqual(es.category, "endpoint_security")
        XCTAssertEqual(es.status, .active)

        XCTAssertEqual(entries[1].status, .waitingForUser)
        XCTAssertEqual(entries[1].category, "endpoint_security")
        XCTAssertEqual(entries[2].status, .uninstallOnReboot)
        XCTAssertEqual(entries[2].category, "driver")
    }

    func testSystemExtensionsEmptyOutput() {
        XCTAssertTrue(SystemExtensionParsing.parse("0 extensions\n").isEmpty)
    }

    // MARK: LaunchAgent plist

    private func plist(_ body: String) -> Data {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>\(body)</dict></plist>
        """.data(using: .utf8)!
    }

    func testAgentSpecRunAtLoad() {
        let spec = LaunchAgentParsing.spec(fromPlist: plist("""
        <key>Label</key><string>com.example.a</string>
        <key>ProgramArguments</key><array><string>/usr/local/bin/tool</string><string>--serve</string></array>
        <key>RunAtLoad</key><true/>
        """))
        XCTAssertEqual(spec?.label, "com.example.a")
        XCTAssertEqual(spec?.program, "/usr/local/bin/tool")
        XCTAssertEqual(spec?.arguments, ["/usr/local/bin/tool", "--serve"])
        XCTAssertEqual(spec?.startKind, .atLogin)
    }

    func testAgentSpecKeepAliveAndWatchPathsAndDefault() {
        let keepAlive = LaunchAgentParsing.spec(fromPlist: plist("""
        <key>Label</key><string>x</string><key>Program</key><string>/bin/x</string><key>KeepAlive</key><true/>
        """))
        XCTAssertEqual(keepAlive?.startKind, .always)

        let watch = LaunchAgentParsing.spec(fromPlist: plist("""
        <key>Label</key><string>y</string><key>Program</key><string>/bin/y</string>
        <key>WatchPaths</key><array><string>/tmp</string></array>
        """))
        XCTAssertEqual(watch?.startKind, .onFileChange)

        let onDemand = LaunchAgentParsing.spec(fromPlist: plist("""
        <key>Label</key><string>z</string><key>Program</key><string>/bin/z</string>
        """))
        XCTAssertEqual(onDemand?.startKind, .onDemand)
    }

    // MARK: launchctl / codesign

    func testLaunchctlStatus() {
        let running = """
        system/com.example.a = {
        \tactive count = 7
        \tstate = running
        \tpid = 4711
        \tlast exit code = 0
        }
        """
        XCTAssertEqual(LaunchAgentParsing.status(fromLaunchctl: running), .init(running: true, pid: 4711, lastExitStatus: 0))

        let notRunning = """
        gui/501/com.example.b = {
        \tstate = not running
        \tlast exit code = 78: EX_CONFIG
        }
        """
        XCTAssertEqual(LaunchAgentParsing.status(fromLaunchctl: notRunning), .init(running: false, pid: nil, lastExitStatus: 78))
        XCTAssertEqual(LaunchAgentParsing.status(fromLaunchctl: "\tlast exit code = (never exited)"), .init(running: false, pid: nil, lastExitStatus: nil))
    }

    func testCodeSignInfo() {
        let output = """
        Executable=/Applications/Example.app
        Identifier=com.example.app
        TeamIdentifier=ABCDE12345
        Authority=Developer ID Application: Example GmbH (ABCDE12345)
        """
        let info = LaunchAgentParsing.codeSignInfo(from: output)
        XCTAssertEqual(info.teamID, "ABCDE12345")
        XCTAssertEqual(info.authority, "Developer ID Application: Example GmbH (ABCDE12345)")
        XCTAssertNil(LaunchAgentParsing.codeSignInfo(from: "not a signing tool").teamID)
    }
}
