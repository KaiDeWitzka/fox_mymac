import XCTest
@testable import FoxMymacCore

final class ResourceParsingTests: XCTestCase {

    func testParsePsSkipsHeaderAndBrokenLines() {
        let out = """
          PID  %CPU  %MEM    RSS COMMAND
            1  12.5   0.4  81920 /sbin/launchd
          420   0.0   0.1  40960 /Applications/Safari.app/Contents/MacOS/Safari
        kaputt
          700  99.9   8.0 999999 /usr/libexec/syspolicyd
        """
        let result = ResourceParsing.parsePs(out)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result[0].pid, 1)
        XCTAssertEqual(result[0].memBytes, 81920 * 1024)
        XCTAssertTrue(result[2].command.contains("syspolicyd"))
    }

    func testTopByCPU() {
        let ps = ResourceParsing.parsePs("PID %CPU %MEM RSS COMMAND\n1 1.0 0.1 1000 a\n2 50.0 0.1 1000 b\n3 10.0 0.1 1000 c\n")
        let top = ResourceParsing.top(ps, byCPU: 2)
        XCTAssertEqual(top.map(\.pid), [2, 3])
    }
}
