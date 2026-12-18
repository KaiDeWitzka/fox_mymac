import Foundation

/// Dünner Wrapper um `Process` für Bordmittel-Aufrufe (osascript, system_profiler, …).
public enum ShellRunner {
    /// Führt `path` mit `arguments` aus und gibt stdout als String zurück,
    /// oder `nil` bei Fehler / Exit-Code ungleich 0.
    public static func run(_ path: String, _ arguments: [String]) -> String? {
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

    /// Wie `run`, gibt aber zusätzlich den Exit-Code zurück (für Berechtigungs-Tests).
    public static func runWithStatus(_ path: String, _ arguments: [String]) -> (output: String?, exitStatus: Int32) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        guard (try? process.run()) != nil else { return (nil, -1) }
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return (String(data: data, encoding: .utf8), process.terminationStatus)
    }
}
