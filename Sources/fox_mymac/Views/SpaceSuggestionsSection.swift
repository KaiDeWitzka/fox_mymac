import SwiftUI
import FoxMymacCore

/// A36: Vorschlagsliste mit optionalem GB-Ziel; jeder Vorschlag hat genau eine Aktion.
struct SpaceSuggestionsSection: View {
    @Bindable var analysis: SpaceAnalysisService
    @Bindable var ai: AIService
    @Binding var selection: SidebarItem

    var body: some View {
        StorageCard(title: "Vorschläge zum Aufräumen", text: "Sucht im Benutzerordner oder auf einem externen Laufwerk nach Dateien, die oft entbehrlich sind. Gelöscht wird hier nichts.") {
            Picker("Laufwerk", selection: $analysis.selectedDrive) {
                Text("Dein Benutzerordner").tag(String?.none)
                ForEach(analysis.drives) { drive in
                    Text("\(drive.name), \(size(drive.freeBytes)) frei").tag(String?.some(drive.path))
                }
            }
            .fixedSize()
            .disabled(analysis.isAnalyzing)
            .task { await analysis.loadDrives() }
            .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didMountNotification)) { _ in
                Task { await analysis.loadDrives() }
            }
            .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didUnmountNotification)) { _ in
                Task { await analysis.loadDrives() }
            }
            if !analysis.backupDrives.isEmpty {
                Text("Nicht zur Auswahl: \(analysis.backupDrives.joined(separator: ", ")). Auf Time-Machine-Laufwerken kann Löschen von Hand die Backups beschädigen.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                TextField("Ziel in GB (optional)", text: $analysis.targetGB)
                    .frame(width: 140)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("Ziel in GB, optional")
                Button(analysis.isAnalyzing ? "Analysiere …" : "Analysieren") {
                    Task { await analysis.analyze() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(analysis.isAnalyzing)
                if analysis.isAnalyzing && analysis.selectedDrive != nil {
                    Button("Abbrechen") { analysis.cancel() }.buttonStyle(.bordered)
                }
            }
            if analysis.isAnalyzing && analysis.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(0..<3, id: \.self) { _ in
                        Text(verbatim: "Platzhalter").redacted(reason: .placeholder)
                    }
                }
            }
            if !analysis.suggestions.isEmpty {
                let list = analysis.targetBytes != nil ? analysis.planned : analysis.suggestions
                if analysis.targetBytes != nil {
                    let sum = list.reduce(0) { $0 + $1.estimatedBytes }
                    Text("Mit diesen \(list.count) Schritten etwa \(size(sum)) frei.")
                        .foregroundStyle(.secondary)
                    if let target = analysis.targetBytes, sum < target {
                        Text("Das reicht nicht für dein Ziel, es fehlen etwa \(size(target - sum)).")
                            .foregroundStyle(.secondary)
                    }
                }
                group("Unbedenklich", list.filter { !$0.needsReview })
                group("Vorher ansehen", list.filter(\.needsReview))
            }
            if !analysis.statusMessage.isEmpty {
                Text(analysis.statusMessage).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func group(_ title: LocalizedStringKey, _ list: [SpaceSuggestion]) -> some View {
        if !list.isEmpty {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(list) { s in
                VStack(alignment: .leading, spacing: 4) {
                    row(s)
                    if !s.items.isEmpty { details(s) }
                }
                .padding(.vertical, 3)
            }
        }
    }

    private func row(_ s: SpaceSuggestion) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(s.title)
                Text(s.reason).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if s.estimatedBytes > 0 {
                Text(size(s.estimatedBytes)).monospacedDigit().frame(width: 80, alignment: .trailing)
            }
            // Ein reiner Hinweis (Schnappschüsse) hat nichts zu öffnen und bekommt keinen Knopf.
            if s.finderPath != nil || s.targetSection != nil {
                Button(s.actionTitle) { open(s) }.buttonStyle(.bordered)
            }
        }
    }

    /// Fundstellen zum Aufklappen, höchstens 20; nur ansehen, hier wird nichts gelöscht.
    private func details(_ s: SpaceSuggestion) -> some View {
        DisclosureGroup("Fundstellen anzeigen (\(s.items.count))") {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(s.items.prefix(20)) { item in
                    HStack(spacing: 8) {
                        Text(item.name).lineLimit(1).truncationMode(.middle).help(item.path)
                        Spacer()
                        Text(size(item.bytes)).monospacedDigit()
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: item.path)])
                        } label: {
                            Image(systemName: "magnifyingglass")
                        }
                        .buttonStyle(.borderless)
                        .help("Im Finder zeigen")
                        .accessibilityLabel("\(item.name) im Finder zeigen")
                    }
                }
                if s.items.count > 20 {
                    Text("… und \(s.items.count - 20) weitere").foregroundStyle(.secondary)
                }
            }
            .padding(.top, 4)
        }
    }

    private func open(_ s: SpaceSuggestion) {
        if let path = s.finderPath {
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
        } else if let section = s.targetSection,
                  let item = SidebarModel.all.first(where: { $0.id == section }) {
            selection = item
        }
    }

    private func size(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
