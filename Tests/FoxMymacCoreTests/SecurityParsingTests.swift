import XCTest
@testable import FoxMymacCore

final class SecurityParsingTests: XCTestCase {

    func testFileVaultOn() {
        XCTAssertEqual(SecurityParsing.fileVault(from: "FileVault is On."), .ok)
        XCTAssertEqual(SecurityParsing.fileVault(from: "FileVault is Off."), .off)
    }

    func testFirewallState() {
        XCTAssertEqual(SecurityParsing.firewall(from: "Firewall is enabled. (State = 1)"), .ok)
        XCTAssertEqual(SecurityParsing.firewall(from: "Firewall is disabled. (State = 0)"), .off)
        XCTAssertEqual(SecurityParsing.firewall(from: "unbekannt"), .info)
    }

    func testGatekeeper() {
        XCTAssertEqual(SecurityParsing.gatekeeper(from: "assessments enabled"), .ok)
        XCTAssertEqual(SecurityParsing.gatekeeper(from: "assessments disabled"), .warn)
    }

    func testSIP() {
        XCTAssertEqual(SecurityParsing.sip(from: "System Integrity Protection status: enabled."), .ok)
        XCTAssertEqual(SecurityParsing.sip(from: "System Integrity Protection status: disabled."), .warn)
    }

    func testAutoUpdatesAndScreenLock() {
        XCTAssertEqual(SecurityParsing.autoUpdates(from: "Automatic checking for updates is turned on"), .ok)
        XCTAssertEqual(SecurityParsing.autoUpdates(from: "Automatic checking for updates is turned off"), .warn)
        XCTAssertEqual(SecurityParsing.autoUpdates(from: ""), .info)
        XCTAssertEqual(SecurityParsing.screenLock(from: "sysadminctl[2532:11552] screenLock delay is 300 seconds"), .ok)
        XCTAssertEqual(SecurityParsing.screenLock(from: "sysadminctl[2532:11552] screenLock delay is immediate"), .ok)
        XCTAssertEqual(SecurityParsing.screenLock(from: "sysadminctl[2532:11552] screenLock is off"), .warn)
        XCTAssertEqual(SecurityParsing.screenLock(from: ""), .info)
        XCTAssertTrue(SecurityParsing.screenLockText(from: "screenLock delay is 300 seconds").contains("5"))
        XCTAssertEqual(SecurityParsing.screenLockText(from: "screenLock delay is immediate"), "Das Passwort wird sofort verlangt.")
    }

    func testProfileNames() {
        let output = """
        Property list profiles:
           1) 4A5B6C7D-1234  Firmen-MDM
           2) 9Z8Y7X6W-0000  VPN-Profil
        """
        XCTAssertEqual(SecurityParsing.profileNames(from: output), ["4A5B6C7D-1234  Firmen-MDM", "9Z8Y7X6W-0000  VPN-Profil"])
    }

    func testSystemExtensions() {
        let output = """
        === Extensions:
        2 extensions
        com.example.filter (com.example.filter) 1.2.3
           com.apple.system_extension.network (com.apple.system_extension.network) 1.0
        """
        let ext = SecurityParsing.systemExtensions(from: output)
        XCTAssertTrue(ext.contains("com.example.filter (com.example.filter) 1.2.3"))
        XCTAssertFalse(ext.contains { $0.contains("extensions") })
    }

    func testXprotectLastUpdate() {
        let json = """
        {"SPInstallHistoryDataType":[
          {"_name":"XProtectPlistConfigData", "install_date":"2026-11-01T10:00:00Z"},
          {"_name":"XProtectPayloads", "install_date":"2026-12-10T09:00:00Z"},
          {"_name":"Safari", "install_date":"2026-12-15T09:00:00Z"}
        ]}
        """
        XCTAssertEqual(SecurityParsing.xprotectLastUpdate(from: json), ISO8601DateFormatter().date(from: "2026-12-10T09:00:00Z"))
    }

    func testLaunchAgentLabelFromPlist() {
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict><key>Label</key><string>com.example.agent</string></dict></plist>
        """.data(using: .utf8)!
        XCTAssertEqual(SecurityParsing.launchAgentLabel(fromPlist: plist), "com.example.agent")
        XCTAssertNil(SecurityParsing.launchAgentLabel(fromPlist: Data("kein plist".utf8)))
    }
}
