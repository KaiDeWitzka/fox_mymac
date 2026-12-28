import Foundation

// MARK: - Diagnose (D25–D29): reine Parser mit Beispielen in den Tests

public enum DiagnosticsParsing {

    /// D25: SMART-Status aus `diskutil info disk0` („SMART Status: Verified“).
    public static func smartStatus(fromDiskutilInfo output: String) -> String? {
        firstCapture("(?i)SMART status:\\s*(.+)", in: output)
    }

    /// D25: Ergebnis von `diskutil verifyVolume /` – Erfolg vs. Fehlermeldung.
    public static func verifyVolumeSucceeded(from output: String) -> Bool {
        output.contains("verified successfully") || output.contains("appears to be OK")
    }

    /// D26: Absturzberichte aus Dateinamen wie „AppName_2026-12-18-101500_Mac16,10.ips“
    /// oder „panic_2026-12-18-….panic“ gruppieren: App → (Anzahl, neuestes Datum).
    public static func crashReportSummary(from filenames: [String]) -> [(app: String, count: Int, latest: String)] {
        var grouped: [String: (count: Int, latest: String)] = [:]
        let dateRegex = try? NSRegularExpression(pattern: "(\\d{4}-\\d{2}-\\d{2}-\\d{6})")
        for name in filenames {
            let base = name.hasSuffix(".ips") ? String(name.dropLast(4)) : name
            let parts = base.split(separator: "_").map(String.init)
            let app = parts.first ?? base
            let latest = parts.dropFirst().compactMap { part -> String? in
                guard let regex = dateRegex,
                      let match = regex.firstMatch(in: part, range: NSRange(part.startIndex..., in: part)),
                      let range = Range(match.range(at: 1), in: part) else { return nil }
                return String(part[range])
            }.max() ?? ""
            let entry = grouped[app] ?? (0, "")
            grouped[app] = (entry.count + 1, max(entry.latest, latest))
        }
        return grouped
            .map { (app: $0.key, count: $0.value.count, latest: $0.value.latest) }
            .sorted { $0.count > $1.count }
    }

    /// D29: Akku-Daten aus `system_profiler SPPowerDataType -json`. Die Werte stehen unter
    /// `sppower_battery_health_info`, die Kapazität als Text („92%“).
    public static func batteryInfo(fromProfilerJSON json: String) -> (cycles: Int, health: String, conditionPercent: Int?)? {
        guard let items = SystemOutputParsing.itemsArray(fromProfilerJSON: json),
              let info = items.lazy.compactMap({ $0["sppower_battery_health_info"] as? [String: Any] }).first,
              let cycles = info["sppower_battery_cycle_count"] as? Int else { return nil }
        let percent = (info["sppower_battery_health_maximum_capacity"] as? String)
            .flatMap { Int($0.prefix { $0.isNumber }) }
        return (cycles, info["sppower_battery_health"] as? String ?? String(localized: "Unbekannt"), percent)
    }

    private static func firstCapture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
