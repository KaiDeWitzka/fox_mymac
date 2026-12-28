import SwiftUI
import FoxMymacCore

/// A37: Komplett-Scan des Macs – nur messen, Admin nur für du, nie löschen.
struct FullScanSection: View {
    @Bindable var service: FullScanService
    @Environment(\.colorScheme) private var scheme
    @State private var showConfirm = false

    var body: some View {
        StorageCard(title: "Ganzer Mac", text: "Misst alles, auch außerhalb deines Benutzerordners. macOS fragt einmal nach dem Admin-Passwort, gelöscht wird nichts.") {
            if !service.fdaGranted {
                Label("Festplattenvollzugriff fehlt – Scan läuft sonst unvollständig (geschützte Ordner fehlen).",
                      systemImage: "exclamationmark.triangle")
                    .foregroundStyle(FoxTheme.warn(scheme))
                Link("Datenschutz & Sicherheit öffnen", destination: URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!)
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

            if service.includeExternals && service.availableVolumes.isEmpty {
                Text("Kein externes Laufwerk verbunden.").foregroundStyle(.secondary)
            } else if service.includeExternals {
                ForEach(service.availableVolumes, id: \.self) { volume in
                    Toggle(URL(fileURLWithPath: volume).lastPathComponent, isOn: Binding(
                        get: { service.selectedVolumes.contains(volume) },
                        set: { service.select(volume, $0) }
                    ))
                    if service.deniedVolumes.contains(volume) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("macOS verweigert den Zugriff auf dieses Laufwerk.", systemImage: "exclamationmark.triangle")
                                .foregroundStyle(FoxTheme.warn(scheme))
                            Text("Gib fox_mymac Festplattenvollzugriff und starte die App neu. Steht sie dort schon, entferne sie mit „–“ und füge sie neu hinzu.")
                                .foregroundStyle(.secondary)
                            Link("Datenschutz & Sicherheit öffnen", destination: URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!)
                        }
                        .padding(.leading, 20)
                    }
                }
            }

            if !service.statusMessage.isEmpty {
                HStack {
                    if service.isScanning { ProgressView().controlSize(.small) }
                    Text(service.statusMessage).foregroundStyle(.secondary)
                    if service.hasFailed { LogButton() }
                }
            }

            ForEach(service.results) { result in
                Divider()
                HStack {
                    Label(result.name, systemImage: result.isInternal ? "internaldrive" : "externaldrive")
                        .font(.headline)
                    Spacer()
                    Text("belegt: \(ByteSize.text(result.tree.kb * 1024))").font(.headline)
                }
                LazyVStack(alignment: .leading, spacing: 0) {
                    FolderRows(nodes: result.tree.children, total: result.tree.kb * 1024)
                }
            }
        }
        .onAppear {
            service.checkFDA()
            service.loadVolumes()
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
