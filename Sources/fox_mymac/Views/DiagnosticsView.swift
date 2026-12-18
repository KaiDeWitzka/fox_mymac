import SwiftUI
import FoxMymacCore

struct DiagnosticsView: View {
    @Bindable var service: DiagnosticsService
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    Text("Diagnose")
                        .font(.largeTitle.bold())
                    Spacer()
                    Button("Aktualisieren") {
                        Task { await service.load() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(service.isLoading)
                }

                if service.isLoading && service.smartStatus.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(0..<4, id: \.self) { _ in
                            Text("Placeholder").redacted(reason: .placeholder)
                        }
                    }
                }

                Group {
                    Text("Festplattengesundheit (D25)").font(.headline)
                    LabeledContent("SMART-Status", value: service.smartStatus.isEmpty ? "unbekannt" : service.smartStatus)
                    if let ok = service.volumeCheckOK {
                        Label(ok ? "Startvolume geprüft: OK" : "Startvolume: Auffälligkeiten – Reparieren nur aus der Wiederherstellung",
                              systemImage: ok ? "checkmark.circle" : "exclamationmark.triangle")
                            .foregroundStyle(ok ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                    }
                }

                Group {
                    Text("Abstürze (D26)").font(.headline)
                    if service.crashSummary.isEmpty {
                        Text("Keine Absturzberichte gefunden.").foregroundStyle(.secondary)
                    } else {
                        ForEach(service.crashSummary, id: \.app) { entry in
                            LabeledContent(entry.app, value: "\(entry.count)×, zuletzt \(entry.latest.isEmpty ? "–" : entry.latest)")
                        }
                    }
                }

                Group {
                    Text("Backup (D27)").font(.headline)
                    LabeledContent("Letztes Backup", value: service.latestBackup)
                }

                if service.hasBattery {
                    Group {
                        Text("Akku (D29)").font(.headline)
                        if let battery = service.battery {
                            LabeledContent("Ladezyklen", value: "\(battery.cycles)")
                            LabeledContent("Zustand", value: battery.health)
                            LabeledContent("Kapazität", value: "\(battery.conditionPercent) %")
                        }
                    }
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
            if service.smartStatus.isEmpty && !service.isLoading {
                Task { await service.load() }
            }
        }
    }
}
