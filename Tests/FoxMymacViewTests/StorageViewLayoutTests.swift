import AppKit
import SwiftUI
import XCTest
@testable import fox_mymac
import FoxMymacCore

/// Regression: Nach dem Klick auf „Speicher“ war das Fenster leer, auch die Seitenleiste fehlte.
/// Die Ansicht verlangte mehr Höhe, als das Fenster hat; das ganze Fenster-Layout wuchs dadurch
/// über den sichtbaren Bereich hinaus. NavigationSplitView fragt die Mindestgröße mit sehr kleiner
/// Breite ab, deshalb wird hier auch mit Breite 0 gemessen.
@MainActor
final class StorageViewLayoutTests: XCTestCase {

    /// Mindesthöhe des Fensters (fox_mymacApp).
    private let windowMinHeight: CGFloat = 600

    private func minimumHeight(width: CGFloat) -> CGFloat {
        let view = StorageView(
            scanner: DiskScanner(),
            spaceAnalysis: SpaceAnalysisService(),
            fullScan: FullScanService(),
            ai: AIService(),
            selection: .constant(SidebarModel.overview)
        )
        .environment(UndoService())
        return NSHostingController(rootView: view)
            .sizeThatFits(in: CGSize(width: width, height: 0)).height
    }

    func testMinimumHeightFitsWindowAtZeroWidth() {
        let height = minimumHeight(width: 0)
        XCTAssertLessThanOrEqual(height, windowMinHeight, "Mindesthöhe bei Breite 0: \(height) pt")
    }

    func testMinimumHeightFitsWindowAtNormalWidth() {
        let height = minimumHeight(width: 680)
        XCTAssertLessThanOrEqual(height, windowMinHeight, "Mindesthöhe bei Breite 680: \(height) pt")
    }
}
