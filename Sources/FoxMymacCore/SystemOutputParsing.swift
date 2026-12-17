import Foundation

/// Reine Parser für Ausgaben von `system_profiler`, `ioreg` und `softwareupdate`.
/// Bewusst ohne UI/App-Abhängigkeiten, damit sie in `FoxMymacCoreTests` mit
/// Beispielausgaben geprüft werden können.
public enum SystemOutputParsing {

    /// Extrahiert `_items` aus dem JSON von `system_profiler <dataType> -json`.
    /// Top-Level ist je nach macOS-Version ein Array ([{"_items": …}]) oder ein
    /// Dictionary ({"<dataType>": [{"_items": …}]}).
    public static func itemsArray(fromProfilerJSON json: String) -> [[String: Any]]? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) else { return nil }
        if let arr = obj as? [[String: Any]] {
            return arr.first?["_items"] as? [[String: Any]]
        }
        if let dict = obj as? [String: Any] {
            if let items = dict["_items"] as? [[String: Any]] { return items }
            for value in dict.values {
                if let arr = value as? [[String: Any]],
                   let items = arr.first?["_items"] as? [[String: Any]] {
                    return items
                }
            }
        }
        return nil
    }

    public static func serialNumber(fromHardwareItems items: [[String: Any]]) -> String? {
        items.first?["serial_number"] as? String
    }

    public static func modelName(fromHardwareItems items: [[String: Any]]) -> String? {
        items.first?["model_name"] as? String
    }

    /// Seriennummer aus `ioreg -c IOPlatformExpertDevice -d 2`.
    public static func serialNumber(fromIOReg output: String) -> String? {
        firstCapture("\"IOPlatformSerialNumber\" = \"([^\"]+)\"", in: output)
    }

    /// Seriennummer aus Klartext-`system_profiler SPHardwareDataType` („Serial Number (system): …“).
    public static func serialNumber(fromPlainHardware output: String) -> String? {
        firstCapture("Serial Number \\(system\\):\\s*(.+)", in: output)
    }

    /// Modellname aus Klartext-`system_profiler SPHardwareDataType` („Model Name: …“).
    public static func modelName(fromPlainHardware output: String) -> String? {
        firstCapture("Model Name:\\s*(.+)", in: output)
    }

    /// Chip aus Klartext-`system_profiler SPHardwareDataType` („Chip: …“).
    public static func chip(fromPlainHardware output: String) -> String? {
        firstCapture("Chip:\\s*(.+)", in: output)
    }

    /// Chipname aus Klartext-`system_profiler SPDisplaysDataType` („Chipset Model: …“).
    public static func chipsetModel(fromPlainDisplays output: String) -> String? {
        firstCapture("Chipset Model:\\s*(.+)", in: output)
    }

    /// Update-Labels aus `softwareupdate -l` (Zeilen mit „Label:“).
    public static func updateLabels(fromSoftwareUpdateList output: String) -> [String] {
        output.split(separator: "\n").compactMap { line in
            guard let idx = line.range(of: "Label:") else { return nil }
            let label = String(line[idx.upperBound...]).trimmingCharacters(in: .whitespaces)
            return label.isEmpty ? nil : label
        }
    }

    private static func firstCapture(_ pattern: String, in text: String, group: Int = 1) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
