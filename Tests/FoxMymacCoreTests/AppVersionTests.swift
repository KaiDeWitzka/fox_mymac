import XCTest
@testable import FoxMymacCore

final class AppVersionTests: XCTestCase {
    func testVersionMitUndOhneCommit() {
        XCTAssertEqual(AppVersion.text(info: ["CFBundleShortVersionString": "1.1.0", "FoxCommit": "5bac466"]), "1.1.0 (5bac466)")
        XCTAssertEqual(AppVersion.text(info: ["CFBundleShortVersionString": "1.1.0", "FoxCommit": ""]), "1.1.0")
        XCTAssertEqual(AppVersion.text(info: [:]), "?")
    }

    func testCommitWirdImProtokollNichtGeschwaerzt() {
        let redactor = LogRedactor(home: "/Users/beispiel", names: ["beispiel"])
        XCTAssertEqual(redactor.clean("fox_mymac 1.1.0 (5bac466+)"), "fox_mymac 1.1.0 (5bac466+)")
    }
}
