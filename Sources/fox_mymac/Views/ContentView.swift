import SwiftUI

enum Section: String, CaseIterable, Identifiable {
    case dashboard = "Übersicht"
    case storage = "Speicher"
    case cleanup = "Abfälle"
    case downloads = "Downloads"
    case logs = "Log-Dateien"
    case loginItems = "Login-Items"
    case security = "Sicherheit"
    case maintenance = "Ruhezustand & Wartung"
    case system = "Systeminfo"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .dashboard: "square.grid.2x2"
        case .storage: "externaldrive"
        case .cleanup: "trash.slash"
        case .downloads: "square.and.arrow.down"
        case .logs: "doc.text"
        case .loginItems: "person.badge.key"
        case .security: "checkmark.shield"
        case .maintenance: "moon.zzz"
        case .system: "cpu"
        }
    }
}

struct ContentView: View {
    @Environment(UndoService.self) private var undo
    @State private var selection: Section = .dashboard
    @State private var scanner = DiskScanner()
    @State private var cleanup = CleanupService()
    @State private var downloadsCleaner = DownloadsCleaner()
    @State private var logCleaner = LogCleaner()
    @State private var loginItems = LoginItemsService()
    @State private var security = SecurityOverviewService()
    @State private var sleep = SleepService()
    @State private var maintenance = MaintenanceService()
    @State private var systemInfo = SystemInfoService()

    var body: some View {
        NavigationSplitView {
            List {
                ForEach(Section.allCases) { section in
                    Button {
                        selection = section
                    } label: {
                        Label(section.rawValue, systemImage: section.systemImage)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                            .padding(.horizontal, 6)
                            .background(selection == section ? Color.accentColor.opacity(0.25) : Color.clear)
                            .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            switch selection {
            case .dashboard:
                DashboardView(systemInfo: systemInfo)
            case .storage:
                StorageView(scanner: scanner)
            case .cleanup:
                CleanupView(service: cleanup)
            case .downloads:
                DownloadsView(cleaner: downloadsCleaner)
            case .logs:
                LogsView(cleaner: logCleaner)
            case .loginItems:
                LoginItemsView(service: loginItems)
            case .security:
                SecurityView(service: security)
            case .maintenance:
                MaintenanceView(sleep: sleep, maintenance: maintenance)
            case .system:
                SystemInfoView(service: systemInfo)
            }
        }
        .overlay(alignment: .bottom) {
            if let banner = undo.banner {
                HStack(spacing: 12) {
                    Text(banner).lineLimit(2)
                    if undo.canUndo {
                        Button("Rückgängig") {
                            undo.undoLast()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    Button {
                        undo.dismissBanner()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hinweis schließen")
                }
                .padding(12)
                .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 10))
                .padding(.bottom, 16)
            }
        }
    }
}
