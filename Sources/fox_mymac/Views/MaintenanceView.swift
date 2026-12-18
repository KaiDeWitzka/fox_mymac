import SwiftUI

struct MaintenanceView: View {
    @Bindable var sleep: SleepService
    @Bindable var maintenance: MaintenanceService
    @State private var pendingAction: PendingAction?

    private enum PendingAction: Identifiable {
        case launchServices, quickLook, finderDock, flushDNS, reindexSpotlight
        var id: Self { self }
    }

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
                    VStack(alignment: .leading, spacing: 8) {
                        maintenanceButton("LaunchServices neu aufbauen (E30)") { pendingAction = .launchServices }
                        maintenanceButton("QuickLook-Cache zurücksetzen (E31)") { pendingAction = .quickLook }
                        maintenanceButton("Finder, Dock, Menüleiste neu starten (E32)") { pendingAction = .finderDock }
                        maintenanceButton("DNS-Cache leeren – Admin (E33)") { pendingAction = .flushDNS }
                        maintenanceButton("Spotlight neu indizieren – Admin, dauert (E34)") { pendingAction = .reindexSpotlight }
                    }
                    Text(maintenance.statusMessage).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .confirmationDialog("Wirklich ausführen?", isPresented: .init(
            get: { pendingAction != nil },
            set: { if !$0 { pendingAction = nil } }
        ), titleVisibility: .visible) {
            Button("Ausführen", role: .destructive) { executePending() }
            Button("Abbrechen", role: .cancel) { pendingAction = nil }
        }
        .onAppear {
            if sleep.blockers.isEmpty && sleep.events.isEmpty && !sleep.isLoading {
                Task { await sleep.load() }
            }
        }
    }

    private func maintenanceButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .disabled(maintenance.isRunning)
    }

    private func executePending() {
        switch pendingAction {
        case .launchServices: maintenance.runRebuildLaunchServices()
        case .quickLook: maintenance.runResetQuickLook()
        case .finderDock: maintenance.runRestartFinderDock()
        case .flushDNS: maintenance.runFlushDNSCache()
        case .reindexSpotlight: maintenance.runReindexSpotlight()
        case .none: break
        }
        pendingAction = nil
    }
}
