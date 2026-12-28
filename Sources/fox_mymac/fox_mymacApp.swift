import SwiftUI
import FoxMymacCore

/// Aus Xcode oder per `swift run` gibt es kein App-Paket. Dann ist die App für macOS keine normale
/// App: Das Fenster erscheint, aber Tastatureingaben gehen an das vorherige Programm.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
    }
}

@main
struct FoxMymacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var undo = UndoService()
    @State private var help = HelpNavigator()

    init() { AppLog.shared.start() }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
                .environment(undo)
                .environment(help)
        }
        .commands {
            // Eigener Name: „Bearbeiten“ gibt es in der deutschen App schon als Standardmenü.
            CommandMenu("Papierkorb") {
                Button("Widerrufen: Papierkorb") {
                    undo.undoLast()
                }
                .keyboardShortcut("z")
                .disabled(!undo.canUndo)
            }
            CommandGroup(replacing: .help) {
                HelpMenuButton(navigator: help)
                LogButton()
            }
        }

        Window("fox_mymac-Hilfe", id: HelpNavigator.windowID) {
            HelpView(navigator: help)
                .frame(minWidth: 700, minHeight: 480)
        }
        .defaultSize(width: 820, height: 600)

        Window("fox_mymac-Protokoll", id: LogView.windowID) {
            LogView()
                .frame(minWidth: 640, minHeight: 360)
        }
        .defaultSize(width: 860, height: 520)

        Settings { SettingsView() }
    }
}
