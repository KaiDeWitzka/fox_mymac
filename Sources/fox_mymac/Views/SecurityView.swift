import SwiftUI
import FoxMymacCore

struct SecurityView: View {
    @Bindable var service: SecurityOverviewService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Sicherheitsübersicht")
                    .font(.largeTitle.bold())

                VStack(alignment: .leading, spacing: 8) {
                    Text("Schutzfunktionen (C21)").font(.headline)
                    ForEach(service.items) { item in
                        HStack(alignment: .top, spacing: 12) {
                            Circle()
                                .fill(levelColor(item.level))
                                .frame(width: 10, height: 10)
                                .padding(.top, 6)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.body.bold())
                                Text(item.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Spacer()
                            if let url = item.settingsURL, let link = URL(string: url) {
                                Link("Einstellungen", destination: link).font(.caption)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Group {
                    Text("Konfigurationsprofile & MDM (C22)").font(.headline)
                    if service.profiles.isEmpty {
                        Text("Keine Konfigurationsprofile installiert.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(service.profiles, id: \.self) { Text("• \($0)").font(.caption) }
                    }
                    if !service.enrollmentStatus.isEmpty {
                        Text(service.enrollmentStatus).font(.caption).foregroundStyle(.secondary)
                    }
                }

                Group {
                    Text("Systemerweiterungen (C23)").font(.headline)
                    if service.extensions.isEmpty {
                        Text("Keine Systemerweiterungen aktiv.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(service.extensions, id: \.self) { Text("• \($0)").font(.caption) }
                    }
                }

                Group {
                    Text("XProtect (C24)").font(.headline)
                    Text(service.xprotectUpdate.isEmpty ? "Kein XProtect-Update gefunden." : "Letzter XProtect-Stand: \(service.xprotectUpdate)")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Group {
                    Text("Launch Agents & Daemons (B6, nur lesend)").font(.headline)
                    if service.launchAgents.isEmpty {
                        Text("Keine Agents gefunden.").font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(service.launchAgents) { agent in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(agent.label)  ·  \(agent.location)").font(.body)
                            Text(agent.path).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .padding(.vertical, 2)
                    }
                }

                HStack {
                    Button("Aktualisieren") {
                        Task { await service.load() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(service.isLoading)
                    if service.isLoading { ProgressView() }
                }

                Text(service.statusMessage).foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            if service.items.isEmpty && !service.isLoading {
                Task { await service.load() }
            }
        }
    }

    private func levelColor(_ level: SecurityLevel) -> Color {
        switch level {
        case .ok: .green
        case .warn: .yellow
        case .off: .red
        case .info: .gray
        }
    }
}
