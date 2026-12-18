import SwiftUI

@main
struct TerminalShortcutsApp: App {
    @State private var store = ShortcutStore()

    init() {
        // Needed when launched as a bare binary (e.g. `swift run`), harmless inside the .app bundle.
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        Window("Terminal Shortcuts", id: "main") {
            ContentView()
                .environment(store)
                .frame(minWidth: 820, minHeight: 520)
                .onAppear { NSApp.activate(ignoringOtherApps: true) }
        }
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Shortcut") { store.add() }
                    .keyboardShortcut("n")
                Button("Duplicate Shortcut") {
                    if let id = store.selection { store.duplicate(id) }
                }
                .keyboardShortcut("d")
                .disabled(store.selection == nil)
            }
        }
    }
}
