import Foundation
import ApplicationServices

@MainActor
@Observable
final class LoginItemsService {
    var items: [LoginItemEntry] = []
    var accessibilityTrusted = false
    var statusMessage = ""

    private let osaScript = "/usr/bin/osascript"

    init() {
        accessibilityTrusted = AXIsProcessTrusted()
    }

    func refresh() {
        accessibilityTrusted = AXIsProcessTrusted()
        guard accessibilityTrusted else {
            statusMessage = "Kein Zugriff: Bitte Accessibility-Berechtigung für dieses Tool in den Systemeinstellungen erteilen."
            items = []
            return
        }
        let script = """
        tell application "System Events"
            set output to ""
            repeat with li in login items
                set output to output & (name of li) & "|" & (path of li) & linefeed
            end repeat
        end tell
        return output
        """
        guard let output = runOsascript(script) else {
            statusMessage = "Login-Items konnten nicht gelesen werden."
            return
        }
        items = output.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "|", maxSplits: 1)
            guard parts.count == 2 else { return nil }
            return LoginItemEntry(name: String(parts[0]), path: String(parts[1]))
        }
        statusMessage = items.isEmpty ? "Keine Login-Items aktiv." : "\(items.count) Login-Items aktiv."
    }

    func remove(_ item: LoginItemEntry) {
        let script = """
        tell application "System Events" to delete login item "\(item.name)"
        """
        if runOsascript(script) != nil {
            items.removeAll { $0.id == item.id }
            statusMessage = "\(item.name) entfernt."
        } else {
            statusMessage = "\(item.name) konnte nicht entfernt werden."
        }
    }

    func addApp(at path: String) {
        let script = """
        tell application "System Events" to make login item at end with properties {path:"\(path)"}
        """
        if runOsascript(script) != nil {
            statusMessage = "Login-Item hinzugefügt."
            refresh()
        } else {
            statusMessage = "Login-Item konnte nicht hinzugefügt werden."
        }
    }

    private func runOsascript(_ script: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: osaScript)
        process.arguments = ["-e", script]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }
}
