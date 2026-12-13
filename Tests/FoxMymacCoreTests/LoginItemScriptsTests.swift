import XCTest
@testable import FoxMymacCore

final class LoginItemScriptsTests: XCTestCase {
    /// Ein Name, der bei Einsetzen in den Skripttext eine Shell-Anweisung ausführen würde.
    private let maliciousName = #"x" & (do shell script "touch /tmp/fox_mymac_pwn") & ""#

    func testRemovePassesNameAsArgumentNotInsideScript() {
        let invocation = LoginItemScripts.remove(name: maliciousName)
        XCTAssertEqual(invocation.arguments, ["-", maliciousName])
        let script = invocation.standardInput ?? ""
        XCTAssertFalse(script.contains(maliciousName), "Name darf nicht im Skripttext stehen")
        XCTAssertTrue(script.contains("item 1 of argv"))
    }

    func testRemoveTreatsNameStartingWithDashAsArgument() {
        let invocation = LoginItemScripts.remove(name: "-e")
        XCTAssertEqual(invocation.arguments, ["-", "-e"])
    }

    func testAddPassesPathAsArgumentNotInsideScript() throws {
        let path = #"/Applications/Bo"se.app"#
        let invocation = try LoginItemScripts.add(appPath: path)
        XCTAssertEqual(invocation.arguments, ["-", path])
        XCTAssertFalse((invocation.standardInput ?? "").contains(path))
    }

    func testAddRejectsRelativePath() {
        XCTAssertThrowsError(try LoginItemScripts.add(appPath: "Applications/Safari.app")) { error in
            XCTAssertEqual(error as? AppPathError, .notAbsolute)
        }
    }

    func testAddRejectsPathThatIsNotAnApplication() {
        XCTAssertThrowsError(try LoginItemScripts.add(appPath: "/usr/bin/true")) { error in
            XCTAssertEqual(error as? AppPathError, .notAnApplication)
        }
    }

    func testAddAcceptsApplicationPathWithTrailingSlash() throws {
        XCTAssertNoThrow(try LoginItemScripts.add(appPath: "/Applications/Safari.app/"))
    }

    func testParseListSplitsNameAndPath() {
        let parsed = LoginItemScripts.parseList("Alpha|/Applications/Alpha.app\nBeta|/Applications/Beta.app")
        XCTAssertEqual(parsed.map(\.name), ["Alpha", "Beta"])
        XCTAssertEqual(parsed.map(\.path), ["/Applications/Alpha.app", "/Applications/Beta.app"])
    }
}

#if os(macOS)
/// Prüft den Übergabeweg mit dem echten osascript, ohne System Events anzusprechen.
final class OsascriptRunnerTests: XCTestCase {
    private let echoScript = """
    on run argv
        return item 1 of argv
    end run
    """

    func testValuesArriveVerbatimInArgv() throws {
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: OsascriptInvocation.executablePath))
        let values = [
            #"x" & (do shell script "touch /tmp/fox_mymac_pwn") & ""#,
            "-e",
            "Übersicht mit Umlauten"
        ]
        for value in values {
            let output = OsascriptRunner.run(OsascriptInvocation(script: echoScript, values: [value]))
            XCTAssertEqual(output, value)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: "/tmp/fox_mymac_pwn"))
    }
}
#endif
