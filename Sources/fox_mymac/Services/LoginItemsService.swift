import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class LoginItemsService {
    var items: [LoginItemEntry] = []
    var automationGranted = false
    var statusMessage = ""

    func refresh() {
        guard let output = OsascriptRunner.run(LoginItemScripts.list()) else {
            automationGranted = false
            items = []
            statusMessage = String(localized: "Kein Zugriff: Bitte in Systemeinstellungen → Datenschutz & Sicherheit → Automation dieses Tool erlauben und „System Events“ anhaken, dann aktualisieren.")
            return
        }
        automationGranted = true
        items = LoginItemScripts.parseList(output).map { LoginItemEntry(name: $0.name, path: $0.path) }
        statusMessage = items.isEmpty ? String(localized: "Keine Login-Items aktiv.") : String(localized: "\(items.count) Login-Items aktiv.")
    }

    func remove(_ item: LoginItemEntry) {
        if OsascriptRunner.run(LoginItemScripts.remove(name: item.name)) != nil {
            items.removeAll { $0.id == item.id }
            statusMessage = String(localized: "\(item.name) entfernt.")
        } else {
            statusMessage = String(localized: "\(item.name) konnte nicht entfernt werden.")
        }
    }

    func addApp(at path: String) {
        let invocation: OsascriptInvocation
        do {
            invocation = try LoginItemScripts.add(appPath: path)
        } catch {
            statusMessage = String(localized: "Login-Item konnte nicht hinzugefügt werden.")
            return
        }
        if OsascriptRunner.run(invocation) != nil {
            statusMessage = String(localized: "Login-Item hinzugefügt.")
            refresh()
        } else {
            statusMessage = String(localized: "Login-Item konnte nicht hinzugefügt werden.")
        }
    }
}
