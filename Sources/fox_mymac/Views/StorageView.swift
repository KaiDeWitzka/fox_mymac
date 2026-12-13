import SwiftUI

struct StorageView: View {
    @Bindable var scanner: DiskScanner
    @State private var showCaches = false
    @State private var pendingDeletion: StorageEntry?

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
                            pendingDeletion = entry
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

            Text(scanner.statusMessage)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .confirmationDialog(
            "„\(pendingDeletion?.name ?? "")“ in den Papierkorb legen?",
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            presenting: pendingDeletion
        ) { entry in
            Button("In den Papierkorb legen (\(entry.sizeText))", role: .destructive) {
                scanner.deleteCache(entry)
                pendingDeletion = nil
            }
            Button("Abbrechen", role: .cancel) {
                pendingDeletion = nil
            }
        } message: { entry in
            Text("\(entry.path) wird in den Papierkorb verschoben. Die App legt ihren Cache bei Bedarf neu an.")
        }
        .onAppear {
            if scanner.topLevel.isEmpty && !scanner.isScanning {
                Task { await scanner.scan() }
            }
        }
    }
}
