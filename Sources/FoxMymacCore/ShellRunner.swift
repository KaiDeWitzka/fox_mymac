import Foundation

public struct CommandResult: Sendable {
    public let output: String
    public let errorOutput: String
    /// -1, wenn der Befehl gar nicht gestartet ist.
    public let exitStatus: Int32
    public let seconds: TimeInterval
}

/// Dünner Wrapper um `Process` für Bordmittel-Aufrufe (osascript, system_profiler, …).
public enum ShellRunner {
    /// `failuresOnly` für Aufrufe, die oft hintereinander laufen; `none`, wenn ein Fehlercode normal
    /// ist und der Aufrufer selbst zusammenfasst.
    public enum Logging: Sendable { case all, failuresOnly, none }

    /// Führt `path` mit `arguments` aus und gibt stdout als String zurück,
    /// oder `nil` bei Fehler / Exit-Code ungleich 0.
    public static func run(_ path: String, _ arguments: [String], label: String? = nil, logging: Logging = .all) -> String? {
        let result = execute(path, arguments)
        log(result, label: label ?? LogRedactor.commandLabel(path: path, arguments: arguments), logging: logging)
        return result.exitStatus == 0 ? result.output : nil
    }

    /// Wie `run`, gibt aber zusätzlich den Exit-Code und stderr zurück (für Berechtigungs-Tests).
    public static func runWithStatus(_ path: String, _ arguments: [String], label: String? = nil) -> (output: String?, exitStatus: Int32) {
        let result = execute(path, arguments)
        log(result, label: label ?? LogRedactor.commandLabel(path: path, arguments: arguments), logging: .all)
        return (result.output + result.errorOutput, result.exitStatus)
    }

    /// Führt den Befehl aus, ohne ihn zu protokollieren. `onStart` bekommt den laufenden Prozess.
    public static func execute(_ path: String, _ arguments: [String], onStart: (Process) -> Void = { _ in }) -> CommandResult {
        let started = Date()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do { try process.run() } catch {
            return CommandResult(output: "", errorOutput: error.localizedDescription, exitStatus: -1, seconds: 0)
        }
        onStart(process)
        // Beide Ausgaben gleichzeitig lesen, dann warten: Ab rund 64 KB ist eine Pipe voll und der
        // Prozess hielte sonst an.
        let errorBox = DataBox()
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) {
            errorBox.data = err.fileHandleForReading.readDataToEndOfFile()
        }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        group.wait()
        process.waitUntilExit()
        return CommandResult(output: String(decoding: data, as: UTF8.self),
                             errorOutput: String(decoding: errorBox.data, as: UTF8.self),
                             exitStatus: process.terminationStatus,
                             seconds: Date().timeIntervalSince(started))
    }

    private static func log(_ result: CommandResult, label: String, logging: Logging) {
        switch logging {
        case .none: return
        case .failuresOnly where result.exitStatus == 0: return
        default: AppLog.shared.command(label, exitStatus: result.exitStatus, seconds: result.seconds, error: result.errorOutput)
        }
    }

    private final class DataBox: @unchecked Sendable { var data = Data() }
}
