import SwiftUI
import FoxMymacCore

struct StorageView: View {
    @Bindable var scanner: DiskScanner
    @Bindable var spaceAnalysis: SpaceAnalysisService
    @Bindable var fullScan: FullScanService
    @Bindable var ai: AIService
    @State private var selection: SidebarItem = SidebarModel.all[1]
    @Environment(UndoService.self) private var undo
    @State private var showCaches = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(showCaches ? "App-Caches" : "Größte Ordner im Home-Verzeichnis")
                    .font(.largeTitle.bold())
                Spacer()
                Picker("Ansicht", selection: $showCaches) {
                    Text("Home").tag(false)
                    Text("Caches").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 180)
                Button(scanner.isScanning ? "Scanne …" : "Erneut scannen") {
                    Task { await scanner.scan() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(scanner.isScanning)
            }

            if scanner.isScanning {
                ProgressView(scanner.statusMessage)
            }

            List(showCaches ? scanner.caches : scanner.topLevel) { entry in
                HStack {
                    VStack(alignment: .leading) {
                        Text(entry.name).font(.headline)
                        Text(entry.path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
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
                .padding(.vertical, 2)
            }

            SpaceSuggestionsSection(analysis: spaceAnalysis, ai: ai, selection: $selection)

            FullScanSection(service: fullScan)

            Text(scanner.statusMessage)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .onAppear {
            if scanner.topLevel.isEmpty && !scanner.isScanning {
                Task { await scanner.scan() }
            }
        }
    }
}
