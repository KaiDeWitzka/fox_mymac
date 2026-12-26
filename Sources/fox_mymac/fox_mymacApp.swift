import SwiftUI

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

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
                .environment(undo)
        }
        .commands {
            CommandMenu("Bearbeiten") {
                Button("Widerrufen: Papierkorb") {
                    undo.undoLast()
                }
                .keyboardShortcut("z")
                .disabled(!undo.canUndo)
            }
        }
    }
}
