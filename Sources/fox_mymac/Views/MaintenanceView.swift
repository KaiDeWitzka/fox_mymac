import SwiftUI
import FoxMymacCore

struct MaintenanceView: View {
    @Bindable var sleep: SleepService
    @Bindable var maintenance: MaintenanceService
    @State private var pendingAction: MaintenanceAction?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Ruhezustand & Wartung")
                    .font(.largeTitle.bold())

                Group {
                    HStack {
                        Text("Ruhezustand (B19, nur lesend)").font(.headline)
                        Spacer()
                        Button("Aktualisieren") { Task { await sleep.load() } }
                            .disabled(sleep.isLoading)
                    }
                    if sleep.blockers.isEmpty {
                        Text(sleep.isLoading ? "Lade …" : "Aktuell keine Sleep-Blocker.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(sleep.blockers, id: \.self) { Text("• \($0) blockiert den Ruhezustand").font(.caption) }
                    }
                    if !sleep.events.isEmpty {
                        Text("Letzte Sleep-/Wake-Einträge:").font(.caption.bold())
                        ForEach(sleep.events, id: \.self) { Text($0).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1) }
                    }
                    Text(sleep.statusMessage).font(.caption).foregroundStyle(.secondary)
                }

                Group {
                    Text("Wartung").font(.headline)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(MaintenanceAction.allCases) { action in
                            maintenanceRow(action)
                            if action != MaintenanceAction.allCases.last { Divider() }
                        }
                    }
                    Text(maintenance.statusMessage).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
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

    /// Zeile mit Beschreibung links und gleich breitem Knopf rechts.
    private func maintenanceRow(_ action: MaintenanceAction) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(action.title).font(.body.bold())
                Text(action.detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if action.needsAdmin {
                Label("Admin-Passwort", systemImage: "lock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button("Ausführen …") { pendingAction = action }
                .buttonStyle(.bordered)
                .disabled(maintenance.isRunning)
                .accessibilityLabel("\(action.title) ausführen")
        }
        .padding(.vertical, 8)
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
