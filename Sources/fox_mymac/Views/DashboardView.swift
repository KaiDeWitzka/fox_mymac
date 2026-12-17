import SwiftUI

struct DashboardView: View {
    @Bindable var systemInfo: SystemInfoService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Übersicht")
                    .font(.largeTitle.bold())

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                    InfoCard(title: "Freier Speicher", value: systemInfo.info.volumeFreeText, detail: "von \(systemInfo.info.volumeTotalText) gesamt", systemImage: "externaldrive")
                    InfoCard(title: "Arbeitsspeicher", value: systemInfo.info.ramText, detail: "\(systemInfo.info.cpuCores) CPU-Kerne", systemImage: "memorychip")
                    InfoCard(title: "Prozessor", value: systemInfo.info.cpuBrand, detail: systemInfo.info.chip, systemImage: "cpu")
                    InfoCard(title: "Grafik", value: systemInfo.info.gpu, detail: systemInfo.info.modelIdentifier, systemImage: "display")
                    InfoCard(title: "Seriennummer", value: systemInfo.info.serial.isEmpty ? "–" : systemInfo.info.serial, detail: "macOS \(systemInfo.info.osVersion)", systemImage: "number")
                    InfoCard(title: "Betriebssystem", value: "macOS \(systemInfo.info.osVersion)", detail: systemInfo.info.pendingUpdates.isEmpty ? "keine Updates geprüft" : "\(systemInfo.info.pendingUpdates.count) Update(s) verfügbar", systemImage: "apple.logo")
                }

                HStack {
                    Button("Systeminfos aktualisieren") {
                        Task { await systemInfo.load() }
                    }
                    Button(systemInfo.isCheckingUpdates ? "Suche Updates …" : "Nach Updates suchen") {
                        Task { await systemInfo.checkUpdates() }
                    }
                    .disabled(systemInfo.isCheckingUpdates)
                }
                .buttonStyle(.borderedProminent)

                if !systemInfo.info.pendingUpdates.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Verfügbare Updates:").font(.headline)
                        ForEach(systemInfo.info.pendingUpdates, id: \.self) { update in
                            Text("• \(update)").font(.caption)
                        }
                    }
                }

                Text(systemInfo.statusMessage)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            Task { await systemInfo.load() }
        }
    }
}

private struct InfoCard: View {
    let title: String
    let value: String
    let detail: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(value.isEmpty ? "–" : value)
                .font(.title2.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
