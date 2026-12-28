import XCTest
@testable import FoxMymacCore

/// Führt die echten osascript-Aufrufe des Komplett-Scans aus, nur ohne Admin-Abfrage und auf einem
/// Testordner. Der Ordner enthält einen gesperrten Unterordner: `du` meldet dann Exit-Code 1, so wie
/// auf jedem echten Mac mit geschützten Ordnern.
final class FullScanCommandTests: XCTestCase {
    private var root: URL!
    private var locked: URL { root.appendingPathComponent("gesperrt") }

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .resolvingSymlinksInPath()
            .appendingPathComponent("fox_mymac-test-\(UUID().uuidString)")
        for name in ["Bilder", "gesperrt"] {
            try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        try Data(count: 64 * 1024).write(to: root.appendingPathComponent("Bilder/ä b.bin"))
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked.path)
    }

    override func tearDownWithError() throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path)
        try FileManager.default.removeItem(at: root)
    }

    private func entries(_ call: (path: String, arguments: [String])) throws -> [DuEntry] {
        var arguments = call.arguments
        arguments[1] = arguments[1]
            .replacingOccurrences(of: " with administrator privileges", with: "")
            .replacingOccurrences(of: "/System/Volumes/Data", with: root.path)
        let output = try XCTUnwrap(ShellRunner.run(call.path, arguments), "osascript hat das Ergebnis verworfen")
        return FullScanParsing.parseDu(output)
    }

    private func assertUsable(_ entries: [DuEntry], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(entries.contains { $0.path == root.path }, file: file, line: line)
        XCTAssertTrue(entries.contains { $0.path == root.path + "/Bilder" && $0.kb >= 64 }, file: file, line: line)
    }

    func testEinAufrufMisstAlleLaufwerkeTrotzGesperrterOrdner() throws {
        // Leerzeichen, Anführungszeichen und `;` im Laufwerksnamen dürfen nichts anderes auslösen.
        let second = root.deletingLastPathComponent().appendingPathComponent("fox 'x'; \"y\" \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: second.appendingPathComponent("Musik"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: second) }

        let all = try entries(AdminCommands.fullScan(volumes: [second.path]))
        assertUsable(all)
        XCTAssertEqual(Set(FullScanParsing.entries(all, under: second.path).map(\.path)), [second.path, second.path + "/Musik"])
    }
}
