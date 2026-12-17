import Foundation
import Observation

@MainActor
@Observable
final class SystemInfoService {
    var info = SystemInfo()
    var isLoading = false
    var statusMessage = ""

    func load() async {
        isLoading = true
        defer { isLoading = false }
        var result = SystemInfo()
        result.cpuBrand = sysctlString("machdep.cpu.brand_string") ?? "Unbekannt"
        result.cpuCores = Int(sysctlString("hw.ncpu") ?? "0") ?? 0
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
        guard let json = runSystemProfiler("SPHardwareDataType"),
              let items = itemsArray(from: json),
              let hw = items.first else { return }
        result.chip = hw["chip_type"] as? String ?? result.chip
        result.serial = hw["serial_number"] as? String ?? ""
        if result.chip.isEmpty, let model = hw["machine_model"] as? String {
            result.chip = model
        }
        if result.serial.isEmpty {
            result.serial = serialFromIOReg() ?? ""
        }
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
        guard let json = runSystemProfiler("SPDisplaysDataType"),
              let gpus = itemsArray(from: json),
              let gpu = gpus.first else { return }
        let chip = gpu["_name"] as? String ?? ""
        let vram = gpu["sppci_vram"] as? String ?? ""
        result.gpu = vram.isEmpty ? chip : "\(chip) (\(vram))"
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
        let home = NSHomeDirectory()
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: home),
           let total = attrs[.systemSize] as? Int64,
           let free = attrs[.systemFreeSize] as? Int64 {
            result.volumeTotal = total
            result.volumeFree = free
        }
    }

    private func runSystemProfiler(_ dataType: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = [dataType, "-json"]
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
