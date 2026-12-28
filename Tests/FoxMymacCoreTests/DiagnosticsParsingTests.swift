import XCTest
@testable import FoxMymacCore

final class DiagnosticsParsingTests: XCTestCase {

    func testSmartStatus() {
        let info = "   SMART Status:              Verified\n   Media Type: SSD"
        XCTAssertEqual(DiagnosticsParsing.smartStatus(fromDiskutilInfo: info), "Verified")
    }

    func testVerifyVolume() {
        XCTAssertTrue(DiagnosticsParsing.verifyVolumeSucceeded(from: "The volume / was verified successfully."))
        XCTAssertFalse(DiagnosticsParsing.verifyVolumeSucceeded(from: "Error: -69845: File system verify or repair failed"))
    }

    func testCrashReportSummaryGroupsByApp() {
        let names = [
            "Safari_2026-12-17-101500_Mac16,10.ips",
            "Safari_2026-12-18-091200_Mac16,10.ips",
            "Notes_2026-12-16-080000_Mac16,10.ips",
            "panic_2026-12-15-030000_Mac16,10.panic"
        ]
        let summary = DiagnosticsParsing.crashReportSummary(from: names)
        XCTAssertEqual(summary.count, 3)
        XCTAssertEqual(summary[0].app, "Safari")
        XCTAssertEqual(summary[0].count, 2)
        XCTAssertEqual(summary[0].latest, "2026-12-18-091200")
        XCTAssertEqual(summary.first { $0.app == "panic" }?.count, 1)
    }

    func testBatteryInfo() {
        let json = """
        {"SPPowerDataType":[{"_name":"spbattery_information",
          "sppower_battery_charge_info":{"sppower_battery_state_of_charge":80},
          "sppower_battery_health_info":{"sppower_battery_cycle_count":412,"sppower_battery_health":"Good","sppower_battery_health_maximum_capacity":"94%"}}]}
        """
        let info = DiagnosticsParsing.batteryInfo(fromProfilerJSON: json)
        XCTAssertEqual(info?.cycles, 412)
        XCTAssertEqual(info?.health, "Good")
        XCTAssertEqual(info?.conditionPercent, 94)
        XCTAssertNil(DiagnosticsParsing.batteryInfo(fromProfilerJSON: "{\"SPPowerDataType\":[]}"))
    }
}
