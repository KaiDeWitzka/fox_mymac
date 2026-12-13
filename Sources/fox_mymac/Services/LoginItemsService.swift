import Foundation
import Observation
import ApplicationServices
import FoxMymacCore

@MainActor
@Observable
final class LoginItemsService {
    var items: [LoginItemEntry] = []
    var accessibilityTrusted = false
    var statusMessage = ""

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
        guard let output = OsascriptRunner.run(LoginItemScripts.list()) else {
            statusMessage = "Login-Items konnten nicht gelesen werden."
            return
        }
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
