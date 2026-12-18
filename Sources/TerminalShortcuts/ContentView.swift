import SwiftUI

struct ContentView: View {
    @Environment(ShortcutStore.self) private var store
    @State private var search = ""
    @State private var showScript = false

    private var filtered: [Shortcut] {
        guard !search.isEmpty else { return store.shortcuts }
        return store.shortcuts.filter {
            $0.name.localizedCaseInsensitiveContains(search)
                || $0.subtitle.localizedCaseInsensitiveContains(search)
                || $0.note.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        @Bindable var store = store
        NavigationSplitView {
            List(selection: $store.selection) {
                ForEach(filtered) { shortcut in
                    ShortcutRow(shortcut: shortcut)
                        .tag(shortcut.id)
                        .contextMenu {
                            Button("Duplicate") { store.duplicate(shortcut.id) }
                            Button(shortcut.isEnabled ? "Disable" : "Enable") {
                                var s = shortcut; s.isEnabled.toggle(); store.update(s)
                            }
                            Divider()
                            Button("Delete", role: .destructive) { store.delete(shortcut.id) }
                        }
                }
                .onMove(perform: search.isEmpty ? { store.move(from: $0, to: $1) } : nil)
            }
            .searchable(text: $search, placement: .sidebar, prompt: "Search shortcuts")
            .onDeleteCommand { if let id = store.selection { store.delete(id) } }
            .overlay {
                if store.shortcuts.isEmpty {
                    ContentUnavailableView {
                        Label("No Shortcuts", systemImage: "command")
                    } description: {
                        Text("Press ⌘N to create your first one.")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { StatusPanel() }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 400)
            .toolbar {
                ToolbarItem {
                    Button { store.add() } label: { Label("New Shortcut", systemImage: "plus") }
                        .help("New Shortcut (⌘N)")
                }
            }
        } detail: {
            if let id = store.selection, store.binding(for: id) != nil {
                ShortcutEditor(id: id)
                    .id(id)
            } else {
                ContentUnavailableView("Select a Shortcut", systemImage: "terminal",
                                       description: Text("Choose a shortcut from the sidebar or create a new one."))
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showScript = true } label: { Label("View Script", systemImage: "doc.text.magnifyingglass") }
                    .help("Show the generated shell script")
            }
        }
        .sheet(isPresented: $showScript) { ScriptPreview() }
    }
}

struct ShortcutRow: View {
    @Environment(ShortcutStore.self) private var store
    let shortcut: Shortcut

    var body: some View {
        let validation = ShellGenerator.validate(shortcut, among: store.shortcuts)
        HStack(spacing: 10) {
            ShortcutIcon(shortcut: shortcut, size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(shortcut.name.isEmpty ? "untitled" : shortcut.name)
                    .font(.system(.body, design: .monospaced).weight(.medium))
                    .strikethrough(!shortcut.isEnabled)
                Text(shortcut.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if validation.isError {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                    .help(validation.message ?? "")
            }
        }
        .opacity(shortcut.isEnabled ? 1 : 0.5)
        .padding(.vertical, 3)
    }
}

struct ShortcutIcon: View {
    let shortcut: Shortcut
    var size: CGFloat = 32

    var body: some View {
        Group {
            if shortcut.kind == .openApp, !shortcut.appPath.isEmpty,
               FileManager.default.fileExists(atPath: shortcut.appPath) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: shortcut.appPath))
                    .resizable()
                    .interpolation(.high)
            } else {
                RoundedRectangle(cornerRadius: size * 0.22)
                    .fill(color.gradient)
                    .overlay {
                        Image(systemName: shortcut.kind.symbol)
                            .font(.system(size: size * 0.48, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(size * 0.06)
            }
        }
        .frame(width: size, height: size)
    }

    private var color: Color {
        switch shortcut.kind {
        case .openApp: .blue
        case .goToFolder: .orange
        case .command: .gray
        }
    }
}

struct StatusPanel: View {
    @Environment(ShortcutStore.self) private var store
    @State private var confirmInstall = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let error = store.lastError {
                Label(error, systemImage: "xmark.octagon.fill")
                    .foregroundStyle(.red)
            }
            if let syntax = store.syntaxError {
                Label("Script has a syntax error: \(syntax)", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .lineLimit(3)
            }
            if !store.isInstalledInZshrc {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Not connected to your shell yet", systemImage: "bolt.horizontal.circle")
                        .font(.callout.weight(.semibold))
                    Text("Add one line to ~/.zshrc so new terminals load your shortcuts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Add to ~/.zshrc…") { confirmInstall = true }
                        .controlSize(.small)
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Active in new terminal tabs")
                        .font(.caption)
                    Spacer()
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(ShortcutStore.reloadCommand, forType: .string)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .help("Copy “\(ShortcutStore.reloadCommand)” to reload an open terminal")
                }
            }
        }
        .font(.caption)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bar)
        .confirmationDialog("Add Terminal Shortcuts to ~/.zshrc?", isPresented: $confirmInstall) {
            Button("Add Line") { store.installInZshrc() }
        } message: {
            Text("This appends the following line (a backup is saved as ~/.zshrc.terminal-shortcuts-backup):\n\n\(ShortcutStore.sourceLine)")
        }
    }
}

struct ScriptPreview: View {
    @Environment(ShortcutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Generated Script").font(.title2.bold())
                    Text(ShortcutStore.scriptURL.path).font(.caption).foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Spacer()
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([ShortcutStore.scriptURL])
                }
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(store.generatedScript, forType: .string)
                }
            }
            ScrollView([.vertical, .horizontal]) {
                Text(store.generatedScript)
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator))
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 640, height: 520)
    }
}
