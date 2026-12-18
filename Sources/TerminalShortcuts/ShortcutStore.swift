import AppKit
import Observation

@MainActor
@Observable
final class ShortcutStore {
    var shortcuts: [Shortcut] = [] {
        didSet { scheduleSave() }
    }
    var selection: Shortcut.ID?
    var lastError: String?
    var syntaxError: String?
    var isInstalledInZshrc = false
    var lastSaved: Date?

    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let scriptURL = home.appendingPathComponent(".terminal-shortcuts.zsh")
    static let zshrcURL = home.appendingPathComponent(".zshrc")
    static let dataURL = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("TerminalShortcuts/shortcuts.json")

    static let sourceLine = #"[ -f "$HOME/.terminal-shortcuts.zsh" ] && source "$HOME/.terminal-shortcuts.zsh""#
    static let reloadCommand = "source ~/.zshrc"

    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var loading = false

    init() {
        load()
        checkZshrc()
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.saveNow() }
        }
    }

    // MARK: - CRUD

    func binding(for id: Shortcut.ID) -> Shortcut? {
        shortcuts.first { $0.id == id }
    }

    func update(_ shortcut: Shortcut) {
        guard let i = shortcuts.firstIndex(where: { $0.id == shortcut.id }) else { return }
        if shortcuts[i] != shortcut { shortcuts[i] = shortcut }
    }

    func add(_ shortcut: Shortcut? = nil) {
        let s = shortcut ?? Shortcut.new(existing: shortcuts)
        shortcuts.append(s)
        selection = s.id
    }

    func duplicate(_ id: Shortcut.ID) {
        guard var copy = binding(for: id) else { return }
        copy.id = UUID()
        var name = copy.name + "-copy"
        var n = 2
        while shortcuts.contains(where: { $0.name == name }) { name = "\(copy.name)-copy\(n)"; n += 1 }
        copy.name = name
        add(copy)
    }

    func delete(_ id: Shortcut.ID) {
        guard let i = shortcuts.firstIndex(where: { $0.id == id }) else { return }
        shortcuts.remove(at: i)
        if selection == id {
            selection = shortcuts.indices.contains(i) ? shortcuts[i].id : shortcuts.last?.id
        }
    }

    func move(from source: IndexSet, to destination: Int) {
        shortcuts.move(fromOffsets: source, toOffset: destination)
    }

    var generatedScript: String { ShellGenerator.script(for: shortcuts) }

    // MARK: - Persistence

    private func load() {
        loading = true
        defer { loading = false }
        guard let data = try? Data(contentsOf: Self.dataURL) else {
            shortcuts = Self.starterShortcuts()
            return
        }
        do {
            shortcuts = try JSONDecoder().decode([Shortcut].self, from: data)
        } catch {
            lastError = "Could not read saved shortcuts: \(error.localizedDescription)"
        }
        selection = shortcuts.first?.id
    }

    private func scheduleSave() {
        guard !loading else { return }
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        do {
            try FileManager.default.createDirectory(
                at: Self.dataURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(shortcuts).write(to: Self.dataURL, options: .atomic)

            let script = generatedScript
            syntaxError = ShellGenerator.syntaxCheck(script)
            try script.write(to: Self.scriptURL, atomically: true, encoding: .utf8)
            lastError = nil
            lastSaved = Date()
        } catch {
            lastError = "Saving failed: \(error.localizedDescription)"
        }
    }

    // MARK: - ~/.zshrc

    func checkZshrc() {
        let content = (try? String(contentsOf: Self.zshrcURL, encoding: .utf8)) ?? ""
        isInstalledInZshrc = content.contains(".terminal-shortcuts.zsh")
    }

    func installInZshrc() {
        checkZshrc()
        guard !isInstalledInZshrc else { return }
        do {
            var content = (try? String(contentsOf: Self.zshrcURL, encoding: .utf8)) ?? ""
            // Keep a backup before touching the user's shell config.
            if FileManager.default.fileExists(atPath: Self.zshrcURL.path) {
                let backup = Self.home.appendingPathComponent(".zshrc.terminal-shortcuts-backup")
                try? FileManager.default.removeItem(at: backup)
                try FileManager.default.copyItem(at: Self.zshrcURL, to: backup)
            }
            if !content.isEmpty, !content.hasSuffix("\n") { content += "\n" }
            content += "\n# Terminal Shortcuts app\n\(Self.sourceLine)\n"
            try content.write(to: Self.zshrcURL, atomically: true, encoding: .utf8)
            saveNow()
            checkZshrc()
        } catch {
            lastError = "Could not update ~/.zshrc: \(error.localizedDescription)"
        }
    }

    // MARK: - Starter content

    private static func starterShortcuts() -> [Shortcut] {
        var result: [Shortcut] = []
        // Start with a shortcut for the first code editor we find.
        let editors = [("Visual Studio Code", "vscode"), ("Cursor", "cursor"), ("Zed", "zed"),
                       ("PhpStorm", "phpstorm"), ("WebStorm", "webstorm"), ("IntelliJ IDEA", "idea"),
                       ("PyCharm", "pycharm"), ("Sublime Text", "sublime"), ("Nova", "nova"), ("Xcode", "xcode")]
        if let (app, name) = editors.first(where: { AppFinder.find($0.0) != nil }), let path = AppFinder.find(app) {
            result.append(Shortcut(name: name, kind: .openApp, appPath: path,
                                   note: "Open a folder or file in \(app) (defaults to current folder)"))
        }
        result.append(Shortcut(name: "finder", kind: .openApp, appPath: "/System/Library/CoreServices/Finder.app",
                               note: "Reveal the current folder in Finder"))
        return result
    }
}

enum AppFinder {
    static let suggestions = [
        "PhpStorm", "WebStorm", "IntelliJ IDEA", "IntelliJ IDEA Ultimate", "PyCharm", "GoLand",
        "RubyMine", "Rider", "CLion", "DataGrip", "Fleet", "Visual Studio Code", "Cursor",
        "Zed", "Sublime Text", "Nova", "BBEdit", "Xcode", "Android Studio",
        "Tower", "Fork", "GitHub Desktop", "Sourcetree", "Sublime Merge",
        "iTerm", "Warp", "Ghostty", "TablePlus", "Postman", "Docker",
    ]

    private static var searchDirs: [String] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["/Applications", "\(home)/Applications", "\(home)/Applications/JetBrains Toolbox",
                "/Applications/Utilities", "/System/Applications"]
    }

    static func find(_ name: String) -> String? {
        for dir in searchDirs {
            let path = "\(dir)/\(name).app"
            if FileManager.default.fileExists(atPath: path) { return path }
        }
        return nil
    }

    static func installedSuggestions() -> [(name: String, path: String)] {
        suggestions.compactMap { name in find(name).map { (name, $0) } }
    }
}
