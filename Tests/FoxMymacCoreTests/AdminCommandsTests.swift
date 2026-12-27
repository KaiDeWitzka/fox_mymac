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

    func testAdminCallResultUnterscheidetAbbruchUndFehler() {
        XCTAssertEqual(AdminCallResult.evaluate(output: "1\t/x", errorOutput: "", exitStatus: 0), .success("1\t/x"))
        XCTAssertEqual(AdminCallResult.evaluate(output: "", errorOutput: "0:55: execution error: Abgebrochen. (-128)\n", exitStatus: 1), .cancelledByUser)
        XCTAssertEqual(AdminCallResult.evaluate(output: "", errorOutput: "0:55: execution error: kaputt (1)\n", exitStatus: 1), .failed("0:55: execution error: kaputt (1)"))
        XCTAssertEqual(AdminCallResult.evaluate(output: "", errorOutput: "", exitStatus: 2), .failed("Exit-Code 2"))
    }

    func testAutomationGranted() {
        XCTAssertTrue(PermissionParsing.automationGranted(fromOsascriptOutput: "42", exitStatus: 0))
        XCTAssertFalse(PermissionParsing.automationGranted(fromOsascriptOutput: "0:42: execution error: System Events got an error: „System Events“ is not allowed to send keystrokes. (-1743)", exitStatus: 1))
        XCTAssertFalse(PermissionParsing.automationGranted(fromOsascriptOutput: nil, exitStatus: 1))
    }
}
