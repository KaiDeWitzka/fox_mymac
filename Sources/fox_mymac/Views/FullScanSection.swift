import SwiftUI
import FoxMymacCore

/// A37: Komplett-Scan des Macs – nur messen, Admin nur für du, nie löschen.
struct FullScanSection: View {
    @Bindable var service: FullScanService
    @Environment(\.colorScheme) private var scheme
    @State private var showConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ganzen Mac scannen (A37)").font(.headline)
            Text("Misst das gesamte Datenvolume (auch außerhalb deines Benutzerordners). Dafür wird ein Admin-Passwort abgefragt; gelöscht wird nichts – außer dem Papierkorb über den Finder.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !service.fdaGranted && service.statusMessage.contains("fertig") == false {
                Label("Festplattenvollzugriff fehlt – Scan läuft sonst unvollständig (geschützte Ordner fehlen).",
                      systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(FoxTheme.warn(scheme))
                Link("Datenschutz & Sicherheit öffnen", destination: URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!)
                    .font(.caption)
            }

            HStack(spacing: 12) {
                Button(service.isScanning ? "Scanne …" : "Ganzen Mac scannen …") {
                    service.checkFDA()
                    service.loadVolumes()
                    showConfirm = true
                }
                .buttonStyle(.borderedProminent)
                .disabled(service.isScanning)
                if service.isScanning {
                    Button("Abbrechen") { service.cancel() }.buttonStyle(.bordered)
                }
                Toggle("Auch externe Laufwerke scannen", isOn: $service.includeExternals)
                    .disabled(service.isScanning)
            }

            if service.includeExternals && !service.availableVolumes.isEmpty {
                ForEach(service.availableVolumes, id: \.self) { volume in
                    Toggle(URL(fileURLWithPath: volume).lastPathComponent, isOn: Binding(
                        get: { service.selectedVolumes.contains(volume) },
                        set: { if $0 { service.selectedVolumes.insert(volume) } else { service.selectedVolumes.remove(volume) } }
                    ))
                }
            }

            if let tree = service.tree {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        DuTreeView(node: tree, depth: 0)
                    }
                }
                .frame(maxHeight: 320)
            }
            ForEach(service.volumeResults, id: \.name) { result in
                if let t = result.tree {
                    Text(result.name).font(.subheadline.bold())
                    DuTreeView(node: t, depth: 0)
                }
            }

            Text(service.statusMessage).foregroundStyle(.secondary)
        }
        .confirmationDialog("Ganzen Mac scannen?", isPresented: $showConfirm, titleVisibility: .visible) {
            Button("Jetzt scannen (Admin-Passwort erforderlich)", role: .destructive) {
                Task { await service.startScan() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Es wird nur gemessen (du -x), nichts gelöscht oder verschoben. Andere Benutzerkonten erscheinen nur als Summe.")
        }
    }
}

private struct DuTreeView: View {
    let node: DuTreeNode
    let depth: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(String(repeating: "  ", count: depth) + node.name)
                    .lineLimit(1)
                Spacer()
                Text(ByteCountFormatter.string(fromByteCount: node.kb * 1024, countStyle: .file))
                    .font(.caption.monospacedDigit())
            }
            ForEach(node.children.sorted { $0.kb > $1.kb }, id: \.path) { child in
                DuTreeView(node: child, depth: depth + 1)
            }
        }
    }
}
