import XCTest
@testable import FoxMymacCore

final class SleepParsingTests: XCTestCase {

    func testActiveBlockersExtractsProcessNames() {
        let output = """
        2026-12-17 10:00:00 -0800
        Assertion status system-wide:
        PreventUserIdleDisplaySleep    0
        PreventUserIdleSystemSleep     1 by com.example.backupd
        IODisplayWrangler              1 by WindowServer
        """
        XCTAssertEqual(SleepParsing.activeBlockers(fromAssertions: output), ["com.example.backupd"])
    }

    func testActiveBlockersDeduplicates() {
        let output = """
        PreventUserIdleSystemSleep 1 by com.example.agent
        PreventUserIdleSystemSleep 1 by com.example.agent
        """
        XCTAssertEqual(SleepParsing.activeBlockers(fromAssertions: output), ["com.example.agent"])
    }

    func testRecentEventsFiltersAndTrims() {
        let output = """
        2026-12-17 03:00:00 +0100 Sleep Entering Sleep state due to 'Maintenance Sleep'
        2026-12-17 03:05:00 +0100 Wake reason: RTC (Alarm)
        2026-12-17 08:00:00 +0100 some other log line
        2026-12-17 09:00:00 +0100 Sleep Entering Sleep state due to 'Idle Sleep'
        """
        let events = SleepParsing.recentEvents(fromLog: output, maxEntries: 10)
        XCTAssertEqual(events.count, 3)
        XCTAssertFalse(events.contains { $0.contains("other log line") })
    }
}

final class MaintenanceCommandsTests: XCTestCase {

    func testRebuildLaunchServicesUsesFixedArgs() {
        let cmd = MaintenanceCommands.rebuildLaunchServices()
        XCTAssertTrue(cmd.path.hasSuffix("lsregister"))
        XCTAssertEqual(cmd.arguments, ["-kill", "-r", "-domain", "local", "-domain", "user"])
    }

    func testResetQuickLookCache() {
        let cmd = MaintenanceCommands.resetQuickLookCache()
        XCTAssertEqual(cmd.arguments, ["-r", "cache"])
    }

    func testRestartFinderDockKillsExactlyThreeProcesses() {
        let cmds = MaintenanceCommands.restartFinderDock()
        XCTAssertEqual(cmds.map(\.arguments), [["Finder"], ["Dock"], ["SystemUIServer"]])
        XCTAssertTrue(cmds.allSatisfy { $0.path == "/usr/bin/killall" })
    }

    /// Die Ansicht zeigt die Aktionen in dieser Reihenfolge: erst ohne, dann mit Admin-Passwort.
    func testActionsListAdminLast() {
        XCTAssertEqual(MaintenanceAction.allCases.map(\.needsAdmin), [false, false, false, true, true])
        XCTAssertTrue(MaintenanceAction.allCases.allSatisfy { !$0.title.isEmpty && !$0.detail.isEmpty })
        XCTAssertEqual(Set(MaintenanceAction.allCases.map(\.title)).count, 5)
    }
}
