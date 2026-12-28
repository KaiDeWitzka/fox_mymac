import XCTest
@testable import FoxMymacCore

final class SystemOutputParsingTests: XCTestCase {

    // MARK: - system_profiler JSON (itemsArray)

    func testItemsArrayFromTopLevelArray() {
        let json = #"[{"_name":"SPHardwareDataType","_items":[{"serial_number":"SERIAL0001","chip_type":"Apple M4","model_name":"Mac mini"}]}]"#
        let items = SystemOutputParsing.itemsArray(fromProfilerJSON: json)
        XCTAssertEqual(items?.first?["serial_number"] as? String, "SERIAL0001")
    }

    func testItemsArrayFromTopLevelDictionary() {
        // neuere macOS-Versionen liefern offenbar ein Dictionary statt eines Arrays
        let json = #"{"SPHardwareDataType":[{"_items":[{"serial_number":"ABC123"}]}]}"#
        let items = SystemOutputParsing.itemsArray(fromProfilerJSON: json)
        XCTAssertEqual(items?.first?["serial_number"] as? String, "ABC123")
    }

    /// Regression: So sieht die echte Ausgabe aus; die App verstand sie nicht und fragte alles doppelt ab.
    func testItemsArrayOhneVerschachtelung() {
        let json = #"{"SPHardwareDataType":[{"_name":"hardware_overview","serial_number":"SERIAL0001","model_name":"Mac mini"}]}"#
        let items = SystemOutputParsing.itemsArray(fromProfilerJSON: json)
        XCTAssertEqual(items?.first?["model_name"] as? String, "Mac mini")
    }

    func testItemsArrayRejectsGarbage() {
        XCTAssertNil(SystemOutputParsing.itemsArray(fromProfilerJSON: "kein json"))
    }

    // MARK: - Seriennummer (Fallback-Kette, Regression zu PR #7/#9)

    func testSerialFromHardwareItems() {
        let items: [[String: Any]] = [["serial_number": "SERIAL0001"]]
        XCTAssertEqual(SystemOutputParsing.serialNumber(fromHardwareItems: items), "SERIAL0001")
    }

    func testSerialFromIOReg() {
        let output = """
        +-o IOPlatformExpertDevice  <class IOPlatformExpertDevice, id 0x100000123, registered, matched, active, busy 0 (0 ms), retain 42>
            {
              "IOPlatformSerialNumber" = "SERIAL0001"
              "IOPlatformUUID" = "00000000-1111-2222-3333-444444444444"
            }
        """
        XCTAssertEqual(SystemOutputParsing.serialNumber(fromIOReg: output), "SERIAL0001")
    }

    func testSerialFromPlainHardwareProfiler() {
        let output = """
        Hardware:

            Hardware Overview:

              Model Name: Mac mini
              Model Identifier: Mac16,10
              Chip: Apple M4
              Serial Number (system): SERIAL0001
        """
        XCTAssertEqual(SystemOutputParsing.serialNumber(fromPlainHardware: output), "SERIAL0001")
        XCTAssertEqual(SystemOutputParsing.modelName(fromPlainHardware: output), "Mac mini")
        XCTAssertEqual(SystemOutputParsing.chip(fromPlainHardware: output), "Apple M4")
    }

    // MARK: - Grafikname (Regression zu PR #8/#9)

    func testChipsetModelFromPlainDisplays() {
        let output = """
        Graphics/Displays:

            Apple M4:

              Chipset Model: Apple M4
              Type: GPU
              Total Number of Cores: 10
        """
        XCTAssertEqual(SystemOutputParsing.chipsetModel(fromPlainDisplays: output), "Apple M4")
    }

    // MARK: - softwareupdate (Regression zum Update-Check aus PR #7)

    func testUpdateLabelsFromSoftwareUpdateList() {
        let output = """
        Software Update Tool

        Finding available software
        Software Update found the following new or updated software:
        \t* Label: macOS Golden Gate 27.4-26E123, Size: 1234567KB
        \t* Label: Safari 27.4, Size: 89000KB
        """
        XCTAssertEqual(SystemOutputParsing.updateLabels(fromSoftwareUpdateList: output), [
            "macOS Golden Gate 27.4-26E123, Size: 1234567KB",
            "Safari 27.4, Size: 89000KB"
        ])
    }

    func testUpdateLabelsEmptyWhenUpToDate() {
        let output = "Software Update Tool\n\nFinding available software\nNo new software available.\n"
        XCTAssertTrue(SystemOutputParsing.updateLabels(fromSoftwareUpdateList: output).isEmpty)
    }
}
