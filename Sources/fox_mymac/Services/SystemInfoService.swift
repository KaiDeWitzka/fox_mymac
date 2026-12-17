import Foundation
import Observation

@MainActor
@Observable
final class SystemInfoService {
    var info = SystemInfo()
    var isLoading = false
    var isCheckingUpdates = false
    var statusMessage = ""

    func load() async {
        isLoading = true
        defer { isLoading = false }
        var result = SystemInfo()
        result.cpuBrand = sysctlString("machdep.cpu.brand_string") ?? "Unbekannt"
        result.cpuCores = Int(sysctlString("hw.ncpu") ?? "0") ?? 0
        result.perfCores = Int(sysctlString("hw.perflevel0.physicalcpu") ?? "0") ?? 0
        result.effCores = Int(sysctlString("hw.perflevel1.physicalcpu") ?? "0") ?? 0
        if let mem = sysctlString("hw.memsize"), let bytes = Int64(mem) {
            result.ramBytes = bytes
        }
        result.modelIdentifier = sysctlString("hw.model") ?? "Unbekannt"
        result.osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        loadHardwareProfile(into: &result)
        loadDisplayProfile(into: &result)
        loadVolumeInfo(into: &result)
        info = result
        statusMessage = "Systeminfos geladen."
    }

    func checkUpdates() async {
        guard !isCheckingUpdates else { return }
        isCheckingUpdates = true
        defer { isCheckingUpdates = false }
        statusMessage = "Suche nach Updates …"
        guard let output = runCommand("/usr/sbin/softwareupdate", ["-l"]) else {
            info.pendingUpdates = []
            statusMessage = "Update-Prüfung fehlgeschlagen."
            return
        }
        let labels = output.split(separator: "\n").compactMap { line -> String? in
            guard let idx = line.range(of: "Label:") else { return nil }
            return String(line[idx.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        info.pendingUpdates = labels
        statusMessage = labels.isEmpty ? "macOS ist aktuell." : "\(labels.count) Update(s) verfügbar."
    }

    private func runCommand(_ path: String, _ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)
    }

    private func sysctlString(_ name: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/sysctl")
        process.arguments = ["-n", name]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadHardwareProfile(into result: inout SystemInfo) {
        if let json = runSystemProfiler("SPHardwareDataType"),
           let items = itemsArray(from: json),
           let hw = items.first {
            result.chip = hw["chip_type"] as? String ?? result.chip
            result.serial = hw["serial_number"] as? String ?? ""
            if result.chip.isEmpty, let model = hw["machine_model"] as? String {
                result.chip = model
            }
            result.modelName = hw["model_name"] as? String ?? ""
        }
        if result.modelName.isEmpty, let output = runSystemProfiler("SPHardwareDataType", json: false),
           let regex = try? NSRegularExpression(pattern: "Model Name:\\s*(.+)"),
           let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
           let range = Range(match.range(at: 1), in: output) {
            result.modelName = String(output[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if result.serial.isEmpty {
            result.serial = serialFromIOReg() ?? serialFromPlainProfiler() ?? ""
        }
    }

    private func serialFromPlainProfiler() -> String? {
        guard let output = runSystemProfiler("SPHardwareDataType", json: false),
              let regex = try? NSRegularExpression(pattern: "Serial Number \\(system\\):\\s*(.+)"),
              let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
              let range = Range(match.range(at: 1), in: output) else { return nil }
        return String(output[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func serialFromIOReg() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/ioreg")
        process.arguments = ["-c", "IOPlatformExpertDevice", "-d", "2"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8),
              let regex = try? NSRegularExpression(pattern: "\"IOPlatformSerialNumber\" = \"([^\"]+)\""),
              let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
              let range = Range(match.range(at: 1), in: output) else { return nil }
        return String(output[range])
    }

    private func loadDisplayProfile(into result: inout SystemInfo) {
        if let json = runSystemProfiler("SPDisplaysDataType"),
           let gpus = itemsArray(from: json),
           let gpu = gpus.first {
            let chip = gpu["_name"] as? String ?? ""
            let vram = gpu["sppci_vram"] as? String ?? ""
            result.gpu = vram.isEmpty ? chip : "\(chip) (\(vram))"
        }
        if result.gpu.isEmpty, let output = runSystemProfiler("SPDisplaysDataType", json: false),
           let regex = try? NSRegularExpression(pattern: "Chipset Model:\\s*(.+)"),
           let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
           let range = Range(match.range(at: 1), in: output) {
            result.gpu = String(output[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func itemsArray(from json: String) -> [[String: Any]]? {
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

    private func loadVolumeInfo(into result: inout SystemInfo) {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            result.volumeFree = Int64(values.volumeAvailableCapacityForImportantUsage ?? 0)
            result.volumeTotal = Int64(values.volumeTotalCapacity ?? 0)
        }
    }

    private func runSystemProfiler(_ dataType: String, json: Bool = true) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = json ? [dataType, "-json"] : [dataType]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)
    }
}
