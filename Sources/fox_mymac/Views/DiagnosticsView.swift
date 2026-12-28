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
                        Task { await service.start() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(service.isLoading)
                }

                if service.waitsForDrive, case .notConnected(let drive, _) = service.backup {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Backup-Laufwerk „\(drive)“ ist nicht verbunden", systemImage: "externaldrive.badge.questionmark")
                            .font(.headline)
                        Text("Schließ es an, damit die Diagnose auch das Backup prüfen kann. Alles andere geht ohne.")
                            .foregroundStyle(.secondary)
                        HStack {
                            Button("Erneut suchen") { Task { await service.retryDrive() } }
                            Button("Ohne Laufwerk prüfen") { Task { await service.load() } }
                        }
                    }
                }

                if service.isLoading && service.smartStatus.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(0..<4, id: \.self) { _ in
                            Text(verbatim: "Platzhalter").redacted(reason: .placeholder)
                        }
                    }
                }

                Group {
                    Text("Festplattengesundheit").font(.headline)
                    LabeledContent("SMART-Status", value: service.smartStatus.isEmpty ? String(localized: "unbekannt") : service.smartStatus)
                    if let ok = service.volumeCheckOK {
                        Label(ok ? "Startvolume geprüft: OK" : "Startvolume: Auffälligkeiten – Reparieren nur aus der Wiederherstellung",
                              systemImage: ok ? "checkmark.circle" : "exclamationmark.triangle")
                            .foregroundStyle(ok ? FoxTheme.ok(scheme) : FoxTheme.warn(scheme))
                    }
                }

                Group {
                    Text("Abstürze").font(.headline)
                    if service.crashSummary.isEmpty {
                        Text("Keine Absturzberichte gefunden.").foregroundStyle(.secondary)
                    } else {
                        ForEach(service.crashSummary, id: \.app) { entry in
                            LabeledContent(entry.app, value: String(localized: "\(entry.count)×, zuletzt \(entry.latest.isEmpty ? "–" : entry.latest)"))
                        }
                    }
                }

                Group {
                    Text("Letzte Backups").font(.headline)
                    LabeledContent("Time Machine (dieser Mac)", value: service.backup?.text ?? String(localized: "noch nicht geprüft"))
                    if case .found(let list) = service.deviceBackups, !list.isEmpty {
                        ForEach(list) { device in
                            LabeledContent("\(device.name) (\(device.kind), Finder)", value: device.dateText)
                        }
                    } else {
                        LabeledContent("iPhone und iPad (Finder)", value: service.deviceBackups?.text ?? String(localized: "noch nicht geprüft"))
                    }
                    if service.backup == .needsAccess || service.deviceBackups == .needsAccess {
                        Link("Datenschutz & Sicherheit öffnen", destination: URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles")!)
                    }
                }

                if service.hasBattery {
                    Group {
                        Text("Akku").font(.headline)
                        if let battery = service.battery {
                            LabeledContent("Ladezyklen", value: "\(battery.cycles)")
                            LabeledContent("Zustand", value: battery.health)
                            if let percent = battery.conditionPercent {
                                LabeledContent("Kapazität", value: "\(percent) %")
                            }
                        }
                    }
                }

                HStack {
                    if service.isLoading { ProgressView() }
                    Text(service.statusMessage).foregroundStyle(.secondary)
                    if service.volumeCheckOK == false { LogButton() }
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            if service.smartStatus.isEmpty && !service.isLoading && !service.waitsForDrive {
                Task { await service.start() }
            }
        }
    }
}
