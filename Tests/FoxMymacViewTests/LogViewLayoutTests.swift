import AppKit
import SwiftUI
import XCTest
@testable import fox_mymac

/// Das Protokoll steht auch in der Seitenleiste und darf dort nicht höher werden als das Fenster,
/// sonst bleibt das ganze Fenster leer (gleicher Fehler wie in StorageViewLayoutTests).
@MainActor
final class LogViewLayoutTests: XCTestCase {
    func testMindesthoehePasstInsFenster() {
        for width in [0, 680] as [CGFloat] {
            let height = NSHostingController(rootView: LogView(showsTitle: true))
                .sizeThatFits(in: CGSize(width: width, height: 0)).height
            XCTAssertLessThanOrEqual(height, 600, "Mindesthöhe bei Breite \(width): \(height) pt")
        }
    }
}
