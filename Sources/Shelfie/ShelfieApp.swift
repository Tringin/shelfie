import SwiftUI

@main
struct ShelfieApp: App {
    @State private var store = ShortcutStore.shared
    @AppStorage(Prefs.showInMenuBar) private var showInMenuBar = false

    init() {
        // Needed when launched as a bare binary (swift run). Inside the .app bundle it's harmless.
        Prefs.applyDockPolicy()
    }

    var body: some Scene {
        Window("Shelfie", id: "main") {
            ContentView()
                .environment(store)
                .frame(minWidth: 900, minHeight: 560)
                .onAppear {
                    NSApp.activate(ignoringOtherApps: true)
                    UpdateChecker.shared.checkIfDue()
                }
        }
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { UpdateChecker.shared.checkNow() }
            }
            CommandGroup(replacing: .newItem) {
                Button("New Shortcut…") { store.startCreating() }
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

        MenuBarExtra("Shelfie", systemImage: "terminal", isInserted: $showInMenuBar) {
            MenuBarContent()
                .environment(store)
        }
    }
}

struct MenuBarContent: View {
    @Environment(ShortcutStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Prefs.menuClickRuns) private var clickRuns = true

    var body: some View {
        let enabled = store.shortcuts.filter(\.isEnabled)
        if enabled.isEmpty {
            Text("No shortcuts yet")
        } else {
            Text(clickRuns ? "Click to run" : "Click to copy")
            ForEach(enabled.filter { $0.group.isEmpty }) { item($0) }
            ForEach(store.groups, id: \.self) { group in
                let items = enabled.filter { $0.group == group }
                if !items.isEmpty {
                    Menu(group) {
                        ForEach(items) { item($0) }
                    }
                }
            }
        }
        Divider()
        Button("Open Shelfie…") { show() }
            .keyboardShortcut("o")
        Button("New Shortcut…") {
            show()
            store.startCreating()
        }
        SettingsLink { Text("Settings…") }
            .keyboardShortcut(",")
        Divider()
        Button("Quit") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func item(_ s: Shortcut) -> some View {
        Button {
            if clickRuns {
                Runner.run(s, store: store)
            } else {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(s.name, forType: .string)
            }
        } label: {
            Label {
                Text("\(s.name)   \(Text(s.note.isEmpty ? s.subtitle : s.note).foregroundStyle(.secondary))")
            } icon: {
                Image(systemName: s.kind.symbol)
            }
        }
    }

    private func show() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}
