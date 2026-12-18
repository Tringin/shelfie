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
