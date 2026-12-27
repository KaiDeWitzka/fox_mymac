import XCTest
@testable import FoxMymacCore

final class LogRedactorTests: XCTestCase {
    private let redactor = LogRedactor(home: "/Users/erika", names: ["erika", "Erika Muster", "Erikas-Mac.local", "Erikas-Mac"])

    /// Das Protokoll landet in öffentlichen Fehlermeldungen. Nichts davon darf durchkommen.
    func testEntferntPersoenlicheAngaben() {
        let secrets: [(text: String, secret: String)] = [
            ("Serial Number (system): ABCD123XYZ", "ABCD123XYZ"),
            ("UUID 01234567-89AB-CDEF-0123-456789ABCDEF", "01234567"),
            ("Fehler in /Users/erika/Desktop/Kündigung 2026.pdf", "Kündigung"),
            ("Fehler in /Users/anna/Fotos", "anna"),
            ("Volume /Volumes/Backup Erika/x", "Backup"),
            ("Konto Erika Muster gesperrt", "Muster"),
            ("user ERIKA not found", "ERIKA"),
            ("host Erikas-Mac.local", "Erikas"),
            ("mail an erika.m@example.org", "example.org"),
            ("en0 aa:bb:cc:dd:ee:ff", "aa:bb"),
            ("inet 192.0.2.17", "192.0.2.17")
        ]
        for (text, secret) in secrets {
            let cleaned = redactor.clean(text)
            XCTAssertFalse(cleaned.contains(secret), "\(secret) steht noch in: \(cleaned)")
        }
    }

    func testBehaeltWasZurFehlersucheTaugt() {
        XCTAssertEqual(redactor.clean("fdesetup status | exit 1 | 0.12 s | Operation not permitted"),
                       "fdesetup status | exit 1 | 0.12 s | Operation not permitted")
        XCTAssertEqual(redactor.clean("system_profiler SPPowerDataType -json"), "system_profiler SPPowerDataType -json")
        XCTAssertEqual(redactor.clean("/Users/erika/Library/Caches/com.example.x"), "~/Library/…")
    }

    func testMachtAusMehrerenZeilenEineUndKuerzt() {
        XCTAssertEqual(redactor.clean(" a\n\n b \n"), "a b")
        XCTAssertEqual(redactor.clean(String(repeating: "x ", count: 400)).count, 301)
    }

    func testBefehlsnameOhnePfadeUndKennungen() {
        XCTAssertEqual(LogRedactor.commandLabel(path: "/usr/bin/fdesetup", arguments: ["status"]), "fdesetup status")
        XCTAssertEqual(LogRedactor.commandLabel(path: "/usr/bin/defaults", arguments: ["read", "com.apple.screensaver"]), "defaults read com.apple.screensaver")
        XCTAssertEqual(LogRedactor.commandLabel(path: "/bin/launchctl", arguments: ["print", "gui/501/com.example.firma"]), "launchctl print")
        XCTAssertEqual(LogRedactor.commandLabel(path: "/usr/bin/codesign", arguments: ["-dv", "/Applications/Geheim.app"]), "codesign -dv")
        XCTAssertEqual(LogRedactor.commandLabel(path: "/usr/bin/osascript", arguments: ["-e", "tell application \"X\" to quit"]), "osascript -e")
    }
}

final class AppLogTests: XCTestCase {
    private var folder: URL!
    private var url: URL { folder.appendingPathComponent("fox/fox.log") }

    override func setUp() {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("fox_mymac-log-\(UUID().uuidString)")
    }

    override func tearDown() {
        AppLog.shared.stop()
        try? FileManager.default.removeItem(at: folder)
    }

    private func startedLog() -> AppLog {
        let log = AppLog()
        log.start(store: LogStore(url: url), redactor: LogRedactor(home: "/Users/erika", names: ["erika"]))
        return log
    }

    func testSchreibtVorDemStartNichts() {
        let log = AppLog()
        log.note("x")
        XCTAssertEqual(log.text(), "")
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testSchreibtGeschwaerztUndLiestNeuesteZuerst() {
        let log = startedLog()
        log.command("diskutil info", exitStatus: 1, seconds: 0.5, error: "kein Zugriff auf /Users/erika/Desktop/a.txt\n")
        log.command("csrutil status", exitStatus: 0, seconds: 0.1, error: "wird bei Erfolg weggelassen")
        let entries = log.entries()
        XCTAssertEqual(entries.map(\.level), [.ok, .failure, .start])
        XCTAssertEqual(entries[0].message, "csrutil status | exit 0 | 0.10 s")
        XCTAssertEqual(entries[1].message, "diskutil info | exit 1 | 0.50 s | kein Zugriff auf ~/Desktop/…")
        XCTAssertFalse(log.text().contains("erika"))
    }

    func testDateiIstNurFuerDenBenutzerLesbar() throws {
        let log = startedLog()
        log.note("x")
        let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        XCTAssertEqual(mode, 0o600)
    }

    func testLoeschenUndWeiterschreiben() {
        let log = startedLog()
        log.delete()
        XCTAssertEqual(log.entries(), [])
        log.note("neu")
        XCTAssertEqual(log.entries().map(\.message), ["neu"])
    }

    func testDateiBleibtUnterDerGrenzeUndBehaeltDasNeueste() throws {
        let store = LogStore(url: url, maxBytes: 2_000)
        for number in 1...200 {
            store.append(LogEntry(date: Date(), level: .ok, message: "Eintrag \(number)"))
            let size = try XCTUnwrap(FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
            XCTAssertLessThanOrEqual(size, 2_000)
        }
        XCTAssertTrue(store.text().hasSuffix("Eintrag 200\n"))
        XCTAssertFalse(store.text().contains("Eintrag 1\n"))
    }

    func testAlteUndKaputteZeilenVerschwinden() {
        let store = LogStore(url: url, maxAgeDays: 14)
        let now = Date()
        store.append(LogEntry(date: now.addingTimeInterval(-15 * 86_400), level: .ok, message: "alt"))
        store.append(LogEntry(date: now.addingTimeInterval(-13 * 86_400), level: .ok, message: "jung"))
        store.removeExpired(now: now)
        XCTAssertFalse(store.text().contains("alt"))
        XCTAssertTrue(store.text().contains("jung"))
    }

    func testZeileLaesstSichWiederLesen() throws {
        let entry = LogEntry(date: Date(timeIntervalSince1970: 1_800_000_000), level: .failure, message: "a | exit 1 | b")
        XCTAssertEqual(LogEntry(line: entry.line), entry)
        XCTAssertNil(LogEntry(line: "kaputt"))
    }

    func testBefehleLandenImProtokoll() {
        AppLog.shared.start(store: LogStore(url: url), redactor: LogRedactor(home: "/Users/erika", names: []))
        XCTAssertNil(ShellRunner.run("/usr/bin/false", []))
        XCTAssertNotNil(ShellRunner.run("/usr/bin/true", [], logging: .failuresOnly))
        XCTAssertNil(ShellRunner.run("/usr/bin/false", [], logging: .none))
        XCTAssertNil(ShellRunner.run("/gibt/es/nicht", []))
        let messages = AppLog.shared.entries().filter { $0.level != .start }.map(\.message)
        XCTAssertEqual(messages.count, 2, "\(messages)")
        XCTAssertTrue(messages[1].hasPrefix("false | exit 1"), messages[1])
        XCTAssertTrue(messages[0].hasPrefix("nicht | exit -1"), messages[0])
    }

    func testOsascriptProtokolliertNurDenFehlercode() {
        XCTAssertEqual(OsascriptRunner.errorCode(in: "0:42: execution error: Can’t get login item \"Geheim\". (-1728)\n"), "AppleScript -1728")
        XCTAssertEqual(OsascriptRunner.errorCode(in: "irgendwas"), "")
    }

    func testUnklareSicherheitsausgabenWerdenErkannt() {
        XCTAssertTrue(SecurityCheck.fileVault.recognizes("FileVault is Off."))
        XCTAssertTrue(SecurityCheck.sip.recognizes("System Integrity Protection status: enabled."))
        for check in SecurityCheck.allCases { XCTAssertFalse(check.recognizes(""), check.rawValue) }
    }
}
