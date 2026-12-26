import XCTest
@testable import FoxMymacCore

final class LocalAITests: XCTestCase {

    func testExplainContextContainsMetadataOnly() {
        let ctx = LocalAI.explainContext(
            title: "Xcode-Abfälle", detail: "DerivedData", sizeBytes: 5_000_000_000,
            date: Date(timeIntervalSince1970: 1_700_000_000),
            label: "com.example.agent", bundleID: "com.example.app", signature: "Developer ID …"
        )
        XCTAssertTrue(ctx.contains("Xcode-Abfälle"))
        XCTAssertTrue(ctx.contains("com.example.app"))
        XCTAssertFalse(ctx.contains("/Users/")) // keine Pfade
    }

    func testStripForeignUserPaths() {
        let ctx = "Eintrag: a\nPfad: /Users/anna/geheim\nEigener: /Users/kai/x"
        let cleaned = LocalAI.stripForeignUserPaths(ctx, ownHome: "/Users/kai")
        XCTAssertFalse(cleaned.contains("/Users/anna"))
        XCTAssertTrue(cleaned.contains("/Users/kai/x"))
    }

    func testAllToolsReadOnly() {
        XCTAssertTrue(LocalAI.allToolsReadOnly(LocalAI.allowedTools))
        XCTAssertFalse(LocalAI.allToolsReadOnly([AIToolSpec(name: "delete_file", readOnly: false)]))
        XCTAssertEqual(LocalAI.allowedTools.map(\.name), ["get_scan_overview", "get_suggestions"])
    }

    func testPromptsAreConstants() {
        XCTAssertTrue(AIPrompt.explainInstruction.contains("Automatisch erzeugt"))
        XCTAssertTrue(AIPrompt.summaryInstruction.contains("2–3 Sätze"))
    }

    /// Regression: Die KI bekam rohe Byte-Zahlen und gab sie so wieder.
    func testContextUsesReadableSize() {
        let ctx = LocalAI.explainContext(title: "Caches", detail: "", sizeBytes: 5_000_000_000, date: nil)
        XCTAssertTrue(ctx.contains("GB"), ctx)
        XCTAssertFalse(ctx.contains("5000000000"), ctx)
    }
}
