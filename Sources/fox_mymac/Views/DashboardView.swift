import SwiftUI
import UniformTypeIdentifiers
import FoxMymacCore

struct DashboardView: View {
    @Bindable var systemInfo: SystemInfoService
    @Bindable var security: SecurityOverviewService
    @Bindable var cleanup: CleanupService
    @Bindable var downloads: DownloadsCleaner
    @Bindable var logs: LogCleaner
    @Bindable var sleep: SleepService
    @Bindable var diagnostics: DiagnosticsService
    @Bindable var spaceAnalysis: SpaceAnalysisService
    @Bindable var ai: AIService
    @Bindable var suspicion: SuspicionService
    @Binding var selection: SidebarItem
    @Environment(\.colorScheme) private var scheme

    @State private var lastChecked: Date?
    @State private var showExport = false
    @State private var omitSerial = true
    @State private var exportText = ""

    private var findings: [Finding] {
        var built = Findings.build(
            securityLevels: security.items.map { ($0.title, $0.level.rawValue, $0.settingsURL) },
            volumeFree: systemInfo.info.volumeTotal > 0 ? systemInfo.info.volumeFree : nil,
            volumeTotal: systemInfo.info.volumeTotal,
            cleanupBytes: cleanup.entries.reduce(0) { $0 + $1.sizeBytes },
            downloadsBytes: downloads.entries.reduce(0) { $0 + $1.sizeBytes },
            logsBytes: logs.entries.reduce(0) { $0 + $1.sizeBytes }
        )
        // Befunde betreffen diesen Mac, nicht ein externes Laufwerk.
        built += (spaceAnalysis.selectedDrive == nil ? spaceAnalysis.suggestions : []).map {
            Finding(id: "a36-\($0.id)", severity: .canGo, title: $0.title,
                    detail: "\(ByteCountFormatter.string(fromByteCount: $0.estimatedBytes, countStyle: .file)) – \($0.reason)",
                    targetSection: $0.targetSection, actionTitle: $0.actionTitle, source: String(localized: "Speicher-Analyse"))
        }
        return built
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Übersicht")
                            .font(.largeTitle.bold())
                        Text(lastChecked.map { String(localized: "Zuletzt geprüft: \($0.formatted(date: .abbreviated, time: .shortened))") } ?? String(localized: "Noch nicht geprüft"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Seriennummer weglassen", isOn: $omitSerial)
                        .toggleStyle(.checkbox)
                        .font(.caption)
                    Button("Bericht exportieren") {
                        exportText = ReportBuilder.build(ReportInput(
                            modelName: systemInfo.info.modelName,
                            modelIdentifier: systemInfo.info.modelIdentifier,
                            chip: systemInfo.info.chip,
                            cpuCores: systemInfo.info.cpuCores,
                            ramBytes: systemInfo.info.ramBytes,
                            gpu: systemInfo.info.gpu,
                            serial: systemInfo.info.serial,
                            osVersion: systemInfo.info.osVersion,
                            volumeTotal: systemInfo.info.volumeTotal,
                            volumeFree: systemInfo.info.volumeFree,
                            pendingUpdates: systemInfo.info.pendingUpdates,
                            securityLevels: security.items.map { ($0.title, $0.level.rawValue) }
                        ), omitSerial: omitSerial)
                        showExport = true
                    }
                    .buttonStyle(.bordered)
                    Button("Alles prüfen") {
                        Task {
                            await systemInfo.load()
                            await security.load()
                            await cleanup.scan()
                            await downloads.scan()
                            await logs.scan()
                            await sleep.load()
                            await diagnostics.checkBackup()
                            lastChecked = Date()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }

                let groups = Findings.grouped(findings)
                if findings.isEmpty {
                    Text("Noch keine Befunde – „Alles prüfen“ klicken.").foregroundStyle(.secondary)
                }

                findingGroup(String(localized: "Braucht dich"), groups.needsYou, symbol: "exclamationmark.triangle", color: FoxTheme.warn(scheme))
                findingGroup(String(localized: "Kann weg"), groups.canGo, symbol: "trash", color: .secondary)
                if !groups.ok.isEmpty {
                    DisclosureGroup("In Ordnung (\(groups.ok.count))") {
                        ForEach(groups.ok) { finding in
                            findingRow(finding, color: FoxTheme.ok(scheme))
                        }
                    }
                }

                SpaceSuggestionsSection(analysis: spaceAnalysis, ai: ai, selection: $selection)

                if ai.available, !spaceAnalysis.suggestions.isEmpty {
                    Button("Vorschläge zusammenfassen (lokale KI)") {
                        Task { await ai.summarize(spaceAnalysis.suggestions) }
                    }
                    .buttonStyle(.bordered)
                }
                if ai.isBusy { ProgressView().padding(.top, 4) }
                if !ai.lastAnswer.isEmpty {
                    Text(ai.lastAnswer)
                        .font(.callout)
                        .padding(10)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                        .padding(.top, 4)
                }

                stateTable

                HStack {
                    Button("Systeminfos aktualisieren") {
                        Task { await systemInfo.load() }
                    }
                    Button(systemInfo.isCheckingUpdates ? "Suche Updates …" : "Nach Updates suchen") {
                        Task { await systemInfo.checkUpdates() }
                    }
                    .disabled(systemInfo.isCheckingUpdates)
                }
                .buttonStyle(.bordered)

                if !systemInfo.info.pendingUpdates.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Verfügbare Updates:").font(.headline)
                        ForEach(systemInfo.info.pendingUpdates, id: \.self) { Text("• \($0)").font(.caption) }
                    }
                }

                Text(systemInfo.statusMessage).foregroundStyle(.secondary)
                if systemInfo.hasFailed { LogButton() }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fileExporter(isPresented: $showExport,
                      document: TextReportDocument(text: exportText),
                      contentType: .plainText,
                      defaultFilename: "fox_mymac-bericht.md") { result in
            if case .failure(let error) = result { AppLog.shared.note("Bericht-Export fehlgeschlagen: \(error.localizedDescription)") }
        }
        .onAppear {
            Task {
                await systemInfo.load()
                await security.load()
                lastChecked = Date()
            }
        }
    }

    private func findingGroup(_ title: String, _ items: [Finding], symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if !items.isEmpty {
                Label(title, systemImage: symbol)
                    .font(.headline)
                    .foregroundStyle(color)
                ForEach(items) { finding in
                    findingRow(finding, color: color)
                }
            }
        }
    }

    @ViewBuilder
    private func aiButton(title: String, detail: String, size: Int64? = nil) -> some View {
        if ai.available {
            Button("Erklären") {
                Task { await ai.explain(title: title, detail: detail, sizeBytes: size) }
            }
            .buttonStyle(.bordered)
            .font(.caption)
        }
    }

    private func findingRow(_ finding: Finding, color: Color) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(finding.title).font(.body.bold())
                Text("\(finding.detail) · \(finding.source)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            aiButton(title: finding.title, detail: finding.detail)
            Button(finding.actionTitle) {
                if let section = finding.targetSection,
                   let item = SidebarModel.all.first(where: { $0.id == section }) {
                    selection = item
                } else if let url = finding.settingsURL, let link = URL(string: url) {
                    NSWorkspace.shared.open(link)
                }
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 4)
    }

    private var stateTable: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zustand").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                stateRow(String(localized: "Speicher"), systemInfo.info.volumeTotal > 0 ? String(localized: "\(systemInfo.info.volumeFreeText) frei von \(systemInfo.info.volumeTotalText)") : String(localized: "noch nicht geprüft"), section: "storage", ok: true)
                stateRow(String(localized: "Sicherheit"), String(localized: "\(security.items.filter { $0.level == .warn || $0.level == .off }.count) Warnung(en)"), section: "security", ok: security.items.allSatisfy { $0.level == .ok })
                stateRow(String(localized: "Ruhezustand"), sleep.blockers.isEmpty ? String(localized: "keine Blocker") : String(localized: "\(sleep.blockers.count) Blocker"), section: "maintenance", ok: sleep.blockers.isEmpty)
                stateRow(String(localized: "Backup: Time Machine"), diagnostics.backup?.text ?? String(localized: "noch nicht geprüft"), section: "diagnostics", ok: diagnostics.backup?.isRecent() ?? false)
                stateRow(String(localized: "Backup: iPhone und iPad"), diagnostics.deviceBackups?.text ?? String(localized: "noch nicht geprüft"), section: "diagnostics", ok: diagnostics.deviceBackups?.isRecent() ?? false)
                stateRow(String(localized: "Akku"), String(localized: "noch nicht geprüft"), section: nil, ok: false)
            }
        }
    }

    private func stateRow(_ title: String, _ detail: String, section: String?, ok: Bool) -> some View {
        GridRow {
            HStack(spacing: 6) {
                Image(systemName: ok ? "checkmark.circle" : "clock")
                    .foregroundStyle(ok ? FoxTheme.ok(scheme) : .secondary)
                Text(title).font(.body.bold())
            }
            Text(detail).foregroundStyle(.secondary)
            if let section {
                Button("Anzeigen") {
                    if let item = SidebarModel.all.first(where: { $0.id == section }) {
                        selection = item
                    }
                }
                .buttonStyle(.bordered)
                .font(.caption)
            } else {
                Text("")
            }
        }
    }
}

struct TextReportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    var text: String
    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        text = String(decoding: data, as: UTF8.self)
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
