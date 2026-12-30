import AppKit
import SwiftUI
import FoxMymacCore

/// Einstellungen (fox_mymac → Einstellungen, ⌘,).
struct SettingsView: View {
    /// Ohne App-Paket (`swift run`) gibt es keine Übersetzungen und keinen Ort für die Wahl.
    private static let domain = Bundle.main.bundleIdentifier
    private static let atLaunch = domain.map { LanguageChoice.load(domain: $0) } ?? .system

    @State private var choice = domain.map { LanguageChoice.load(domain: $0) } ?? .system
    @State private var restartFailed = false
    @State private var hidden = HiddenSettingsService()

    var body: some View {
        Form {
            Picker("Sprache", selection: $choice) {
                Text("Wie macOS").tag(LanguageChoice.system)
                Text(verbatim: "Deutsch").tag(LanguageChoice.de)
                Text(verbatim: "English").tag(LanguageChoice.en)
            }
            .disabled(Self.domain == nil)
            .onChange(of: choice) { _, new in new.save() }

            if Self.domain == nil {
                Text("Die Sprache lässt sich nur im App-Paket umstellen.")
                    .foregroundStyle(.secondary)
            } else if choice != Self.atLaunch {
                LabeledContent("Gilt nach einem Neustart der App.") {
                    Button("Jetzt neu starten") { restart() }
                }
                if restartFailed {
                    Text("Neustart fehlgeschlagen. Beende die App und öffne sie wieder.")
                        .foregroundStyle(.secondary)
                }
            }

            LabeledContent("Version") {
                Text(verbatim: AppVersion.current).textSelection(.enabled)
            }

            Section("Versteckte Einstellungen") {
                Text("Änderungen wirken nach einem Neustart von Finder/Dock (siehe Wartung). Ursprungswerte werden gespeichert und lassen sich einzeln oder alle zurücksetzen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach($hidden.rows) { $row in
                    HStack {
                        Toggle(row.setting.title, isOn: Binding(
                            get: { row.applied },
                            set: { on in if on { hidden.apply(row) } else { hidden.reset(row) } }
                        ))
                        Spacer()
                        if hidden.originalsKeys.contains(row.id) {
                            Button("Zurücksetzen") { hidden.reset(row) }
                                .buttonStyle(.bordered)
                                .font(.caption)
                        }
                    }
                }
                HStack {
                    Button("Alle zurücksetzen") { hidden.resetAll() }
                        .buttonStyle(.bordered)
                    Spacer()
                    Text(hidden.statusMessage).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .onAppear { hidden.load() }
        .formStyle(.grouped)
        .frame(width: 460, height: 230)
    }

    private func restart() {
        restartFailed = false
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        Task {
            do {
                _ = try await NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
                NSApplication.shared.terminate(nil)
            } catch {
                restartFailed = true
            }
        }
    }
}
