import AppKit
import SwiftUI
import XCTest
@testable import fox_mymac
import FoxMymacCore

/// VORLAEUFIG: Bild der Ansicht mit Beispieldaten fuer die Pruefung im CI-Log. Wird vor dem Merge entfernt.
@MainActor
final class TempSnapshotTests: XCTestCase {
    func testSnapshot() throws {
        let scanner = DiskScanner()
        let gb: Int64 = 1_000_000_000
        scanner.topLevel = [("Movies", 84), ("Documents", 31), ("Pictures", 12), ("Downloads", 4)].map {
            StorageEntry(name: $0.0, path: "/Users/beispiel/" + $0.0, sizeBytes: Int64($0.1) * gb)
        }
        scanner.statusMessage = "Fertig."
        let analysis = SpaceAnalysisService()
        analysis.suggestions = [
            SpaceSuggestion(id: "a", title: "Papierkorb leeren", reason: "liegt schon im Papierkorb", estimatedBytes: 3 * gb, targetSection: nil, actionTitle: "Im Finder zeigen", finderPath: "/tmp"),
            SpaceSuggestion(id: "b", title: "Alte Downloads", reason: "älter als 30 Tage", estimatedBytes: gb, targetSection: "downloads", actionTitle: "Anzeigen")
        ]
        analysis.suggestions[0].items = [SpaceItem(path: "/tmp/a.dmg", bytes: gb)]
        let scan = FullScanService()
        let root = "/System/Volumes/Data"
        let kb: Int64 = 1_000_000
        func tree(_ root: String, _ items: [(String, Int64)]) -> DuTreeNode {
            FullScanParsing.tree(from: items.map { DuEntry(kb: $0.1 * kb, path: root + $0.0) }, root: root)!
        }
        scan.results = [
            VolumeScan(name: "Dieser Mac", isInternal: true, tree: tree(root, [("", 420), ("/Users", 250), ("/Users/beispiel", 240), ("/Applications", 90), ("/Library", 40), ("/Library/Developer", 22), ("/private", 25), ("/opt", 10)])),
            VolumeScan(name: "USB Disk", isInternal: false, tree: tree("/Volumes/USB Disk", [("", 800), ("/Filme", 600), ("/Filme/2025", 300), ("/Archiv", 200)]))
        ]
        scan.statusMessage = "Scan fertig."
        let view = StorageView(scanner: scanner, spaceAnalysis: analysis, fullScan: scan, ai: AIService(), selection: .constant(SidebarModel.overview))
            .environment(UndoService()).environment(HelpNavigator())
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 1500), styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        let host = NSHostingView(rootView: view.frame(width: 700, height: 1500).background(Color.white))
        window.contentView = host
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(2))
        host.layoutSubtreeIfNeeded()
        let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        let data = try XCTUnwrap(rep.representation(using: .jpeg, properties: [.compressionFactor: 0.6]))
        let text = Array(data.base64EncodedString())
        for start in stride(from: 0, to: text.count, by: 1000) {
            print("SNAP:" + String(text[start..<min(start + 1000, text.count)]))
        }
    }
}
