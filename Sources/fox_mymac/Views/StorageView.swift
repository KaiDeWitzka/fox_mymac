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
                header

                if scanner.isScanning {
                    ProgressView(scanner.statusMessage)
                } else {
                    Text(scanner.statusMessage)
                        .foregroundStyle(.secondary)
                }

                // Kein List: In einer ScrollView bekommt es keine eigene Höhe.
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(entries) { entry in
                        row(entry)
                        Divider()
                    }
                }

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

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(showCaches ? "App-Caches" : "Größte Ordner im Home-Verzeichnis")
                .font(.largeTitle.bold())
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
        }
    }

    private func row(_ entry: StorageEntry) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(entry.name).font(.headline)
                Text(entry.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            Text(entry.sizeText).font(.body.monospacedDigit())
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
        .padding(.vertical, 6)
    }
}
