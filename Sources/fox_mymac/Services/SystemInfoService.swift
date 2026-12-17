import Foundation
import Observation
import FoxMymacCore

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
        let labels = SystemOutputParsing.updateLabels(fromSoftwareUpdateList: output)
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
           let items = SystemOutputParsing.itemsArray(fromProfilerJSON: json),
           let hw = items.first {
            result.chip = hw["chip_type"] as? String ?? result.chip
            result.serial = SystemOutputParsing.serialNumber(fromHardwareItems: items) ?? ""
            if result.chip.isEmpty, let model = hw["machine_model"] as? String {
                result.chip = model
            }
            result.modelName = SystemOutputParsing.modelName(fromHardwareItems: items) ?? ""
        }
        if result.modelName.isEmpty, let output = runSystemProfiler("SPHardwareDataType", json: false) {
            result.modelName = SystemOutputParsing.modelName(fromPlainHardware: output) ?? ""
        }
        if result.chip.isEmpty, let output = runSystemProfiler("SPHardwareDataType", json: false) {
            result.chip = SystemOutputParsing.chip(fromPlainHardware: output) ?? ""
        }
        if result.serial.isEmpty {
            result.serial = serialFromIOReg() ?? serialFromPlainProfiler() ?? ""
        }
    }

    private func serialFromPlainProfiler() -> String? {
        guard let output = runSystemProfiler("SPHardwareDataType", json: false) else { return nil }
        return SystemOutputParsing.serialNumber(fromPlainHardware: output)
    }

    private func serialFromIOReg() -> String? {
        guard let output = runCommand("/usr/sbin/ioreg", ["-c", "IOPlatformExpertDevice", "-d", "2"]) else { return nil }
        return SystemOutputParsing.serialNumber(fromIOReg: output)
    }

    private func loadDisplayProfile(into result: inout SystemInfo) {
        if let json = runSystemProfiler("SPDisplaysDataType"),
           let gpus = SystemOutputParsing.itemsArray(fromProfilerJSON: json),
           let gpu = gpus.first {
            let chip = gpu["_name"] as? String ?? ""
            let vram = gpu["sppci_vram"] as? String ?? ""
            result.gpu = vram.isEmpty ? chip : "\(chip) (\(vram))"
        }
        if result.gpu.isEmpty, let output = runSystemProfiler("SPDisplaysDataType", json: false) {
            result.gpu = SystemOutputParsing.chipsetModel(fromPlainDisplays: output) ?? ""
        }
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
