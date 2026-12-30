import Foundation

// MARK: - D28: Systembericht exportieren (Text/Markdown für Support-Fälle)

public struct ReportInput: Equatable, Sendable {
    public var modelName: String
    public var modelIdentifier: String
    public var chip: String
    public var cpuCores: Int
    public var ramBytes: Int64
    public var gpu: String
    public var serial: String
    public var osVersion: String
    public var volumeTotal: Int64
    public var volumeFree: Int64
    public var pendingUpdates: [String]
    public var securityLevels: [(title: String, level: String)]

    public init(modelName: String = "", modelIdentifier: String = "", chip: String = "", cpuCores: Int = 0, ramBytes: Int64 = 0, gpu: String = "", serial: String = "", osVersion: String = "", volumeTotal: Int64 = 0, volumeFree: Int64 = 0, pendingUpdates: [String] = [], securityLevels: [(title: String, level: String)] = []) {
        self.modelName = modelName
        self.modelIdentifier = modelIdentifier
        self.chip = chip
        self.cpuCores = cpuCores
        self.ramBytes = ramBytes
        self.gpu = gpu
        self.serial = serial
        self.osVersion = osVersion
        self.volumeTotal = volumeTotal
        self.volumeFree = volumeFree
        self.pendingUpdates = pendingUpdates
        self.securityLevels = securityLevels
    }
}

public enum ReportBuilder {
    /// Baut den Bericht als Markdown-Text. `omitSerial` ist standardmäßig true (Datenschutz).
    public static func build(_ input: ReportInput, omitSerial: Bool = true, generatedAt: Date = Date()) -> String {
        var lines: [String] = []
        lines.append("# fox_mymac Systembericht")
        lines.append("")
        lines.append("Erstellt: \(generatedAt.formatted(date: .abbreviated, time: .shortened))")
        lines.append("")
        lines.append("## System")
        lines.append("- Modell: \(input.modelName) (\(input.modelIdentifier))")
        lines.append("- Chip: \(input.chip)")
        lines.append("- CPU-Kerne: \(input.cpuCores)")
        lines.append("- RAM: \(ByteCountFormatter.string(fromByteCount: input.ramBytes, countStyle: .memory))")
        lines.append("- GPU: \(input.gpu)")
        lines.append("- Seriennummer: \(omitSerial ? "weggelassen" : input.serial)")
        lines.append("- macOS: \(input.osVersion)")
        lines.append("- Volume: \(ByteCountFormatter.string(fromByteCount: input.volumeFree, countStyle: .file)) frei von \(ByteCountFormatter.string(fromByteCount: input.volumeTotal, countStyle: .file))")
        if !input.pendingUpdates.isEmpty {
            lines.append("- Ausstehende Updates: \(input.pendingUpdates.joined(separator: ", "))")
        }
        lines.append("")
        lines.append("## Sicherheits-Check")
        if input.securityLevels.isEmpty {
            lines.append("- noch nicht geprüft")
        } else {
            for level in input.securityLevels {
                lines.append("- \(level.title): \(level.level)")
            }
        }
        lines.append("")
        lines.append("> Nur lesend erstellt; enthält keine Dateiinhalte. Seriennummer standardmäßig weggelassen.")
        return lines.joined(separator: "\n") + "\n"
    }
}
