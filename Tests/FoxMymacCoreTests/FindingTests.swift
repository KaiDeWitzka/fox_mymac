import XCTest
@testable import FoxMymacCore

final class FindingTests: XCTestCase {

    func testGroupedSortsBySeverity() {
        let findings = [
            Finding(id: "1", severity: .ok, title: "B", detail: "", actionTitle: "", source: "s"),
            Finding(id: "2", severity: .needsYou, title: "Z", detail: "", actionTitle: "", source: "s"),
            Finding(id: "3", severity: .canGo, title: "A", detail: "", actionTitle: "", source: "s"),
            Finding(id: "4", severity: .needsYou, title: "A", detail: "", actionTitle: "", source: "s")
        ]
        let g = Findings.grouped(findings)
        XCTAssertEqual(g.needsYou.map(\.id), ["4", "2"])   // innerhalb der Gruppe nach Titel
        XCTAssertEqual(g.canGo.map(\.id), ["3"])
        XCTAssertEqual(g.ok.map(\.id), ["1"])
    }

    func testBuildMapsSecurityLevels() {
        let findings = Findings.build(
            securityLevels: [
                ("Firewall", "off", "x-apple.systempreferences:com.apple.preference.security?Firewall"),
                ("FileVault", "ok", nil)
            ],
            volumeFree: nil, volumeTotal: 0, cleanupBytes: 0, downloadsBytes: 0, logsBytes: 0
        )
        let g = Findings.grouped(findings)
        XCTAssertEqual(g.needsYou.count, 1)
        XCTAssertEqual(g.needsYou[0].settingsURL, "x-apple.systempreferences:com.apple.preference.security?Firewall")
        XCTAssertEqual(g.needsYou[0].targetSection, "security")
        XCTAssertEqual(g.ok.count, 1)
    }

    func testBuildLowVolumeIsNeedsYou() {
        let findings = Findings.build(securityLevels: [], volumeFree: 5_000_000_000, volumeTotal: 1_000_000_000_000, cleanupBytes: 0, downloadsBytes: 0, logsBytes: 0)
        XCTAssertEqual(Findings.grouped(findings).needsYou.map(\.id), ["volume"])
    }

    func testBuildCleanupCategoriesAreCanGo() {
        let findings = Findings.build(securityLevels: [], volumeFree: nil, volumeTotal: 0, cleanupBytes: 5_000_000_000, downloadsBytes: 2_000_000_000, logsBytes: 0)
        let canGo = Findings.grouped(findings).canGo
        XCTAssertEqual(canGo.map(\.targetSection), ["cleanup", "downloads"])
    }
}
