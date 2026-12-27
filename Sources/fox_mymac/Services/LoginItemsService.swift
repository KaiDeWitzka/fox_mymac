import Foundation
import Observation
import FoxMymacCore

@MainActor
@Observable
final class LoginItemsService {
    var items: [LoginItemEntry] = []
    var automationGranted = false
    var statusMessage = ""
    /// Die letzte Aktion ist gescheitert; die Ansicht bietet dann das Protokoll an.
    var hasFailed = false

    func refresh() {
        guard let output = OsascriptRunner.run(LoginItemScripts.list(), label: "login items list") else {
            automationGranted = false
            hasFailed = true
            items = []
            statusMessage = String(localized: "Kein Zugriff: Bitte in Systemeinstellungen → Datenschutz & Sicherheit → Automation dieses Tool erlauben und „System Events“ anhaken, dann aktualisieren.")
            return
        }
        automationGranted = true
        hasFailed = false
        items = LoginItemScripts.parseList(output).map { LoginItemEntry(name: $0.name, path: $0.path) }
        statusMessage = items.isEmpty ? String(localized: "Keine Login-Items aktiv.") : String(localized: "\(items.count) Login-Items aktiv.")
    }

    func remove(_ item: LoginItemEntry) {
        if OsascriptRunner.run(LoginItemScripts.remove(name: item.name), label: "login items remove") != nil {
            items.removeAll { $0.id == item.id }
            hasFailed = false
            statusMessage = String(localized: "\(item.name) entfernt.")
        } else {
            hasFailed = true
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
        if OsascriptRunner.run(invocation, label: "login items add") != nil {
            statusMessage = String(localized: "Login-Item hinzugefügt.")
            refresh()
        } else {
            hasFailed = true
            statusMessage = String(localized: "Login-Item konnte nicht hinzugefügt werden.")
        }
    }
}
