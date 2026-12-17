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
            statusMessage = "Kein Zugriff: Bitte in Systemeinstellungen → Datenschutz & Sicherheit → Automation dieses Tool erlauben und „System Events“ anhaken, dann aktualisieren."
            return
        }
        automationGranted = true
        items = LoginItemScripts.parseList(output).map { LoginItemEntry(name: $0.name, path: $0.path) }
        statusMessage = items.isEmpty ? "Keine Login-Items aktiv." : "\(items.count) Login-Items aktiv."
    }

    func remove(_ item: LoginItemEntry) {
        if OsascriptRunner.run(LoginItemScripts.remove(name: item.name)) != nil {
            items.removeAll { $0.id == item.id }
            statusMessage = "\(item.name) entfernt."
        } else {
            statusMessage = "\(item.name) konnte nicht entfernt werden."
        }
    }

    func addApp(at path: String) {
        let invocation: OsascriptInvocation
        do {
            invocation = try LoginItemScripts.add(appPath: path)
        } catch {
            statusMessage = "Login-Item konnte nicht hinzugefügt werden."
            return
        }
        if OsascriptRunner.run(invocation) != nil {
            statusMessage = "Login-Item hinzugefügt."
            refresh()
        } else {
            statusMessage = "Login-Item konnte nicht hinzugefügt werden."
        }
    }
}
