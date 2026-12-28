import XCTest
@testable import FoxMymacCore

final class SleepParsingTests: XCTestCase {

    /// Aufbau wie `pmset -g assertions` unter macOS 26.
    func testActiveBlockersExtractsProcessNames() {
        let output = """
        2026-12-28 09:16:13 +0000
        Assertion status system-wide:
           PreventUserIdleDisplaySleep    1
           PreventUserIdleSystemSleep     1
        Listed by owning process:
           pid 161(WindowServer): [0x0000000c00098027] 00:02:18 UserIsActive named: "com.apple.iohideventsystem"
           pid 99(powerd): [0x0000000800018000] 00:02:22 PreventUserIdleSystemSleep named: "Powerd - Prevent sleep while display is on"
           pid 291(Example Helper): [0x0000001600018036] 00:02:08 PreventUserIdleSystemSleep named: "Beispiel"
           pid 291(Example Helper): [0x0000001600058035] 00:02:08 NoDisplaySleepAssertion named: "Beispiel"
           pid 300(backupd): [0x0000001600018037] 00:00:08 PreventUserIdleSystemSleep named: "Backup"
        """
        XCTAssertEqual(SleepParsing.activeBlockers(fromAssertions: output), ["Example Helper", "backupd"])
    }

    func testRecentEventsFiltersAndTrims() {
        let output = """
        2026-12-17 03:00:00 +0100 Sleep               \tEntering Sleep state due to 'Maintenance Sleep'
        2026-12-17 03:05:00 +0100 DarkWake            \tDarkWake from Deep Idle [CDNP]
        2026-12-17 08:00:00 +0100 Assertions          \tPID 291(addonsd) Created NoDisplaySleepAssertion
        2026-12-17 09:00:00 +0100 Wake                \tWake from Deep Idle [CDNVA] : due to UserActivity
        2026-12-17 09:00:01 +0100 Wake Requests       \t[process=mDNSResponder]
        """
        let events = SleepParsing.recentEvents(fromLog: output, maxEntries: 10)
        XCTAssertEqual(events.first, "2026-12-17 03:00:00 +0100 Sleep Entering Sleep state due to 'Maintenance Sleep'")
        XCTAssertFalse(events.contains { $0.contains("Assertions") })
        XCTAssertFalse(events.contains { $0.contains("Wake Requests") })
        XCTAssertEqual(events.count, 3)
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
