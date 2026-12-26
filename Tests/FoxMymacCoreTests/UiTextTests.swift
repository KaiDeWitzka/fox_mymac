import XCTest

/// Regression: Katalognummern wie „(A36)“ oder „(C21)“ standen in der Oberfläche. Sie gehören in
/// Kommentare und Dokumentation. Geprüft werden alle Texte im Quellcode der App.
final class UiTextTests: XCTestCase {
    func testNoCatalogCodesInTexts() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources")
        let files = try XCTUnwrap(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        // Buchstabe A–G und ein oder zwei Ziffern als eigenes Wort innerhalb eines Textes.
        let code = try NSRegularExpression(pattern: #""[^"]*\b[A-G][0-9]{1,2}\b[^"]*""#)
        var checked = 0
        var hits: [String] = []
        for case let file as URL in files where file.pathExtension == "swift" {
            checked += 1
            for line in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n") {
                let text = line.trimmingCharacters(in: .whitespaces)
                if text.hasPrefix("//") { continue }
                if code.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
                    hits.append("\(file.lastPathComponent): \(text)")
                }
            }
        }
        XCTAssertGreaterThan(checked, 20, "Quellcode nicht gefunden: \(sources.path)")
        XCTAssertEqual(hits, [], hits.joined(separator: "\n"))
    }
}
