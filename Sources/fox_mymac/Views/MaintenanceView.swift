import SwiftUI
import FoxMymacCore

struct MaintenanceView: View {
    @Bindable var sleep: SleepService
    @Bindable var maintenance: MaintenanceService
    @State private var pendingAction: MaintenanceAction?

    // Gruppierte Liste wie in den Systemeinstellungen. Die Breite ist begrenzt, damit die Knöpfe
    // auch in einem breiten Fenster bei ihrem Text bleiben.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Ruhezustand & Wartung")
                .font(.largeTitle.bold())
                .padding([.top, .horizontal], 24)

            Form {
                sleepSection
                Section {
                    ForEach(MaintenanceAction.allCases) { maintenanceRow($0) }
                } header: {
                    Text("Wartung")
                } footer: {
                    if !maintenance.statusMessage.isEmpty {
                        Text(maintenance.statusMessage)
                        if maintenance.hasFailed { LogButton() }
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: 760, maxHeight: .infinity, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .confirmationDialog(pendingAction.map { "\($0.title)?" } ?? "", isPresented: .init(
            get: { pendingAction != nil },
            set: { if !$0 { pendingAction = nil } }
        ), titleVisibility: .visible, presenting: pendingAction) { action in
            Button("Ausführen") { execute(action) }
            Button("Abbrechen", role: .cancel) {}
        } message: { action in
            Text(action.detail)
        }
        .onAppear {
            if sleep.blockers.isEmpty && sleep.events.isEmpty && !sleep.isLoading {
                Task { await sleep.load() }
            }
        }
    }

    private var sleepSection: some View {
        Section("Ruhezustand") {
            HStack {
                if sleep.isLoading {
                    Text("Wird geprüft …")
                } else if sleep.blockers.isEmpty {
                    Label("Nichts hält den Mac wach", systemImage: "checkmark.circle")
                } else {
                    Label("Diese Programme halten den Mac wach", systemImage: "exclamationmark.triangle")
                }
                Spacer()
                Button("Aktualisieren") { Task { await sleep.load() } }
                    .disabled(sleep.isLoading)
            }
            ForEach(sleep.blockers, id: \.self) { Text($0) }
            if !sleep.events.isEmpty {
                DisclosureGroup("Letzte Ruhe- und Aufwachzeiten") {
                    ForEach(sleep.events, id: \.self) {
                        Text($0)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .help($0)
                    }
                }
            }
        }
    }

    /// Titel und Erklärung links, gleich breiter Knopf rechts; das Schloss steht für das Admin-Passwort.
    private func maintenanceRow(_ action: MaintenanceAction) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(action.title)
                Text(action.detail).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if action.needsAdmin {
                Image(systemName: "lock")
                    .foregroundStyle(.secondary)
                    .help("Fragt nach dem Admin-Passwort")
                    .accessibilityLabel("Fragt nach dem Admin-Passwort")
            }
            Button("Ausführen …") { pendingAction = action }
                .disabled(maintenance.isRunning)
                .accessibilityLabel("\(action.title) ausführen")
        }
    }

    private func execute(_ action: MaintenanceAction) {
        switch action {
        case .launchServices: maintenance.runRebuildLaunchServices()
        case .quickLook: maintenance.runResetQuickLook()
        case .finderDock: maintenance.runRestartFinderDock()
        case .flushDNS: maintenance.runFlushDNSCache()
        case .reindexSpotlight: maintenance.runReindexSpotlight()
        }
    }
}
