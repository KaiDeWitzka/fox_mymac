import XCTest
@testable import FoxMymacCore

final class HiddenSettingsTests: XCTestCase {

    func testCommandsAreArgvOnly() {
        let s = HiddenSettings.all.first { $0.id == "screenshot-format" }!
        let w = HiddenSettings.writeCommand(s)
        XCTAssertEqual(w.path, "/usr/bin/defaults")
        XCTAssertEqual(w.arguments, ["write", "com.apple.screencapture", "type", "-string", "jpg"])
        let r = HiddenSettings.readCommand(s)
        XCTAssertEqual(r.arguments, ["read", "com.apple.screencapture", "type"])
        let d = HiddenSettings.deleteCommand(s)
        XCTAssertEqual(d.arguments, ["delete", "com.apple.screencapture", "type"])
        // Wert nie im "Befehlstext" – hier gibt es keinen Skripttext, nur argv
        XCTAssertFalse(w.arguments.joined(separator: " ").contains(";"))
    }

    func testAllSettingsHaveDomainKeyValue() {
        for s in HiddenSettings.all {
            XCTAssertFalse(s.domain.isEmpty)
            XCTAssertFalse(s.key.isEmpty)
            XCTAssertFalse(s.value.isEmpty)
            XCTAssertTrue(["-bool", "-int", "-float", "-string"].contains(s.type))
        }
    }
}
