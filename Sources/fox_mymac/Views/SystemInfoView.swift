import SwiftUI

struct SystemInfoView: View {
    @Bindable var service: SystemInfoService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Systeminfo")
                    .font(.largeTitle.bold())

                Grid(alignment: .leading, horizontalSpacing: 32, verticalSpacing: 12) {
                    GridRow {
                        Text("Modell").foregroundStyle(.secondary)
                        Text("\(service.info.modelName.isEmpty ? "–" : service.info.modelName) (\(service.info.modelIdentifier))")
                    }
                    GridRow {
                        Text("Chip").foregroundStyle(.secondary)
                        Text(service.info.chip)
                    }
                    GridRow {
                        Text("Prozessor").foregroundStyle(.secondary)
                        Text("\(service.info.cpuBrand) – \(service.info.cpuCoresText)")
                    }
                    GridRow {
                        Text("Arbeitsspeicher").foregroundStyle(.secondary)
                        Text(service.info.ramText)
                    }
                    GridRow {
                        Text("Grafik").foregroundStyle(.secondary)
                        Text(service.info.gpu.isEmpty ? service.info.chip : service.info.gpu)
                    }
                    GridRow {
                        Text("Seriennummer").foregroundStyle(.secondary)
                        Text(service.info.serial.isEmpty ? "–" : service.info.serial)
                    }
                    GridRow {
                        Text("macOS").foregroundStyle(.secondary)
                        Text(service.info.osVersion)
                    }
                    GridRow {
                        Text("Volume").foregroundStyle(.secondary)
                        Text("\(service.info.volumeFreeText) frei von \(service.info.volumeTotalText)")
                    }
                }
                .font(.body)
                .textSelection(.enabled)

                HStack {
                    Button("Erneut laden") {
                        Task { await service.load() }
                    }
                    .buttonStyle(.borderedProminent)
                    Link("Garantie-Status bei Apple prüfen", destination: URL(string: "https://checkcoverage.apple.com")!)
                        .buttonStyle(.bordered)
                }

                Text(service.statusMessage)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            Task { await service.load() }
        }
    }
}
