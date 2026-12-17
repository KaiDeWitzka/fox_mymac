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
              let data = json.data(using: .utf8),
              let parsed = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let first = parsed.first,
              let items = first["_items"] as? [[String: Any]],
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
              let match = output.firstMatch(of: /"IOPlatformSerialNumber" = "([^"]+)"/) else { return nil }
        return String(match.1)
    }

    private func loadDisplayProfile(into result: inout SystemInfo) {
        guard let json = runSystemProfiler("SPDisplaysDataType"),
              let data = json.data(using: .utf8),
              let parsed = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let first = parsed.first,
              let gpus = first["_items"] as? [[String: Any]],
              let gpu = gpus.first else { return }
        let chip = gpu["_name"] as? String ?? ""
        let vram = gpu["sppci_vram"] as? String ?? ""
        result.gpu = vram.isEmpty ? chip : "\(chip) (\(vram))"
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
