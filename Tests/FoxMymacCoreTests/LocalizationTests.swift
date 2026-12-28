import XCTest
@testable import FoxMymacCore

final class LocalizationTests: XCTestCase {
    private func file(_ language: String, _ name: String) -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/\(language).lproj/\(name)")
    }

    private func help(_ language: String) throws -> [HelpTopic] {
        try HelpContent.load(from: file(language, "Help.json")).topics
    }

    func testJederBereichHatEinHilfethema() throws {
        for language in ["de", "en"] {
            let ids = try help(language).map(\.id)
            XCTAssertEqual(Set(ids).count, ids.count, language)
            XCTAssertEqual(Set(ids), Set(SidebarModel.all.map(\.id) + ["start", "privacy"]), language)
        }
    }

    func testHilfeIstInBeidenSprachenGleichAufgebaut() throws {
        for (german, english) in zip(try help("de"), try help("en")) {
            XCTAssertEqual(german.id, english.id)
            XCTAssertEqual(german.results.count, english.results.count, german.id)
            XCTAssertEqual(german.tips.count, english.tips.count, german.id)
            XCTAssertNotEqual(german.text, english.text, german.id)
        }
    }

    func testHilfeSuche() throws {
        let topics = try help("de")
        XCTAssertEqual(topics.filter { $0.matches("  ") }.count, topics.count)
        XCTAssertTrue(topics.filter { $0.matches("filevault") }.map(\.id).contains("security"))
        XCTAssertTrue(topics.filter { $0.matches("gibtesnicht") }.isEmpty)
    }

    /// macOS muss die Tabellen lesen können; ein Syntaxfehler ließe alle Texte deutsch.
    func testTextTabellenSindLesbar() throws {
        for language in ["de", "en"] {
            let table = try XCTUnwrap(NSDictionary(contentsOf: file(language, "Localizable.strings")) as? [String: String], language)
            XCTAssertEqual(table["Übersicht"], language == "de" ? "Übersicht" : "Overview")
            XCTAssertNotNil(NSDictionary(contentsOf: file(language, "InfoPlist.strings")), language)
        }
    }

    func testSprachcode() {
        XCTAssertEqual(AppLanguage.code(for: "de"), "de")
        XCTAssertEqual(AppLanguage.code(for: "de-AT"), "de")
        XCTAssertEqual(AppLanguage.code(for: "en"), "en")
        XCTAssertEqual(AppLanguage.code(for: nil), "de")
        XCTAssertTrue(AIPrompt.localizedExplain(language: "en").contains("Answer in English"))
        XCTAssertTrue(AIPrompt.localizedSummary(language: "de").contains("auf Deutsch"))
    }

    func testSprachwahlGiltNurFuerDieApp() throws {
        let domain = "dev.fox.foxmymac.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }

        // Die Sprachen des Macs sind über `defaults` sichtbar, zählen aber nicht als eigene Wahl.
        XCTAssertNotNil(defaults.array(forKey: LanguageChoice.key))
        XCTAssertEqual(LanguageChoice.load(domain: domain, from: defaults), .system)

        for choice in [LanguageChoice.en, .de, .system] {
            choice.save(to: defaults)
            XCTAssertEqual(LanguageChoice.load(domain: domain, from: defaults), choice)
        }

        // So trägt macOS die Wahl unter „Sprache & Region“ ein.
        defaults.set(["en-DE", "de-DE"], forKey: LanguageChoice.key)
        XCTAssertEqual(LanguageChoice.load(domain: domain, from: defaults), .en)
    }
}
