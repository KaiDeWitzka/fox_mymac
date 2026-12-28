import SwiftUI
import FoxMymacCore

struct StorageView: View {
    @Bindable var scanner: DiskScanner
    @Bindable var spaceAnalysis: SpaceAnalysisService
    @Bindable var fullScan: FullScanService
    @Bindable var ai: AIService
    /// Auswahl der Seitenleiste; die Vorschläge springen darüber in den passenden Bereich.
    @Binding var selection: SidebarItem
    @Environment(UndoService.self) private var undo
    @State private var showCaches = false

    private var entries: [StorageEntry] { showCaches ? scanner.caches : scanner.topLevel }

    // Alles in einer ScrollView: Ihre Mindesthöhe ist klein, egal wie viel Inhalt sie hat. Vorher
    // verlangten die Abschnitte zusammen mehr Höhe als das Fenster, und das ganze Layout samt
    // Seitenleiste rutschte aus dem sichtbaren Bereich.
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Speicher").font(.largeTitle.bold())
                folders

                SpaceSuggestionsSection(analysis: spaceAnalysis, ai: ai, selection: $selection)

                FullScanSection(service: fullScan)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            if scanner.topLevel.isEmpty && !scanner.isScanning {
                Task { await scanner.scan() }
            }
        }
    }

    private var folders: some View {
        StorageCard(title: showCaches ? "Caches deiner Apps" : "Dein Benutzerordner",
                    text: showCaches ? "Zwischenspeicher, die Apps bei Bedarf neu anlegen. Das Größte zuerst."
                        : "Alles auf der obersten Ebene, das Größte zuerst. Versteckte Ordner wie „Library“ zeigt nur der Scan des ganzen Macs.") {
            HStack {
                Picker("Ansicht", selection: $showCaches) {
                    Text("Home").tag(false)
                    Text("Caches").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 180)
                Spacer()
                Button(scanner.isScanning ? "Scanne …" : "Erneut scannen") {
                    Task { await scanner.scan() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(scanner.isScanning)
            }

            if scanner.isScanning {
                ProgressView(scanner.statusMessage)
            } else {
                Text(scanner.statusMessage).foregroundStyle(.secondary)
            }

            // Kein List: In einer ScrollView bekommt es keine eigene Höhe.
            let total = entries.reduce(0) { $0 + $1.sizeBytes }
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(entries) { row($0, total: total) }
            }
        }
    }

    private func row(_ entry: StorageEntry, total: Int64) -> some View {
        HStack {
            SizeRow(name: entry.name, bytes: entry.sizeBytes, total: total).help(entry.path)
            if entry.isCache {
                Button(role: .destructive) {
                    undo.record(scanner.deleteCache(entry))
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Cache in den Papierkorb legen")
                .accessibilityLabel("Cache \(entry.name) in den Papierkorb legen")
            }
        }
    }
}
