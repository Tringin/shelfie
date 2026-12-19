import Foundation

enum ShortcutKind: String, Codable, CaseIterable, Identifiable {
    case openApp
    case goToFolder
    case command

    var id: String { rawValue }

    var title: String {
        switch self {
        case .openApp: "Open in App"
        case .goToFolder: "Go to Folder"
        case .command: "Run Command"
        }
    }

    var symbol: String {
        switch self {
        case .openApp: "macwindow.badge.plus"
        case .goToFolder: "folder"
        case .command: "terminal"
        }
    }
}

/// What a "Go to Folder" shortcut does when you type it.
enum FolderAction: String, Codable, CaseIterable, Identifiable {
    case terminal, finder, both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .terminal: "Go there in the terminal"
        case .finder: "Open in Finder"
        case .both: "Both"
        }
    }
}

struct Shortcut: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var kind: ShortcutKind
    var appPath: String = ""
    var folderPath: String = ""
    var command: String = ""
    var note: String = ""
    var isEnabled: Bool = true
    /// For `.openApp`: when called without arguments, open the current folder (`.`).
    var defaultToCurrentFolder: Bool = true
    /// Optional group (like a folder) to keep your own shortcuts organised. Empty means no group.
    var group: String = ""
    /// For `.goToFolder`: cd into it, open it in Finder, or both.
    var folderAction: FolderAction = .terminal

    init(id: UUID = UUID(), name: String, kind: ShortcutKind, appPath: String = "", folderPath: String = "",
         command: String = "", note: String = "", isEnabled: Bool = true, defaultToCurrentFolder: Bool = true, group: String = "",
         folderAction: FolderAction = .terminal) {
        self.id = id
        self.name = name
        self.kind = kind
        self.appPath = appPath
        self.folderPath = folderPath
        self.command = command
        self.note = note
        self.isEnabled = isEnabled
        self.defaultToCurrentFolder = defaultToCurrentFolder
        self.group = group
        self.folderAction = folderAction
    }

    /// Lenient decoding so hand written or older export files still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        kind = (try? c.decode(ShortcutKind.self, forKey: .kind)) ?? .command
        appPath = (try? c.decode(String.self, forKey: .appPath)) ?? ""
        folderPath = (try? c.decode(String.self, forKey: .folderPath)) ?? ""
        command = (try? c.decode(String.self, forKey: .command)) ?? ""
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        isEnabled = (try? c.decode(Bool.self, forKey: .isEnabled)) ?? true
        defaultToCurrentFolder = (try? c.decode(Bool.self, forKey: .defaultToCurrentFolder)) ?? true
        group = (try? c.decode(String.self, forKey: .group)) ?? ""
        folderAction = (try? c.decode(FolderAction.self, forKey: .folderAction)) ?? .terminal
    }

    /// True when both shortcuts would generate the same code.
    func sameAction(as other: Shortcut) -> Bool {
        kind == other.kind && appPath == other.appPath && folderPath == other.folderPath
            && command == other.command && defaultToCurrentFolder == other.defaultToCurrentFolder
            && folderAction == other.folderAction
    }

    var appName: String {
        guard !appPath.isEmpty else { return "" }
        return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    var subtitle: String {
        switch kind {
        case .openApp: appPath.isEmpty ? "No app selected" : "Opens in \(appName)"
        case .goToFolder: folderPath.isEmpty ? "No folder selected" : (folderPath as NSString).abbreviatingWithTildeInPath
        case .command:
            command.split(separator: "\n").first.map(String.init) ?? "Empty command"
        }
    }

    static func new(existing: [Shortcut], kind: ShortcutKind = .command) -> Shortcut {
        var n = 1
        var name = "shortcut"
        let names = Set(existing.map(\.name))
        while names.contains(name) { n += 1; name = "shortcut\(n)" }
        return Shortcut(name: name, kind: kind)
    }
}

/// What importing a file would add. Worked out before anything changes, so the user can confirm it first:
/// imported shortcuts go live in every new terminal and can replace commands like git or ssh.
struct ImportPlan {
    /// New shortcuts, renamed where the name is taken by a different shortcut.
    var toAdd: [Shortcut] = []
    /// Shortcuts that are already there with the same name and action.
    var skipped = 0
    /// Names that would replace a command installed on this Mac.
    var overrides: [String] = []

    init(incoming: [Shortcut], existing: [Shortcut]) {
        var all = existing
        var names = Set(existing.map(\.name))
        for var s in incoming {
            if let same = all.first(where: { $0.name == s.name }), same.sameAction(as: s) {
                skipped += 1
                continue
            }
            s.id = UUID()
            if names.contains(s.name) {
                var n = 2
                while names.contains("\(s.name)\(n)") { n += 1 }
                s.name = "\(s.name)\(n)"
            }
            names.insert(s.name)
            all.append(s)
            toAdd.append(s)
        }
        overrides = toAdd.map(\.name).filter { ShellGenerator.existingCommand(named: $0) != nil }
    }

    /// The text for the confirmation: each name with what it does, and a warning for replaced commands.
    func summary(limit: Int = 12) -> String {
        var lines = toAdd.prefix(limit).map { "\($0.name): \($0.subtitle)" }
        if toAdd.count > limit { lines.append("and \(toAdd.count - limit) more") }
        var text = lines.joined(separator: "\n")
        if !overrides.isEmpty {
            text += "\n\nThese replace commands already on this Mac: \(overrides.joined(separator: ", "))."
        }
        if skipped > 0 {
            text += "\n\n\(skipped) already there will be skipped."
        }
        text += "\n\nImported shortcuts work in every new terminal."
        return text
    }
}
