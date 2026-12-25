import SwiftUI
import FoxMymacCore

/// A36: Vorschlagsliste mit optionalem GB-Ziel; jeder Vorschlag hat genau eine Aktion.
struct SpaceSuggestionsSection: View {
    @Bindable var analysis: SpaceAnalysisService
    @Bindable var ai: AIService
    @Binding var selection: SidebarItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Speicher analysieren (A36)").font(.headline)
                TextField("Ziel in GB (optional)", text: $analysis.targetGB)
                    .frame(width: 140)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("Ziel in GB, optional")
                Button(analysis.isAnalyzing ? "Analysiere …" : "Analysieren") {
                    Task { await analysis.analyze() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(analysis.isAnalyzing)
            }
            if analysis.isAnalyzing && analysis.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(0..<3, id: \.self) { _ in
                        Text("Placeholder").redacted(reason: .placeholder)
                    }
                }
            }
            if !analysis.suggestions.isEmpty {
                let list = analysis.targetBytes != nil ? analysis.planned : analysis.suggestions
                if analysis.targetBytes != nil {
                    let sum = list.reduce(0) { $0 + $1.estimatedBytes }
                    Text("Mit diesen \(list.count) Schritten etwa \(ByteCountFormatter.string(fromByteCount: sum, countStyle: .file)) frei.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(list) { s in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.title).font(.body.bold())
                            Text(s.reason).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(ByteCountFormatter.string(fromByteCount: s.estimatedBytes, countStyle: .file))
                            .font(.body.monospacedDigit())
                        Button(s.actionTitle) {
                            if let path = s.finderPath {
                                NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
                            } else if let section = s.targetSection,
                                      let item = SidebarModel.all.first(where: { $0.id == section }) {
                                selection = item
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 3)
                }
            }
            Text(analysis.statusMessage).foregroundStyle(.secondary)
        }
    }
}
