import SwiftUI
import FoxMymacCore

struct SecurityView: View {
    @Bindable var service: SecurityOverviewService
    @Bindable var permissions: PermissionService
    @Environment(\.colorScheme) private var scheme
    @State private var segment: Segment = .all
    @State private var selectedExtensionID: String?
    @State private var selectedAgentID: UUID?
    @State private var agentFilter: AgentFilter = .all

    enum Segment: String, CaseIterable {
        case all = "Alle"
        case protection = "Schutz"
        case extensions = "Erweiterungen"
        case agents = "Start-Objekte"
        case permissions = "Berechtigungen"
    }

    enum AgentFilter: String, CaseIterable {
        case all = "Alle"
        case nonApple = "Ohne Apple"
        case needsAttention = "Mit Hinweis"
    }

    var filteredAgents: [LaunchAgentEntry] {
        switch agentFilter {
        case .all: service.launchAgents
        case .nonApple: service.launchAgents.filter { !$0.label.hasPrefix("com.apple.") }
        case .needsAttention: service.launchAgents.filter { $0.isOrphaned || $0.signedBy == nil }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Sicherheitsübersicht")
                        .font(.largeTitle.bold())
                        .lineLimit(1)
                    HStack {
                        Picker("Bereich", selection: $segment) {
                            ForEach(Segment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 460)
                        Spacer()
                        Button("Aktualisieren") {
                            Task {
                                await service.load()
                                await permissions.load()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(service.isLoading)
                    }
                }

                if service.isLoading && service.items.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(0..<4, id: \.self) { _ in
                            Text("Placeholder Zeile").redacted(reason: .placeholder)
                        }
                    }
                } else if segment == .all || segment == .protection {
                    protectionView
                }

                if segment == .all || segment == .extensions {
                    extensionsView
                }

                if segment == .all || segment == .agents {
                    agentsView
                }

                if segment == .all || segment == .permissions {
                    permissionsView
                }

                HStack {
                    if service.isLoading { ProgressView() }
                    Text(service.statusMessage).foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            if service.items.isEmpty && !service.isLoading {
                Task {
                    await service.load()
                    await permissions.load()
                }
            }
        }
    }

    private var protectionView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Schutzfunktionen (C21)").font(.headline)
            if service.items.isEmpty {
                Text("Noch nicht geprüft – „Aktualisieren“ klicken.").foregroundStyle(.primary)
            }
            HStack(alignment: .top, spacing: 32) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(service.items.prefix(3)) { item in
                        protectionRow(item)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(service.items.dropFirst(3)) { item in
                        protectionRow(item)
                    }
                }
            }
            if !service.profiles.isEmpty {
                LabeledContent("Profile & MDM (C22)", value: "\(service.profiles.count) installiert")
            }
            if !service.xprotectUpdate.isEmpty {
                LabeledContent("XProtect (C24)", value: service.xprotectUpdate)
            }
        }
    }

    private func protectionRow(_ item: SecurityItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: StatusSymbol.symbol(for: item.level))
                .foregroundStyle(item.level == .ok ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.body.bold())
                Text(item.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if let url = item.settingsURL, let link = URL(string: url) {
                Link("Einstellungen", destination: link).font(.caption)
            }
        }
        .padding(.vertical, 2)
    }

    private var permissionsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Datenschutz-Berechtigungen (C9)").font(.headline)
            if permissions.items.isEmpty {
                Text("Noch nicht geprüft – „Aktualisieren“ klicken.").foregroundStyle(.primary)
            }
            ForEach(permissions.items) { item in
                HStack(spacing: 8) {
                    Image(systemName: item.granted ? "checkmark.circle" : "exclamationmark.triangle")
                        .foregroundStyle(item.granted ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(.body.bold())
                        Text(item.detail).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Link("Einstellungen", destination: URL(string: item.settingsURL)!).font(.caption)
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var extensionsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Systemerweiterungen (C23)").font(.headline)
            if service.extensions.contains(where: { $0.status == .waitingForUser }) {
                HStack {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(FoxTheme.warn(scheme))
                    Text("Eine Erweiterung wartet auf Freigabe.")
                    Link("Einstellungen öffnen", destination: URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.Extensions")!)
                        .font(.caption)
                }
                .padding(8)
                .background(FoxTheme.warn(scheme).opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }
            if service.extensions.isEmpty {
                Text("Keine Systemerweiterungen installiert.").foregroundStyle(.primary)
            } else {
                Table(service.extensions, selection: $selectedExtensionID) {
                    TableColumn("Name") { e in
                        Text(e.name).font(.body.bold())
                    }
                    TableColumn("Status") { e in
                        Label(e.status.rawValue, systemImage: e.status == .active ? "checkmark.circle" : "clock")
                            .foregroundStyle(e.status == .active ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                    }
                    TableColumn("Team-ID") { e in Text(e.teamID).font(.caption.monospaced()) }
                    TableColumn("Bundle-ID") { e in Text(e.bundleID).font(.caption.monospaced()) }
                    TableColumn("Version") { e in Text(e.version).foregroundStyle(.primary) }
                    TableColumn("Typ") { e in Text(e.category).foregroundStyle(.primary) }
                }
                .frame(minHeight: 120)
            }
        }
    }

    private var agentsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Start-Objekte (B6, nur lesend)")
                    .font(.headline)
                    .lineLimit(1)
                Picker("Filter", selection: $agentFilter) {
                    ForEach(AgentFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 320)
            }
            if filteredAgents.isEmpty {
                Text("Keine Start-Objekte gefunden.").foregroundStyle(.primary)
            } else {
                Table(filteredAgents, selection: $selectedAgentID) {
                    TableColumn("Name") { a in
                        HStack(spacing: 6) {
                            if a.isOrphaned || a.signedBy == nil {
                                Image(systemName: "exclamationmark.triangle").foregroundStyle(FoxTheme.warn(scheme))
                            }
                            Text(a.label)
                        }
                    }
                    TableColumn("Start") { a in Text(a.startKind).foregroundStyle(.primary) }
                    TableColumn("Zustand") { a in
                        if let running = a.running {
                            Text(running ? "läuft (PID \(a.pid ?? 0))" : "läuft nicht").foregroundStyle(.primary)
                        } else {
                            Text("unbekannt").foregroundStyle(.primary)
                        }
                    }
                    TableColumn("Ort") { a in Text(a.location).foregroundStyle(.primary) }
                }
                .frame(minHeight: 120)
            }
        }
        .inspector(isPresented: Binding(get: { selectedAgentID != nil }, set: { if !$0 { selectedAgentID = nil } })) {
            if let agent = filteredAgents.first(where: { $0.id == selectedAgentID }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(agent.label).font(.headline)
                        if agent.isOrphaned {
                            Label("Verwaist: Programm fehlt", systemImage: "exclamationmark.triangle")
                                .foregroundStyle(FoxTheme.warn(scheme))
                        }
                        if agent.programExists == true && agent.signedBy == nil {
                            Label("Nicht signiert", systemImage: "exclamationmark.triangle")
                                .foregroundStyle(FoxTheme.warn(scheme))
                        }
                        LabeledContent("Programm", value: agent.program ?? "–")
                        LabeledContent("Start", value: agent.startKind)
                        LabeledContent("Signiert von", value: agent.signedBy ?? "–")
                        LabeledContent("Letzter Exit-Code", value: agent.lastExitStatus.map(String.init) ?? "–")
                        LabeledContent("Pfad", value: agent.path)
                            .font(.caption.monospaced())
                        Button("Im Finder zeigen") {
                            NSWorkspace.shared.selectFile(agent.path, inFileViewerRootedAtPath: "")
                        }
                    }
                    .padding(16)
                }
                .inspectorColumnWidth(min: 260, ideal: 320)
            }
        }
    }
}
