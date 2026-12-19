import SwiftUI
import UniformTypeIdentifiers

struct ShortcutEditor: View {
    @Environment(ShortcutStore.self) private var store
    @Environment(\.undoManager) private var undoManager
    let id: Shortcut.ID
    @State private var confirmDelete = false

    private var shortcut: Binding<Shortcut> {
        Binding(
            get: { store.binding(for: id) ?? Shortcut(name: "", kind: .openApp) },
            set: { store.update($0) }
        )
    }

    var body: some View {
        let s = shortcut.wrappedValue
        let validation = ShellGenerator.validate(s, among: store.shortcuts)

        Form {
            Section {
                HStack(alignment: .center, spacing: 14) {
                    ShortcutIcon(shortcut: s, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Command name", text: shortcut.name, prompt: Text("name"))
                            .labelsHidden()
                            .textFieldStyle(.plain)
                            .font(.system(size: 22, weight: .semibold, design: .monospaced))
                        Text("Type this in Terminal: \(usageExample(s))")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Enabled", isOn: shortcut.isEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .help(s.isEnabled ? "Enabled" : "Disabled")
                }
                .padding(.vertical, 4)

                if let message = validation.message {
                    Label(message, systemImage: validation.isError ? "xmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(validation.isError ? .red : .orange)
                        .font(.callout)
                }
            }

            Section {
                switch s.kind {
                case .openApp: appSection
                case .goToFolder: folderSection
                case .command: commandSection
                }
            } header: {
                Label(s.kind.title, systemImage: s.kind.symbol)
            }

            Section("Group") {
                HStack {
                    TextField("Group", text: shortcut.group, prompt: Text("No group"))
                        .labelsHidden()
                    if !store.groups.isEmpty {
                        Menu("Choose") {
                            ForEach(store.groups, id: \.self) { group in
                                Button(group) { shortcut.wrappedValue.group = group }
                            }
                            if !s.group.isEmpty {
                                Divider()
                                Button("No Group") { shortcut.wrappedValue.group = "" }
                            }
                        }
                        .fixedSize()
                    }
                }
            }

            Section("Note") {
                TextField("Note", text: shortcut.note, prompt: Text("Optional description, shown as a comment"), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(1...4)
            }

            Section("Generated code") {
                Text(ShellGenerator.function(for: s))
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
            }

            Section {
                HStack {
                    Button("Duplicate") { store.duplicate(id) }
                    Spacer()
                    Button("Delete Shortcut…", role: .destructive) { confirmDelete = true }
                }
            }
        }
        .formStyle(.grouped)
        .toolbar {
            ToolbarItem {
                Button { Runner.run(s, store: store) } label: {
                    Label("Run", systemImage: "play.fill")
                }
                .help(runHelp(s))
                .disabled(validation.isError)
            }
        }
        .navigationTitle(s.name.isEmpty ? "Untitled" : s.name)
        .confirmationDialog("Delete “\(s.name)”?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { store.delete(id, undoManager: undoManager) }
        }
    }

    // MARK: - Sections

    @ViewBuilder private var appSection: some View {
        let s = shortcut.wrappedValue
        LabeledContent("Application") {
            HStack {
                if !s.appPath.isEmpty {
                    Text(s.appName).fontWeight(.medium)
                }
                Menu("Choose") {
                    let installed = AppFinder.installedSuggestions()
                    if !installed.isEmpty {
                        Section("Installed editors & tools") {
                            ForEach(installed, id: \.path) { app in
                                Button {
                                    pickApp(app.path)
                                } label: {
                                    Label {
                                        Text(app.name)
                                    } icon: {
                                        Image(nsImage: smallIcon(app.path))
                                    }
                                }
                            }
                        }
                        Divider()
                    }
                    Button("Other App…") { chooseApp() }
                }
                .fixedSize()
            }
        }
        if !s.appPath.isEmpty {
            LabeledContent("Path") {
                Text((s.appPath as NSString).abbreviatingWithTildeInPath)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        Toggle("Open the current folder when used without arguments", isOn: shortcut.defaultToCurrentFolder)
    }

    @ViewBuilder private var folderSection: some View {
        let s = shortcut.wrappedValue
        LabeledContent("Folder") {
            HStack {
                TextField("Folder", text: shortcut.folderPath, prompt: Text("~/Projects/my-app"))
                    .labelsHidden()
                    .font(.system(.body, design: .monospaced))
                Button("Choose…") { chooseFolder() }
            }
        }
        Picker("When you type it", selection: shortcut.folderAction) {
            ForEach(FolderAction.allCases) { Text($0.title).tag($0) }
        }
        if !s.folderPath.isEmpty {
            let expanded = (s.folderPath as NSString).expandingTildeInPath
            var isDir: ObjCBool = false
            if !FileManager.default.fileExists(atPath: expanded, isDirectory: &isDir) || !isDir.boolValue {
                Label("This folder doesn't exist.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
        }
    }

    @ViewBuilder private var commandSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextEditor(text: shortcut.command)
                .font(.system(.body, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(6)
                .frame(minHeight: 110)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator))
            Text("Use \"$@\" for all arguments, $1, $2… for single ones. Example: git add -A && git commit -m \"$*\"")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Helpers

    private func runHelp(_ s: Shortcut) -> String {
        switch s.kind {
        case .openApp: "Open \(s.appName.isEmpty ? "the app" : s.appName)"
        case .goToFolder: switch s.folderAction {
            case .terminal: "Open this folder in \(TerminalApp.current.title)"
            case .finder: "Open this folder in Finder"
            case .both: "Open this folder in \(TerminalApp.current.title) and Finder"
            }
        case .command: "Run in a new \(TerminalApp.current.title) window"
        }
    }

    private func usageExample(_ s: Shortcut) -> String {
        let name = s.name.isEmpty ? "…" : s.name
        switch s.kind {
        case .openApp: return s.defaultToCurrentFolder ? "\(name)  or  \(name) path/to/file" : "\(name) path/to/file"
        case .goToFolder, .command: return name
        }
    }

    private func smallIcon(_ path: String) -> NSImage {
        let image = NSWorkspace.shared.icon(forFile: path)
        image.size = NSSize(width: 16, height: 16)
        return image
    }

    private func pickApp(_ path: String) {
        var s = shortcut.wrappedValue
        let previousDefaultName = s.appName.lowercased().replacingOccurrences(of: " ", with: "")
        s.appPath = path
        // Suggest a name if the user hasn't picked one yet.
        if s.name.hasPrefix("shortcut") || s.name.isEmpty || s.name == previousDefaultName {
            let suggestion = s.appName.lowercased().replacingOccurrences(of: " ", with: "")
            if !store.shortcuts.contains(where: { $0.id != s.id && $0.name == suggestion }) {
                s.name = suggestion
            }
        }
        shortcut.wrappedValue = s
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "Choose App"
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url { pickApp(url.path) }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Choose Folder"
        if panel.runModal() == .OK, let url = panel.url {
            var s = shortcut.wrappedValue
            let previousSuggestion = Catalog.commandName(for: (s.folderPath as NSString).lastPathComponent)
            s.folderPath = (url.path as NSString).abbreviatingWithTildeInPath
            // Suggest a name from the folder if the user hasn't picked one yet.
            if s.name.hasPrefix("shortcut") || s.name.isEmpty || s.name == previousSuggestion {
                let suggestion = Catalog.commandName(for: url.lastPathComponent)
                if !suggestion.isEmpty, !store.shortcuts.contains(where: { $0.id != s.id && $0.name == suggestion }) {
                    s.name = suggestion
                }
            }
            shortcut.wrappedValue = s
        }
    }
}
