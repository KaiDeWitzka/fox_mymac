import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class SystemInfoService {
    var info = SystemInfo()
    var isLoading = false
    var isCheckingUpdates = false
    /// Die Update-Suche ist gescheitert; die Ansicht bietet dann das Protokoll an.
    var hasFailed = false
    var statusMessage = ""

    func load() async {
        isLoading = true
        defer { isLoading = false }
        var result = SystemInfo()
        result.cpuBrand = sysctlString("machdep.cpu.brand_string") ?? String(localized: "Unbekannt")
        result.cpuCores = Int(sysctlString("hw.ncpu") ?? "0") ?? 0
        result.perfCores = Int(sysctlString("hw.perflevel0.physicalcpu") ?? "0") ?? 0
        result.effCores = Int(sysctlString("hw.perflevel1.physicalcpu") ?? "0") ?? 0
        if let mem = sysctlString("hw.memsize"), let bytes = Int64(mem) {
            result.ramBytes = bytes
        }
        result.modelIdentifier = sysctlString("hw.model") ?? String(localized: "Unbekannt")
        result.osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        loadHardwareProfile(into: &result)
        loadDisplayProfile(into: &result)
        loadVolumeInfo(into: &result)
        info = result
        statusMessage = String(localized: "Systeminfos geladen.")
    }

    func checkUpdates() async {
        guard !isCheckingUpdates else { return }
        isCheckingUpdates = true
        defer { isCheckingUpdates = false }
        statusMessage = String(localized: "Suche nach Updates …")
        hasFailed = false
        guard let output = runCommand("/usr/sbin/softwareupdate", ["-l"]) else {
            info.pendingUpdates = []
            hasFailed = true
            statusMessage = String(localized: "Update-Prüfung fehlgeschlagen.")
            return
        }
        let labels = SystemOutputParsing.updateLabels(fromSoftwareUpdateList: output)
        info.pendingUpdates = labels
        statusMessage = labels.isEmpty ? String(localized: "macOS ist aktuell.") : String(localized: "\(labels.count) Update(s) verfügbar.")
    }

    private func runCommand(_ path: String, _ arguments: [String]) -> String? {
        ShellRunner.run(path, arguments)
    }

    private func sysctlString(_ name: String) -> String? {
        ShellRunner.run("/usr/sbin/sysctl", ["-n", name], logging: .failuresOnly)?.trimmingCharacters(in: .whitespacesAndNewlines)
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
            // `_name` ist bei Apple-Chips nur ein interner Schlüssel.
            let chip = gpu["sppci_model"] as? String ?? ""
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
        ShellRunner.run("/usr/sbin/system_profiler", json ? [dataType, "-json"] : [dataType])
    }
}
