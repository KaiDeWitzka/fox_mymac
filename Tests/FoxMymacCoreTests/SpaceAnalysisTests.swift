import XCTest
@testable import FoxMymacCore

final class SpaceAnalysisTests: XCTestCase {

    private func input(_ mutate: (inout SpaceAnalysisInput) -> Void) -> SpaceAnalysisInput {
        var i = SpaceAnalysisInput()
        mutate(&i)
        return i
    }

    // MARK: Regeln mit Grenzwerten

    func testXcodeRuleThreshold() {
        let below = SpaceAnalysis.suggestions(from: input { $0.xcodeBytes = SpaceAnalysis.gb })
        XCTAssertFalse(below.contains { $0.id == "a36-xcode" })
        let above = SpaceAnalysis.suggestions(from: input { $0.xcodeBytes = SpaceAnalysis.gb + 1 })
        XCTAssertEqual(above.first?.id, "a36-xcode")
        XCTAssertEqual(above.first?.targetSection, "cleanup")
    }

    func testCacheRuleThreshold500MB() {
        XCTAssertTrue(SpaceAnalysis.suggestions(from: input { $0.cacheBytes = 500 * SpaceAnalysis.mb }).isEmpty)
        XCTAssertFalse(SpaceAnalysis.suggestions(from: input { $0.cacheBytes = 500 * SpaceAnalysis.mb + 1 }).isEmpty)
    }

    func testBackupRuleAge180Days() {
        XCTAssertTrue(SpaceAnalysis.suggestions(from: input { $0.backupBytes = 10 * SpaceAnalysis.gb; $0.oldestBackupAgeDays = 180 }).isEmpty)
        let hits = SpaceAnalysis.suggestions(from: input { $0.backupBytes = 10 * SpaceAnalysis.gb; $0.oldestBackupAgeDays = 181 })
        XCTAssertEqual(hits.first?.id, "a36-backups")
    }

    func testOldDownloadsNeedSumAbove500MB() {
        XCTAssertTrue(SpaceAnalysis.suggestions(from: input { $0.oldDownloadsBytes = 500 * SpaceAnalysis.mb }).isEmpty)
        XCTAssertEqual(SpaceAnalysis.suggestions(from: input { $0.oldDownloadsBytes = 500 * SpaceAnalysis.mb + 1 }).first?.targetSection, "downloads")
    }

    func testLogsRule200MB() {
        XCTAssertTrue(SpaceAnalysis.suggestions(from: input { $0.logsBytes = 200 * SpaceAnalysis.mb }).isEmpty)
        XCTAssertEqual(SpaceAnalysis.suggestions(from: input { $0.logsBytes = 200 * SpaceAnalysis.mb + 1 }).first?.targetSection, "logs")
    }

    func testTrashAndSnapshotsAreHintsOnly() {
        let s = SpaceAnalysis.suggestions(from: input { $0.trashBytes = 2 * SpaceAnalysis.gb; $0.localSnapshotsCount = 3 })
        XCTAssertEqual(s.first(where: { $0.id == "a36-trash" })?.actionTitle, "Im Finder zeigen")
        XCTAssertEqual(s.first(where: { $0.id == "a36-trash" })?.finderPath, NSHomeDirectory() + "/.Trash")
        let tm = s.first { $0.id == "a36-tm" }
        XCTAssertEqual(tm?.targetSection, nil)
        XCTAssertEqual(tm?.estimatedBytes, 0)
    }

    // MARK: Ausschlüsse

    func testLargeFileExclusions() {
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Library/Caches/foo", isCloudOnly: false))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Library/Photos Library.photoslibrary/a.jpg", isCloudOnly: false))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/VM.vmwarevm/disk.vmdk", isCloudOnly: false))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/utm-vm.utm/x", isCloudOnly: false))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Documents/file.icloud", isCloudOnly: true))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/.Trash/alt.zip", isCloudOnly: false))
        XCTAssertFalse(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Documents/big.zip", isCloudOnly: false))
        // Regression: Mediatheken liegen meist außerhalb von ~/Library, die Dateien stecken im Paket.
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Pictures/Photos Library.photoslibrary/originals/a.heic", isCloudOnly: false))
        XCTAssertTrue(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Parallels/Win.pvm/disk.hdd", isCloudOnly: false))
        XCTAssertFalse(SpaceAnalysis.isExcludedFromLargeFiles(path: "/Users/x/Movies/urlaub.mov", isCloudOnly: false))
    }

    // MARK: plan

    func testPlanWithoutTargetReturnsAllSorted() {
        let s = SpaceAnalysis.suggestions(from: input { i in
            i.xcodeBytes = 5 * SpaceAnalysis.gb
            i.logsBytes = 300 * SpaceAnalysis.mb
        })
        let p = SpaceAnalysis.plan(s, targetBytes: nil)
        XCTAssertEqual(p.selected.count, 2)
        XCTAssertEqual(p.selected[0].id, "a36-xcode")
        XCTAssertTrue(p.rest.isEmpty)
    }

    func testPlanWithTargetPicksFewestSteps() {
        let s = [
            SpaceSuggestion(id: "a", title: "", reason: "", estimatedBytes: 10 * SpaceAnalysis.gb, targetSection: nil, actionTitle: ""),
            SpaceSuggestion(id: "b", title: "", reason: "", estimatedBytes: 6 * SpaceAnalysis.gb, targetSection: nil, actionTitle: ""),
            SpaceSuggestion(id: "c", title: "", reason: "", estimatedBytes: 5 * SpaceAnalysis.gb, targetSection: nil, actionTitle: "")
        ]
        let p = SpaceAnalysis.plan(s, targetBytes: 12 * SpaceAnalysis.gb)
        XCTAssertEqual(p.selected.map(\.id), ["a", "b"]) // 16 GB >= 12 GB, nur 2 Schritte
        XCTAssertEqual(p.rest.map(\.id), ["c"])
    }

    /// Regression: Der Plan nahm immer das Größte zuerst, auch wenn darunter Wichtiges sein kann.
    func testPlanNimmtUnbedenklichesZuerst() {
        let s = SpaceAnalysis.suggestions(from: input {
            $0.archiveBytes = 30 * SpaceAnalysis.gb
            $0.cacheBytes = 4 * SpaceAnalysis.gb
            $0.xcodeBytes = 6 * SpaceAnalysis.gb
            $0.localSnapshotsCount = 1
        })
        XCTAssertEqual(SpaceAnalysis.plan(s, targetBytes: 9 * SpaceAnalysis.gb).selected.map(\.id), ["a36-xcode", "a36-caches"])
        XCTAssertEqual(SpaceAnalysis.plan(s, targetBytes: 11 * SpaceAnalysis.gb).selected.map(\.id), ["a36-xcode", "a36-caches", "a36-archives"])
    }

    /// Regression: Ein alter, großer Installer zählte dreimal.
    func testJedeDateiZaehltNurEinmal() {
        let dmg = SpaceItem(path: "/Users/x/Downloads/App.dmg", bytes: 2 * SpaceAnalysis.gb)
        let zip = SpaceItem(path: "/Users/x/Downloads/alt.zip", bytes: 3 * SpaceAnalysis.gb)
        let movie = SpaceItem(path: "/Users/x/Movies/a.mov", bytes: 4 * SpaceAnalysis.gb)
        let result = SpaceAnalysis.withoutDuplicates(input {
            $0.xcodeBytes = 7
            $0.items = ["a36-installer": [dmg], "a36-downloads": [dmg, zip], "a36-bigold": [dmg, zip, movie]]
        })
        XCTAssertEqual(result.installerBytes, dmg.bytes)
        XCTAssertEqual(result.oldDownloadsBytes, zip.bytes)
        XCTAssertEqual(result.bigOldFilesBytes, movie.bytes)
        XCTAssertEqual(result.items["a36-bigold"], [movie])
        XCTAssertEqual(result.xcodeBytes, 7)
    }

    func testPlanTargetUnreachableKeepsAll() {
        let s = [SpaceSuggestion(id: "a", title: "", reason: "", estimatedBytes: 1 * SpaceAnalysis.gb, targetSection: nil, actionTitle: "")]
        let p = SpaceAnalysis.plan(s, targetBytes: 100 * SpaceAnalysis.gb)
        XCTAssertEqual(p.selected.map(\.id), ["a"])
        XCTAssertTrue(p.rest.isEmpty)
    }

    // MARK: Einzelne Fundstellen und Schnappschüsse (D-NEU)

    /// Regression: Die Analyse zeigte nur Summen; was dahintersteckt, war nicht einsehbar.
    func testSuggestionsCarryTheirItemsSortedBySize() {
        let small = SpaceItem(path: "/Users/x/Movies/a.mov", bytes: 2 * SpaceAnalysis.gb)
        let large = SpaceItem(path: "/Users/x/Movies/b.mov", bytes: 5 * SpaceAnalysis.gb)
        let s = SpaceAnalysis.suggestions(from: input {
            $0.bigOldFilesBytes = 7 * SpaceAnalysis.gb
            $0.items = ["a36-bigold": [small, large]]
        })
        XCTAssertEqual(s.first?.id, "a36-bigold")
        XCTAssertEqual(s.first?.items, [large, small])
        XCTAssertEqual(large.name, "b.mov")
    }

    /// Regression: Die Kopfzeile von tmutil zählte als Schnappschuss, der Hinweis kam deshalb immer.
    func testSnapshotCountIgnoresHeaderLine() {
        XCTAssertEqual(SpaceAnalysis.snapshotCount(fromTmutil: "Snapshots for disk /:\n"), 0)
        XCTAssertEqual(SpaceAnalysis.snapshotCount(fromTmutil: """
        Snapshots for disk /:
        com.apple.TimeMachine.2026-12-25-080000.local
        com.apple.TimeMachine.2026-12-25-090000.local
        """), 2)
        XCTAssertEqual(SpaceAnalysis.snapshotCount(fromTmutil: nil), 0)
    }
}
