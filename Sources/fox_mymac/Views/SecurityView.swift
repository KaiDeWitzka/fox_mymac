import SwiftUI
import FoxMymacCore

struct SecurityView: View {
    @Bindable var service: SecurityOverviewService
    @Bindable var permissions: PermissionService
    @Bindable var suspicion: SuspicionService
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
        case suspicion = "Verdacht"

        /// Text für die Oberfläche in der Sprache der App.
        var title: String {
            switch self {
            case .all: String(localized: "Alle")
            case .protection: String(localized: "Schutz")
            case .extensions: String(localized: "Erweiterungen")
            case .agents: String(localized: "Start-Objekte")
            case .permissions: String(localized: "Berechtigungen")
            case .suspicion: String(localized: "Verdacht")
            }
        }
    }

    enum AgentFilter: String, CaseIterable {
        case all = "Alle"
        case nonApple = "Ohne Apple"
        case needsAttention = "Mit Hinweis"

        /// Text für die Oberfläche in der Sprache der App.
        var title: String {
            switch self {
            case .all: String(localized: "Alle")
            case .nonApple: String(localized: "Ohne Apple")
            case .needsAttention: String(localized: "Mit Hinweis")
            }
        }
    }

    var filteredAgents: [LaunchAgentEntry] {
        switch agentFilter {
        case .all: service.launchAgents
        case .nonApple: service.launchAgents.filter { !$0.label.hasPrefix("com.apple.") }
        case .needsAttention: service.launchAgents.filter { $0.isOrphaned || $0.signedBy == nil }
        }
    }

    private var selectedAgent: LaunchAgentEntry? {
        guard let id = selectedAgentID else { return nil }
        return filteredAgents.first(where: { $0.id == id })
    }

    private var inspectorShown: Binding<Bool> {
        Binding(get: { selectedAgentID != nil }, set: { if !$0 { selectedAgentID = nil } })
    }

    // Aufbau: Kopf fest oben, darunter entweder eine scrollende Seite (Alle, Schutz,
    // Berechtigungen) oder eine Tabelle über die ganze Fläche (Erweiterungen, Start-Objekte).
    // Der Inspector hängt an der obersten Ebene; innerhalb der scrollenden Seite verschob er
    // den Abschnitt „Start-Objekte“ über die Schutzfunktionen.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 16)

            Group {
                switch segment {
                case .extensions:
                    extensionsView(fill: true)
                        .padding(.horizontal, 24)
                case .agents:
                    agentsView(fill: true)
                        .padding(.horizontal, 24)
                default:
                    ScrollView {
                        VStack(alignment: .leading, spacing: 28) {
                            if segment == .all || segment == .protection {
                                protectionView
                            }
                            if segment == .all {
                                extensionsView(fill: false)
                                agentsView(fill: false)
                            }
                            if segment == .all || segment == .permissions {
                                permissionsView
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            HStack {
                if service.isLoading { ProgressView().controlSize(.small) }
                Text(service.statusMessage).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
        }
        .inspector(isPresented: inspectorShown) {
            agentInspector
                .inspectorColumnWidth(min: 260, ideal: 320)
        }
        .onChange(of: segment) { _, newValue in
            if newValue != .all && newValue != .agents { selectedAgentID = nil }
        }
        .onChange(of: agentFilter) { _, _ in
            if selectedAgentID != nil && selectedAgent == nil { selectedAgentID = nil }
        }
        .onAppear {
            if service.items.isEmpty && !service.isLoading {
                Task {
                    await service.load()
                    await permissions.load()
                    await suspicion.load(launchAgents: service.launchAgents)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sicherheitsübersicht")
                .font(.largeTitle.bold())
                .lineLimit(1)
            HStack {
                Picker("Bereich", selection: $segment) {
                    ForEach(Segment.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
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
    }

    @ViewBuilder
    private var protectionView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Schutzfunktionen").font(.headline)
            if service.isLoading && service.items.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(0..<4, id: \.self) { _ in
                        Text(verbatim: "Platzhalter Zeile").redacted(reason: .placeholder)
                    }
                }
            } else if service.items.isEmpty {
                Text("Noch nicht geprüft – „Aktualisieren“ klicken.").foregroundStyle(.primary)
            } else {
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
            }
            if !service.profiles.isEmpty {
                LabeledContent("Profile & MDM", value: String(localized: "\(service.profiles.count) installiert"))
            }
            if !service.xprotectUpdate.isEmpty {
                LabeledContent("XProtect", value: service.xprotectUpdate)
            }
        }
    }

    private func protectionRow(_ item: SecurityItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: StatusSymbol.symbol(for: item.level))
                .foregroundStyle(item.level == .ok ? FoxTheme.ok(scheme) : item.level == .info ? .secondary : FoxTheme.warn(scheme))
                .accessibilityHidden(true)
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
            Text("Datenschutz-Berechtigungen").font(.headline)
            if permissions.items.isEmpty {
                Text("Noch nicht geprüft – „Aktualisieren“ klicken.").foregroundStyle(.primary)
            }
            ForEach(permissions.items) { item in
                HStack(spacing: 8) {
                    Image(systemName: item.granted ? "checkmark.circle" : "exclamationmark.triangle")
                        .foregroundStyle(item.granted ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                        .accessibilityHidden(true)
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

    /// `fill`: Tabelle nutzt die ganze Fläche (eigener Bereich). Sonst feste Höhe nach Zeilenzahl,
    /// weil eine Tabelle in einer scrollenden Seite sonst nur ihre Mindesthöhe bekommt.
    private func extensionsView(fill: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Systemerweiterungen").font(.headline)
            if service.extensions.contains(where: { $0.status == .waitingForUser }) {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(FoxTheme.warn(scheme))
                        .accessibilityHidden(true)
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
                        Text(e.name).font(.body.bold()).lineLimit(1).help(e.name)
                    }
                    .width(min: 160, ideal: 220)
                    TableColumn("Status") { e in
                        Label(e.status.title, systemImage: e.status == .active ? "checkmark.circle" : "clock")
                            .foregroundStyle(e.status == .active ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                    }
                    .width(min: 110, ideal: 140)
                    TableColumn("Team-ID") { e in Text(e.teamID).font(.caption.monospaced()) }
                        .width(min: 80, ideal: 100)
                    TableColumn("Bundle-ID") { e in
                        Text(e.bundleID).font(.caption.monospaced())
                            .lineLimit(1).truncationMode(.middle).help(e.bundleID)
                    }
                    .width(min: 180, ideal: 260)
                    TableColumn("Version") { e in Text(e.version).foregroundStyle(.primary) }
                        .width(min: 60, ideal: 80)
                    TableColumn("Typ") { e in Text(e.category).foregroundStyle(.primary) }
                        .width(min: 80, ideal: 120)
                }
                .frame(height: fill ? nil : CGFloat(TableSizing.height(rowCount: service.extensions.count)))
                .frame(maxHeight: fill ? .infinity : nil)
            }
        }
        .padding(.bottom, fill ? 8 : 0)
    }

    private func agentsView(fill: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text("Start-Objekte (nur lesend)")
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Picker("Filter", selection: $agentFilter) {
                    ForEach(AgentFilter.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityLabel("Start-Objekte filtern")
            }
            if filteredAgents.isEmpty {
                Text("Keine Start-Objekte gefunden.").foregroundStyle(.primary)
            } else {
                Table(filteredAgents, selection: $selectedAgentID) {
                    TableColumn("Name") { a in
                        HStack(spacing: 6) {
                            if a.isOrphaned || a.signedBy == nil {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundStyle(FoxTheme.warn(scheme))
                                    .accessibilityLabel("Hinweis")
                            }
                            // In der Mitte kürzen: Labels gleicher Herkunft unterscheiden sich hinten.
                            Text(a.label)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(a.label)
                        }
                    }
                    .width(min: 220, ideal: 340)
                    TableColumn("Start") { a in Text(a.startKind).foregroundStyle(.primary) }
                        .width(min: 90, ideal: 110)
                    TableColumn("Zustand") { a in
                        if let running = a.running {
                            Text(running ? "läuft (PID \(a.pid ?? 0))" : "läuft nicht").foregroundStyle(.primary)
                        } else {
                            Text("unbekannt").foregroundStyle(.primary)
                        }
                    }
                    .width(min: 90, ideal: 120)
                    TableColumn("Ort") { a in Text(a.location).foregroundStyle(.primary) }
                        .width(min: 90, ideal: 120)
                }
                .frame(height: fill ? nil : CGFloat(TableSizing.height(rowCount: filteredAgents.count)))
                .frame(maxHeight: fill ? .infinity : nil)
            }
        }
        .padding(.bottom, fill ? 8 : 0)
    }

    @ViewBuilder
    private var agentInspector: some View {
        if let agent = selectedAgent {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(agent.label).font(.headline).textSelection(.enabled)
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
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            Text("Kein Start-Objekt ausgewählt.")
                .foregroundStyle(.secondary)
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
