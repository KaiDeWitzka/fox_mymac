import XCTest
@testable import FoxMymacCore

/// Regression: `run` wartete auf das Prozessende, bevor es die Ausgabe las. Ab rund 64 KB ist die Pipe
/// voll und beide Seiten warten aufeinander, z. B. bei `pmset -g log`.
final class ShellRunnerTests: XCTestCase {
    private final class Box: @unchecked Sendable { var lines = 0 }

    private func lineCount(_ call: @escaping @Sendable () -> String?) -> Int? {
        let box = Box()
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            box.lines = call()?.split(separator: "\n").count ?? -1
            done.signal()
        }
        return done.wait(timeout: .now() + 15) == .success ? box.lines : nil
    }

    func testRunLiestGrosseAusgaben() {
        XCTAssertEqual(lineCount { ShellRunner.run("/usr/bin/seq", ["1", "100000"]) }, 100_000)
    }

    func testRunWithStatusLiestGrosseAusgaben() {
        XCTAssertEqual(lineCount { ShellRunner.runWithStatus("/usr/bin/seq", ["1", "100000"]).output }, 100_000)
    }
}
