import XCTest
@testable import FoxMymacCore

final class ReportBuilderTests: XCTestCase {

    private let input = ReportInput(
        modelName: "MacBook Pro", modelIdentifier: "MacBookPro18,3", chip: "Apple M1",
        cpuCores: 8, ramBytes: 16_000_000_000, gpu: "Apple M1", serial: "C02X1234ABCD",
        osVersion: "macOS 26.2", volumeTotal: 500_000_000_000, volumeFree: 100_000_000_000,
        pendingUpdates: ["Safari 26.2"], securityLevels: [("Firewall", "ok"), ("FileVault", "needsYou")]
    )

    func testSerialOmittedByDefault() {
        let report = ReportBuilder.build(input)
        XCTAssertFalse(report.contains("C02X1234ABCD"))
        XCTAssertTrue(report.contains("weggelassen"))
    }

    func testSerialIncludedWhenAllowed() {
        let report = ReportBuilder.build(input, omitSerial: false)
        XCTAssertTrue(report.contains("C02X1234ABCD"))
    }

    func testSectionsAndContent() {
        let report = ReportBuilder.build(input, generatedAt: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertTrue(report.contains("# fox_mymac Systembericht"))
        XCTAssertTrue(report.contains("## System"))
        XCTAssertTrue(report.contains("## Sicherheits-Check"))
        XCTAssertTrue(report.contains("Firewall: ok"))
        XCTAssertTrue(report.contains("Safari 26.2"))
        XCTAssertTrue(report.contains("MacBook Pro"))
    }

    func testEmptyInputStillValid() {
        let report = ReportBuilder.build(ReportInput())
        XCTAssertTrue(report.contains("noch nicht geprüft"))
        XCTAssertTrue(report.contains("Seriennummer: weggelassen"))
    }
}
