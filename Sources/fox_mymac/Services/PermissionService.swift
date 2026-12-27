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
        statusMessage = String(localized: "Berechtigungen werden geprüft …")

        let result = await Task.detached {
            Self.checkPermissions()
        }.value
        items = result
        statusMessage = String(localized: "Berechtigungsprüfung abgeschlossen.")
    }

    nonisolated private static func checkPermissions() -> [PermissionItem] {
        let fm = FileManager.default
        let home = NSHomeDirectory()

        let fda = fm.isReadableFile(atPath: home + "/Library/Mail")
        let downloads = (try? fm.contentsOfDirectory(atPath: home + "/Downloads")) != nil
        let automation = ShellRunner.runWithStatus("/usr/bin/osascript", ["-e", "tell application \"System Events\" to count of processes"], label: "automation check")
        let automationOK = PermissionParsing.automationGranted(fromOsascriptOutput: automation.output, exitStatus: automation.exitStatus)

        return [
            PermissionItem(title: String(localized: "Vollzugriff Festplatte"), granted: fda,
                           detail: fda ? String(localized: "erteilt") : String(localized: "nicht erteilt – z. B. für Backups nötig"),
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles"),
            PermissionItem(title: String(localized: "Downloads-Ordner"), granted: downloads,
                           detail: downloads ? String(localized: "lesbar") : String(localized: "nicht lesbar"),
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_DownloadsFolder"),
            PermissionItem(title: String(localized: "Automation (System Events)"), granted: automationOK,
                           detail: automationOK ? String(localized: "erteilt – nötig für Login-Items") : String(localized: "nicht erteilt – Login-Items funktionieren sonst nicht"),
                           settingsURL: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Automation")
        ]
    }
}
