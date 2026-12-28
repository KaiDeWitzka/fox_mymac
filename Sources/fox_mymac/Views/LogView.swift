import SwiftUI
import FoxMymacCore

/// Protokoll, als Bereich in der Seitenleiste und als eigenes Fenster (Hilfe-Menü): zeigt die lokale Protokolldatei. Verschickt wird nichts.
struct LogView: View {
    static let windowID = "log"
    private static let visibleLimit = 500

    /// In der Seitenleiste mit Überschrift; das eigene Fenster hat schon einen Titel.
    var showsTitle = false

    @Environment(\.colorScheme) private var scheme
    @State private var entries: [LogEntry] = []
    @State private var onlyProblems = false
    @State private var confirmDelete = false

    private var visible: [LogEntry] {
        Array(entries.filter { !onlyProblems || $0.level.needsAttention }.prefix(Self.visibleLimit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsTitle {
                Text("Protokoll").font(.largeTitle.bold())
            }
            // Keine feste Höhe: Sie würde das Fenster-Layout sprengen (siehe LogViewLayoutTests).
            Text("Zeigt, was fox_mymac geprüft und geändert hat. Das Protokoll bleibt auf diesem Mac, Namen und Kennungen sind durch „…“ ersetzt.")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack {
                Toggle("Nur Fehler und Hinweise", isOn: $onlyProblems)
                Spacer()
                Button("Aktualisieren") { reload() }
                Button("Kopieren") { copy() }
                    .disabled(entries.isEmpty)
                Button("Im Finder zeigen") { showInFinder() }
                    .disabled(entries.isEmpty)
                Button("Löschen …", role: .destructive) { confirmDelete = true }
                    .disabled(entries.isEmpty)
            }

            List(Array(visible.enumerated()), id: \.offset) { _, entry in
                row(entry)
            }
            .overlay {
                if visible.isEmpty {
                    ContentUnavailableView("Keine Einträge", systemImage: "doc.text")
                }
            }
        }
        .padding(20)
        .onAppear(perform: reload)
        .confirmationDialog("Protokoll löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                AppLog.shared.delete()
                reload()
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die Einträge lassen sich nicht wiederherstellen.")
        }
    }

    private func row(_ entry: LogEntry) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol(entry.level))
                .foregroundStyle(entry.level == .failure ? FoxTheme.warn(scheme) : .secondary)
                .frame(width: 18)
                .accessibilityLabel(title(entry.level))
            Text(entry.date.formatted(date: .numeric, time: .standard))
                .foregroundStyle(.secondary)
            Text(entry.message).textSelection(.enabled)
        }
        .font(.callout.monospaced())
        .accessibilityElement(children: .combine)
    }

    private func symbol(_ level: LogLevel) -> String {
        switch level {
        case .start: "power"
        case .ok: "checkmark.circle"
        case .note: "info.circle"
        case .action: "trash"
        case .failure: "exclamationmark.triangle"
        }
    }

    private func title(_ level: LogLevel) -> String {
        switch level {
        case .start: String(localized: "Start")
        case .ok: String(localized: "in Ordnung")
        case .note: String(localized: "Hinweis")
        case .action: String(localized: "Änderung")
        case .failure: String(localized: "Fehler")
        }
    }

    private func reload() { entries = AppLog.shared.entries() }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(AppLog.shared.text(), forType: .string)
    }

    private func showInFinder() {
        if let url = AppLog.shared.url { NSWorkspace.shared.activateFileViewerSelecting([url]) }
    }
}

/// Führt nach einem Fehler direkt zum Protokoll.
struct LogButton: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Protokoll öffnen") { openWindow(id: LogView.windowID) }
    }
}
