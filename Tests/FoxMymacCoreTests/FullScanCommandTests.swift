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

    func testDatenvolumeScanUeberstehtGesperrteOrdner() throws {
        assertUsable(try entries(AdminCommands.osascriptAdmin(command: AdminCommands.fullScanDataVolume)))
    }

    func testExternesLaufwerkMitSonderzeichenUndGesperrtemOrdner() throws {
        let volume = root.appendingPathComponent("Fotos 'ü'; \"y\"")
        try FileManager.default.createDirectory(at: volume.appendingPathComponent("Musik/zu"), withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: volume.path + "/Musik/zu")
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: volume.path + "/Musik/zu") }

        let call = AdminCommands.duExternal(volume: volume.path)
        let result = ShellRunner.execute(call.path, call.arguments)
        let tree = try XCTUnwrap(FullScanParsing.tree(from: FullScanParsing.parseDu(result.output), root: volume.path))
        XCTAssertEqual(tree.children.map(\.name), ["Musik"])
        XCTAssertEqual(FullScanParsing.failureReason(fromDuErrors: result.errorOutput), "Permission denied")
    }
}
