import Foundation

// MARK: - B20: Ressourcenfresser (nur lesend)

public struct ProcessLoad: Identifiable, Equatable, Sendable {
    public let id: Int
    public let pid: Int
    public let command: String
    public let cpuPercent: Double
    public let memBytes: Int64

    public init(pid: Int, command: String, cpuPercent: Double, memBytes: Int64) {
        self.id = pid
        self.pid = pid
        self.command = command
        self.cpuPercent = cpuPercent
        self.memBytes = memBytes
    }
}

public enum ResourceParsing {
    /// Parst `ps -Ao pid,pcpu,pmem,rss,comm` (Header überspringen, kaputte Zeilen ignorieren).
    /// rss ist in KB.
    public static func parsePs(_ output: String) -> [ProcessLoad] {
        output.split(separator: "\n").dropFirst().compactMap { line -> ProcessLoad? in
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 5,
                  let pid = Int(parts[0]),
                  let cpu = Double(parts[1]),
                  let rssKB = Int64(parts[3]) else { return nil }
            let command = parts[4...].joined(separator: " ")
            return ProcessLoad(pid: pid, command: command, cpuPercent: cpu, memBytes: rssKB * 1024)
        }
    }

    /// Top n nach CPU, dann nach RAM.
    public static func top(_ processes: [ProcessLoad], byCPU n: Int = 10) -> [ProcessLoad] {
        Array(processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(n))
    }
}
