import SwiftUI
import FoxMymacCore

struct ContentView: View {
    @Environment(UndoService.self) private var undo
    @Environment(\.colorScheme) private var scheme
    @State private var selection: SidebarItem = SidebarModel.overview
    @State private var scanner = DiskScanner()
    @State private var cleanup = CleanupService()
    @State private var downloadsCleaner = DownloadsCleaner()
    @State private var logCleaner = LogCleaner()
    @State private var loginItems = LoginItemsService()
    @State private var security = SecurityOverviewService()
    @State private var permissions = PermissionService()
    @State private var suspicion = SuspicionService()
    @State private var sleep = SleepService()
    @State private var maintenance = MaintenanceService()
    @State private var diagnostics = DiagnosticsService()
    @State private var resources = ResourceService()
    @State private var snapshots = SnapshotService()
    @State private var spaceAnalysis = SpaceAnalysisService()
    @State private var fullScan = FullScanService()
    @State private var ai = AIService()
    @State private var systemInfo = SystemInfoService()

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Label(SidebarModel.overview.title, systemImage: SidebarModel.overview.systemImage)
                    .tag(SidebarModel.overview)

                ForEach(SidebarGroup.allCases, id: \.self) { group in
                    Section(group.title) {
                        ForEach(SidebarModel.items(in: group)) { item in
                            Label(item.title, systemImage: item.systemImage)
                                .tag(item)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
            .safeAreaInset(edge: .bottom) {
                Label("fox_mymac · nur lokal", systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
            }
        } detail: {
            switch selection.id {
            case "dashboard":
                DashboardView(systemInfo: systemInfo, security: security, cleanup: cleanup, downloads: downloadsCleaner, logs: logCleaner, sleep: sleep, diagnostics: diagnostics, spaceAnalysis: spaceAnalysis, ai: ai, suspicion: suspicion, selection: $selection)
            case "storage":
                StorageView(scanner: scanner, spaceAnalysis: spaceAnalysis, fullScan: fullScan, ai: ai, selection: $selection)
            case "cleanup":
                CleanupView(service: cleanup)
            case "downloads":
                DownloadsView(cleaner: downloadsCleaner)
            case "logs":
                LogsView(cleaner: logCleaner)
            case "loginItems":
                LoginItemsView(service: loginItems)
            case "security":
                SecurityView(service: security, permissions: permissions, suspicion: suspicion)
            case "maintenance":
                MaintenanceView(sleep: sleep, maintenance: maintenance)
            case "diagnostics":
                DiagnosticsView(service: diagnostics, resources: resources, snapshots: snapshots)
            case "log":
                LogView(showsTitle: true)
            default:
                SystemInfoView(service: systemInfo)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HelpButton(topicID: selection.id)
            }
        }
        .tint(FoxTheme.accentFill(scheme))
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
