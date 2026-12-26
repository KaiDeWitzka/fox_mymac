import AppKit
import SwiftUI
import XCTest
@testable import fox_mymac

@MainActor
final class ZZSnapshotTmpTests: XCTestCase {
    func testSnapshot() async throws {
        for (name, appearance) in [("hell", NSAppearance.Name.aqua), ("dunkel", .darkAqua)] {
            let view = NSHostingView(rootView: MaintenanceView(sleep: SleepService(), maintenance: MaintenanceService())
                .frame(width: 1300, height: 700).background(Color(nsColor: .windowBackgroundColor)))
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1300, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: appearance)
            window.contentView = view
            window.orderFront(nil)
            try await Task.sleep(for: .seconds(3))
            let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: rep)
            let data = try XCTUnwrap(rep.representation(using: .jpeg, properties: [.compressionFactor: 0.6]))
            for line in data.base64EncodedString(options: .lineLength76Characters).split(whereSeparator: \.isNewline) {
                print("SNAP-\(name):\(line)")
            }
            window.orderOut(nil)
        }
    }
}
