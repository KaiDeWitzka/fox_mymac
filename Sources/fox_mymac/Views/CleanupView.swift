import SwiftUI
import FoxMymacCore

struct CleanupView: View {
    @Bindable var service: CleanupService
    @Environment(UndoService.self) private var undo

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Abfälle aufräumen")
                    .font(.largeTitle.bold())
                Spacer()
                Picker("Kategorie", selection: Binding(
                    get: { service.selectedCategory?.id ?? "" },
                    set: { id in
                        if let category = service.categories.first(where: { $0.id == id }) {
                            service.select(category)
                        }
                    }
                )) {
                    ForEach(service.categories, id: \.id) { category in
                        Text(category.title).tag(category.id)
                    }
                }
                .frame(width: 280)
                Button(service.isScanning ? "Scanne …" : "Erneut scannen") {
                    Task { await service.scan() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(service.isScanning)
            }

            if let note = service.selectedCategory?.note {
                Label {
                    Text(note)
                } icon: {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }

            if service.isScanning {
                ProgressView(service.statusMessage)
            }

            List {
                ForEach(service.entries) { entry in
                    HStack {
                        Toggle("", isOn: Binding(
                            get: { entry.isSelected },
                            set: { service.setSelected(entry.id, $0) }
                        ))
                            .labelsHidden()
                            .accessibilityLabel("\(entry.name) auswählen")
                        VStack(alignment: .leading) {
                            Text(entry.name).font(.headline)
                            Text(entry.path).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(entry.modified == .distantPast ? "" : entry.modified.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption).foregroundStyle(.secondary)
                        Text(entry.sizeText).font(.body.monospacedDigit())
                    }
                    .padding(.vertical, 2)
                }
            }

            HStack {
                Text(service.statusMessage).foregroundStyle(.secondary)
                Spacer()
                Text("Ausgewählt: \(ByteCountFormatter.string(fromByteCount: service.selectedBytes, countStyle: .file))")
                    .foregroundStyle(.secondary)
                Button(role: .destructive) {
                    undo.record(service.deleteSelected())
                } label: {
                    Label("In den Papierkorb", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .disabled(service.entries.filter(\.isSelected).isEmpty)
            }
        }
        .padding(24)
        .onAppear {
            if service.entries.isEmpty && !service.isScanning {
                Task { await service.scan() }
            }
        }
    }
}
