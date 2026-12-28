import SwiftUI
import FoxMymacCore

/// Rahmen für einen Abschnitt im Bereich „Speicher“: Überschrift, ein Satz dazu, Inhalt.
struct StorageCard<Content: View>: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                Text(text).font(.callout).foregroundStyle(.secondary)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Eine Zeile „Name – Balken – Größe“. Alle Listen im Bereich „Speicher“ benutzen sie, damit Schrift
/// und Spalten überall gleich sind. Der Balken zeigt den Anteil an `total`.
struct SizeRow: View {
    let name: String
    var detail: String?
    let bytes: Int64
    let total: Int64
    @Environment(\.colorScheme) private var scheme

    private var share: Double { total > 0 ? min(1, max(0, Double(bytes) / Double(total))) : 0 }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(name).lineLimit(1).truncationMode(.middle)
                if let detail {
                    Text(detail).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 12)
            Capsule().fill(.quaternary)
                .frame(width: 90, height: 6)
                .overlay(alignment: .leading) {
                    Capsule().fill(FoxTheme.accentFill(scheme)).frame(width: 90 * share)
                }
                .accessibilityHidden(true)
            Text(ByteSize.text(bytes))
                .monospacedDigit()
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// Ordner aus dem Komplett-Scan, zugeklappt; die größten zuerst.
struct FolderRows: View {
    private static let limit = 30
    let nodes: [DuTreeNode]
    let total: Int64

    var body: some View {
        let sorted = nodes.sorted { $0.kb > $1.kb }
        ForEach(sorted.prefix(Self.limit), id: \.path) { node in
            FolderRow(node: node, total: total)
        }
        if sorted.count > Self.limit {
            Text("… und \(sorted.count - Self.limit) weitere").foregroundStyle(.secondary)
        }
    }
}

/// Eigene Zeile statt `DisclosureGroup`: Die rückt Zeilen mit und ohne Inhalt verschieden ein, dann
/// stehen Balken und Größen nicht untereinander.
private struct FolderRow: View {
    let node: DuTreeNode
    let total: Int64
    @State private var isOpen = false

    var body: some View {
        if node.children.isEmpty {
            line
        } else {
            Button { isOpen.toggle() } label: { line.contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .accessibilityValue(isOpen ? Text("aufgeklappt") : Text("zugeklappt"))
            if isOpen {
                VStack(alignment: .leading, spacing: 0) {
                    FolderRows(nodes: node.children, total: node.kb * 1024)
                }
                .padding(.leading, 16)
            }
        }
    }

    private var line: some View {
        HStack(spacing: 4) {
            Image(systemName: isOpen ? "chevron.down" : "chevron.right")
                .foregroundStyle(.secondary)
                .frame(width: 14)
                .opacity(node.children.isEmpty ? 0 : 1)
                .accessibilityHidden(true)
            SizeRow(name: node.name, detail: FolderHint.text(for: node.path, ownHome: NSHomeDirectory()),
                    bytes: node.kb * 1024, total: total)
        }
        .help(node.path)
    }
}
