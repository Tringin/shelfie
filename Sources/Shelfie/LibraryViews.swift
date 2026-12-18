import SwiftUI

// MARK: - Ideas

struct IdeasList: View {
    @Environment(ShortcutStore.self) private var store
    let search: String
    @Binding var selection: Idea.ID?

    private func ideas(in category: String) -> [Idea] {
        store.ideas.filter {
            $0.category == category && (search.isEmpty
                || $0.shortcut.name.localizedCaseInsensitiveContains(search)
                || $0.summary.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        List(selection: $selection) {
            ForEach(Catalog.categories(of: store.ideas), id: \.self) { category in
                let items = ideas(in: category)
                if !items.isEmpty {
                    Section(category) {
                        ForEach(items) { idea in
                            HStack(spacing: 10) {
                                ShortcutIcon(shortcut: idea.shortcut, size: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(idea.shortcut.name)
                                        .font(.system(.body, design: .monospaced).weight(.medium))
                                    Text(idea.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                if store.hasShortcut(named: idea.shortcut.name) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                        .help("Already in My Shortcuts")
                                }
                            }
                            .padding(.vertical, 2)
                            .tag(idea.id)
                        }
                    }
                }
            }
        }
        .onAppear { store.refreshIdeas() }
    }
}

struct IdeaDetail: View {
    @Environment(ShortcutStore.self) private var store
    let idea: Idea

    var body: some View {
        let s = idea.shortcut
        let added = store.shortcuts.first { $0.name == s.name }

        Form {
            Section {
                HStack(spacing: 14) {
                    ShortcutIcon(shortcut: s, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(s.name)
                            .font(.system(size: 22, weight: .semibold, design: .monospaced))
                        Text(idea.summary)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let added {
                        Button("Show in My Shortcuts") {
                            store.section = .mine
                            store.selection = added.id
                        }
                    } else {
                        Button {
                            store.adopt(s, select: false)
                            store.flash("Added “\(s.name)” to My Shortcuts")
                        } label: {
                            Label("Add", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("How to use it") {
                LabeledContent("Type") {
                    Text(idea.usage).font(.system(.body, design: .monospaced))
                }
                LabeledContent("Kind", value: s.kind.title)
                if let requirement = idea.requirement {
                    LabeledContent("Needs", value: requirement)
                }
                if s.kind == .goToFolder {
                    let path = (s.folderPath as NSString).expandingTildeInPath
                    if !FileManager.default.fileExists(atPath: path) {
                        Label("This folder doesn't exist on your Mac. You can pick another one after adding it.",
                              systemImage: "info.circle")
                            .foregroundStyle(.secondary)
                    }
                }
                if added != nil {
                    Label("Already in My Shortcuts. Changes you make there stay yours.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }

            Section("Code") {
                CodeBlock(code: s.kind == .command ? s.command : ShellGenerator.function(for: s))
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - macOS basics

struct BasicsList: View {
    let search: String
    @Binding var selection: Catalog.Basic.ID?

    private func items(_ kind: Catalog.Basic.Kind) -> [Catalog.Basic] {
        Catalog.basics.filter {
            $0.kind == kind && (search.isEmpty
                || $0.title.localizedCaseInsensitiveContains(search)
                || $0.summary.localizedCaseInsensitiveContains(search)
                || $0.examples.contains { $0.code.localizedCaseInsensitiveContains(search) })
        }
    }

    var body: some View {
        List(selection: $selection) {
            ForEach([Catalog.Basic.Kind.unix, .command, .key], id: \.self) { kind in
                let list = items(kind)
                if !list.isEmpty {
                    Section(kind.rawValue) {
                        ForEach(list) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(.body, design: kind == .key ? .default : .monospaced).weight(.medium))
                                Text(item.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 2)
                            .tag(item.id)
                        }
                    }
                }
            }
        }
    }
}

struct BasicDetail: View {
    @Environment(ShortcutStore.self) private var store
    let item: Catalog.Basic

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    SymbolTile(symbol: item.kind == .key ? "keyboard" : (item.kind == .unix ? "chevron.left.forwardslash.chevron.right" : "apple.logo"),
                               color: item.kind == .key ? .teal : (item.kind == .unix ? .indigo : .pink), size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.system(size: 22, weight: .semibold,
                                          design: item.kind == .key ? .default : .monospaced))
                        Text(item.summary)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let man = item.manPage, let url = URL(string: "x-man-page://\(man)") {
                        Button("Open Manual") { NSWorkspace.shared.open(url) }
                            .help("Opens the full manual for \(man) in Terminal")
                    }
                }
                .padding(.vertical, 4)
            }

            if !item.examples.isEmpty {
                Section("Examples") {
                    ForEach(item.examples, id: \.self) { example in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(example.meaning.prefix(1).uppercased() + example.meaning.dropFirst())
                                .foregroundStyle(.secondary)
                            HStack(alignment: .top) {
                                CodeBlock(code: example.code)
                                if item.kind != .key {
                                    Button {
                                        makeShortcut(from: example)
                                    } label: {
                                        Image(systemName: "plus.circle")
                                    }
                                    .buttonStyle(.borderless)
                                    .help("Make this a shortcut")
                                    .padding(.top, 10)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            if item.kind == .key {
                Section {
                    Label("Works in Terminal, iTerm and most other terminal apps.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func makeShortcut(from example: Catalog.Example) {
        var s = Shortcut.new(existing: store.shortcuts)
        s.kind = .command
        s.command = example.code
        s.note = example.meaning.prefix(1).uppercased() + example.meaning.dropFirst()
        store.adopt(s)
        store.flash("Created a shortcut. Give it a name you'll remember.")
    }
}

// MARK: - Found in shell

struct FoundList: View {
    @Environment(ShortcutStore.self) private var store
    let search: String
    @Binding var selection: FoundShortcut.ID?

    private var files: [String] {
        var seen = Set<String>()
        return store.found.map(\.file).filter { seen.insert($0).inserted }
    }

    private func items(in file: String) -> [FoundShortcut] {
        store.found.filter {
            $0.file == file && (search.isEmpty
                || $0.name.localizedCaseInsensitiveContains(search)
                || $0.body.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        List(selection: $selection) {
            ForEach(files, id: \.self) { file in
                let list = items(in: file)
                if !list.isEmpty {
                    Section((file as NSString).abbreviatingWithTildeInPath) {
                        ForEach(list) { item in
                            HStack(spacing: 10) {
                                SymbolTile(symbol: item.kind == .alias ? "arrow.turn.down.right" : "curlybraces",
                                           color: .purple, size: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.system(.body, design: .monospaced).weight(.medium))
                                    Text(item.body.replacingOccurrences(of: "\n", with: " "))
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                if store.hasShortcut(named: item.name) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                        .help("Already in My Shortcuts")
                                }
                            }
                            .padding(.vertical, 2)
                            .tag(item.id)
                        }
                    }
                }
            }
        }
        .overlay {
            if store.found.isEmpty {
                ContentUnavailableView("Nothing Found", systemImage: "magnifyingglass",
                                       description: Text("No aliases or functions in your shell files. Everything you make lives in My Shortcuts."))
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button { store.rescan() } label: { Label("Scan Again", systemImage: "arrow.clockwise") }
                    .help("Scan your shell files again")
                Button { store.importAllFound() } label: { Label("Import All", systemImage: "square.and.arrow.down.on.square") }
                    .help("Import everything that isn't in My Shortcuts yet")
                    .disabled(store.found.allSatisfy { store.hasShortcut(named: $0.name) })
            }
        }
    }
}

struct FoundDetail: View {
    @Environment(ShortcutStore.self) private var store
    let item: FoundShortcut

    var body: some View {
        let existing = store.shortcuts.first { $0.name == item.name }
        Form {
            Section {
                HStack(spacing: 14) {
                    SymbolTile(symbol: item.kind == .alias ? "arrow.turn.down.right" : "curlybraces",
                               color: .purple, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(.system(size: 22, weight: .semibold, design: .monospaced))
                        Text("\(item.kind == .alias ? "Alias" : "Function") in \(item.displayFile), line \(item.line)")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let existing {
                        Button("Show in My Shortcuts") {
                            store.section = .mine
                            store.selection = existing.id
                        }
                    } else {
                        Button {
                            store.adopt(item.asShortcut(), select: false)
                            store.flash("Imported “\(item.name)”")
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("In your file") {
                CodeBlock(code: item.original)
                Button("Open \(item.displayFile)") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: item.file))
                }
            }

            Section {
                Label {
                    Text("Importing copies it into My Shortcuts and leaves your file alone. Once you're happy, you can delete the original line yourself. Until then the app's version wins, because it loads last.")
                } icon: {
                    Image(systemName: "info.circle")
                }
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
