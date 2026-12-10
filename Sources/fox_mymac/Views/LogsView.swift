import SwiftUI

struct LogsView: View {
    @Bindable var cleaner: LogCleaner

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Log-Dateien älter als \(cleaner.minAgeDays) Tage")
                    .font(.largeTitle.bold())
                Spacer()
                Stepper("\(cleaner.minAgeDays) Tage", value: $cleaner.minAgeDays, in: 1...365)
                Button(cleaner.isScanning ? "Suche …" : "Erneut suchen") {
                    Task { await cleaner.scan() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(cleaner.isScanning)
            }

            if cleaner.isScanning {
                ProgressView(cleaner.statusMessage)
            }

            List {
                ForEach($cleaner.entries) { $entry in
                    HStack {
                        Toggle("", isOn: $entry.isSelected)
                            .labelsHidden()
                        VStack(alignment: .leading) {
                            Text(entry.name).font(.headline)
                            Text(entry.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(entry.modified.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(entry.sizeText).font(.body.monospacedDigit())
                    }
                    .padding(.vertical, 2)
                }
            }

            HStack {
                Text(cleaner.statusMessage)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Ausgewählt: \(ByteCountFormatter.string(fromByteCount: cleaner.selectedBytes, countStyle: .file))")
                    .foregroundStyle(.secondary)
                Button(role: .destructive) {
                    _ = try? cleaner.deleteSelected()
                } label: {
                    Label("Ausgewählte löschen", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .disabled(cleaner.selectedBytes == 0)
            }
        }
        .padding(24)
        .onAppear {
            if cleaner.entries.isEmpty && !cleaner.isScanning {
                Task { await cleaner.scan() }
            }
        }
    }
}
