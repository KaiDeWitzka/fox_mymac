import SwiftUI

@main
struct FoxMymacApp: App {
    @State private var undo = UndoService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
                .environment(undo)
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
}
