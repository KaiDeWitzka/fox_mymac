import Foundation
import Observation
import FoxMymacCore

/// F35: versteckte Einstellungen – Ursprungswert wird vor dem Ändern gespeichert, „Zurücksetzen“ pro
/// Einstellung und für alle. Persistenz der Ursprungswerte in den App-eigenen UserDefaults.
@MainActor
@Observable
final class HiddenSettingsService {
    struct Row: Identifiable {
        let id: String
        let setting: HiddenSetting
        var current: String?
        var applied: Bool
    }

    var rows: [Row] = []
    var statusMessage = ""

    private let originalsKey = "fox_mymac.f35.originals"

    func load() {
        rows = HiddenSettings.all.map { s in
            let current = ShellRunner.run(HiddenSettings.readCommand(s).path, HiddenSettings.readCommand(s).arguments)
            return Row(id: s.id, setting: s, current: current?.trimmingCharacters(in: .whitespacesAndNewlines), applied: isApplied(s))
        }
        statusMessage = ""
    }

    func apply(_ row: Row) {
        let s = row.setting
        if originals[s.id] == nil {
            originals[s.id] = row.current ?? "__none__"
        }
        let cmd = HiddenSettings.writeCommand(s)
        guard ShellRunner.run(cmd.path, cmd.arguments) != nil else {
            statusMessage = String(localized: "Konnte „\(s.title)“ nicht setzen.")
            return
        }
        saveOriginals()
        load()
        statusMessage = String(format: String(localized: "„%@“ gesetzt. Finder/Dock-Neustart siehe Wartung."), s.title)
    }

    func reset(_ row: Row) {
        let s = row.setting
        let original = originals[s.id]
        let cmd: (path: String, arguments: [String])
        if let original, original != "__none__" {
            cmd = ("/usr/bin/defaults", ["write", s.domain, s.key, s.type, original])
        } else {
            cmd = HiddenSettings.deleteCommand(s)
        }
        guard ShellRunner.run(cmd.path, cmd.arguments) != nil else { return }
        originals.removeValue(forKey: s.id)
        saveOriginals()
        load()
        statusMessage = String(format: String(localized: "„%@“ zurückgesetzt."), s.title)
    }

    func resetAll() {
        for row in rows where originals[row.id] != nil { reset(row) }
        statusMessage = String(localized: "Alle versteckten Einstellungen zurückgesetzt.")
    }

    private func isApplied(_ s: HiddenSetting) -> Bool {
        let current = ShellRunner.run(HiddenSettings.readCommand(s).path, HiddenSettings.readCommand(s).arguments)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return current == s.value
    }

    /// IDs mit gespeichertem Ursprungswert (für „Zurücksetzen“-Buttons in der UI).
    var originalsKeys: [String] { Array(originals.keys) }

    private var originals: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: originalsKey) as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: originalsKey) }
    }

    private func saveOriginals() {
        UserDefaults.standard.set(originals, forKey: originalsKey)
    }
}
