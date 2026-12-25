import AppKit
import XCTest
@testable import fox_mymac

/// Regression: Aus Xcode oder per `swift run` läuft die App ohne App-Paket. macOS behandelt sie dann
/// nicht als normale App, Tastatureingaben gingen an Xcode und das Feld „Ziel in GB“ blieb leer.
@MainActor
final class AppActivationTests: XCTestCase {
    func testLaunchMakesAppRegular() {
        AppDelegate().applicationDidFinishLaunching(
            Notification(name: NSApplication.didFinishLaunchingNotification, object: NSApplication.shared)
        )
        XCTAssertEqual(NSApplication.shared.activationPolicy(), .regular)
    }
}
