import Foundation

/// Ein vorbereiteter Aufruf von `/usr/bin/osascript`.
///
/// `standardInput` enthält das Skript, falls es über stdin übergeben wird; `arguments` sind die
/// Kommandozeilenargumente für osascript.
public struct OsascriptInvocation: Equatable, Sendable {
    public static let executablePath = "/usr/bin/osascript"

    public let arguments: [String]
    public let standardInput: String?

    public init(arguments: [String], standardInput: String? = nil) {
        self.arguments = arguments
        self.standardInput = standardInput
    }

    /// Skript über stdin (`osascript -`), Werte als `argv` des `on run`-Handlers.
    ///
    /// Das einzelne `-` ist für osascript die Programmdatei (stdin). Damit endet die
    /// Optionsauswertung, und alle folgenden Werte kommen wörtlich in `argv` an, auch solche, die
    /// mit `-` beginnen oder Anführungszeichen enthalten.
    public init(script: String, values: [String]) {
        self.arguments = ["-"] + values
        self.standardInput = script
    }
}

public enum OsascriptRunner {
    /// Führt den Aufruf aus und gibt stdout zurück, oder `nil` bei Fehler bzw. Exit-Code ungleich 0.
    public static func run(_ invocation: OsascriptInvocation) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: OsascriptInvocation.executablePath)
        process.arguments = invocation.arguments
        let output = Pipe()
        let input = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = input
        do {
            try process.run()
        } catch {
            return nil
        }
        if let script = invocation.standardInput {
            try? input.fileHandleForWriting.write(contentsOf: Data(script.utf8))
        }
        try? input.fileHandleForWriting.close()
        // Erst lesen, dann warten: sonst blockiert ein voller Pipe-Puffer den Prozess.
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
