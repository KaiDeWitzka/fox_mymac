import Foundation
import Observation
import FoxMymacCore

struct PermissionItem: Identifiable, Hashable, Sendable {
    let id = UUID()
    let title: String
    let granted: Bool
    let detail: String
    let settingsURL: String
}

@MainActor
@Observable
final class PermissionService {
    var items: [PermissionItem] = []
    var isLoading = false
    var statusMessage = ""

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        statusMessage = "Berechtigungen werden geprüft …"

        let result = await Task.detached {
            Self.checkPermissions()
        }.value
        items = result
        statusMessage = "Berechtigungsprüfung abgeschlossen."
    }

    nonisolated private static func checkPermissions() -> [PermissionItem] {
        let fm = FileManager.default
        let home = NSHomeDirectory()

        let fda = fm.isReadableFile(atPath: home + "/Library/Mail")
        let downloads = (try? fm.contentsOfDirectory(atPath: home + "/Downloads")) != nil
        let automation = ShellRunner.runWithStatus("/usr/bin/osascript", ["-e", "tell application \"System Events\" to count of processes"])
        let automationOK = PermissionParsing.automationGranted(fromOsascriptOutput: automation.output, exitStatus: automation.exitStatus)

        return [
            PermissionItem(title: "Vollzugriff Festplatte", granted: fda,
                           detail: fda ? "erteilt" : "nicht erteilt – z. B. für Backups (A16) nötig",
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles"),
            PermissionItem(title: "Downloads-Ordner", granted: downloads,
                           detail: downloads ? "lesbar" : "nicht lesbar (A2)",
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_DownloadsFolder"),
            PermissionItem(title: "Automation (System Events)", granted: automationOK,
                           detail: automationOK ? "erteilt – nötig für Login-Items (B5)" : "nicht erteilt – Login-Items (B5) funktionieren sonst nicht",
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Automation")
        ]
    }
}
