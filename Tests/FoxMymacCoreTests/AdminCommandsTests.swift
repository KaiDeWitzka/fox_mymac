import XCTest
@testable import FoxMymacCore

final class AdminCommandsTests: XCTestCase {

    func testFlushDNSCacheIsFixedCommand() {
        XCTAssertEqual(AdminCommands.flushDNSCache, "dscacheutil -flushcache; killall -HUP mDNSResponder")
    }

    func testReindexSpotlightIsFixedCommand() {
        XCTAssertEqual(AdminCommands.reindexSpotlight, "mdutil -E /")
    }

    func testOsascriptAdminUsesArgvNotInterpolation() {
        let call = AdminCommands.osascriptAdmin(command: AdminCommands.flushDNSCache)
        XCTAssertEqual(call.path, "/usr/bin/osascript")
        XCTAssertEqual(call.arguments.count, 2)
        XCTAssertTrue(call.arguments[1].contains("with administrator privileges"))
        XCTAssertTrue(call.arguments[1].contains(AdminCommands.flushDNSCache))
    }

    func testAutomationGranted() {
        XCTAssertTrue(PermissionParsing.automationGranted(fromOsascriptOutput: "42", exitStatus: 0))
        XCTAssertFalse(PermissionParsing.automationGranted(fromOsascriptOutput: "0:42: execution error: System Events got an error: „System Events“ is not allowed to send keystrokes. (-1743)", exitStatus: 1))
        XCTAssertFalse(PermissionParsing.automationGranted(fromOsascriptOutput: nil, exitStatus: 1))
    }
}
