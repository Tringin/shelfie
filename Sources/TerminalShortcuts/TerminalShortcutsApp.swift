import SwiftUI

@main
struct TerminalShortcutsApp: App {
    @State private var store = ShortcutStore()
    @AppStorage(Prefs.showInMenuBar) private var showInMenuBar = false

    init() {
        // Needed when launched as a bare binary (swift run). Inside the .app bundle it's harmless.
        Prefs.applyDockPolicy()
    }

    var body: some Scene {
        Window("Terminal Shortcuts", id: "main") {
            ContentView()
                .environment(store)
                .frame(minWidth: 900, minHeight: 560)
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
                .disabled(store.selection == nil || store.section != .mine)
            }
            CommandGroup(replacing: .importExport) {
                Button("Import Shortcuts…") { importShortcuts(store) }
                    .keyboardShortcut("i", modifiers: [.command, .shift])
                Button("Export Shortcuts…") { exportShortcuts(store) }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandMenu("Go") {
                ForEach(Array(AppSection.allCases.enumerated()), id: \.element) { index, section in
                    Button(section.title) { store.section = section }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
                }
            }
        }

        Settings {
            SettingsView()
                .environment(store)
        }

        MenuBarExtra("Terminal Shortcuts", systemImage: "terminal", isInserted: $showInMenuBar) {
            MenuBarContent()
                .environment(store)
        }
    }
}

struct MenuBarContent: View {
    @Environment(ShortcutStore.self) private var store
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let enabled = store.shortcuts.filter(\.isEnabled)
        if enabled.isEmpty {
            Text("No shortcuts yet")
        } else {
            Section("Click to copy") {
                ForEach(enabled) { s in
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(s.name, forType: .string)
                    } label: {
                        Text("\(s.name)   \(Text(s.note.isEmpty ? s.subtitle : s.note).foregroundStyle(.secondary))")
                    }
                }
            }
        }
        Divider()
        Button("Open Terminal Shortcuts…") { show() }
            .keyboardShortcut("o")
        Button("New Shortcut…") {
            show()
            store.add()
        }
        SettingsLink { Text("Settings…") }
            .keyboardShortcut(",")
        Divider()
        Button("Quit") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func show() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
