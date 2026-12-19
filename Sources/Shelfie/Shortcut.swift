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

/// Reads the saved shortcuts file so one bad entry can't take all the others with it.
enum ShortcutFile {
    /// What was found at the place the shortcuts are saved.
    enum Contents: Equatable {
        /// No file yet: a first launch.
        case missing
        /// The shortcuts that could be read, and how many entries were skipped.
        case shortcuts([Shortcut], skipped: Int)
        /// A file is there but it can't be opened or isn't a list of shortcuts.
        case unreadable
    }

    /// Reads the saved file. A file that exists but can't be opened is never mistaken for a missing one.
    static func read(_ url: URL) -> Contents {
        // Decide from the read itself, not fileExists: that also says false when a folder above can't be searched.
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return .missing
        } catch {
            return .unreadable
        }
        guard let result = decode(data) else { return .unreadable }
        return .shortcuts(result.shortcuts, skipped: result.skipped)
    }

    /// Whether a save may replace the file on disk. After a failed read the file is only replaced once the user
    /// changed something, and never when no backup of it could be made.
    static func maySave(readFailed: Bool, backedUp: Bool, userChanged: Bool) -> Bool {
        guard readFailed else { return true }
        return backedUp && userChanged
    }

    /// The entries that could be read and how many were skipped. Nil when the file isn't a list of shortcuts at all.
    static func decode(_ data: Data) -> (shortcuts: [Shortcut], skipped: Int)? {
        guard let entries = try? JSONDecoder().decode([Entry].self, from: data) else { return nil }
        let shortcuts = entries.compactMap(\.shortcut)
        return (shortcuts, entries.count - shortcuts.count)
    }

    /// Copies the file next to itself, so a file Shelfie can't fully read is never lost. Returns the copy.
    /// An earlier copy with the same content is reused, so a file that stays broken doesn't add a copy on every launch.
    @discardableResult
    static func backUp(_ url: URL, date: Date = Date()) throws -> URL {
        let fm = FileManager.default
        let original = try Data(contentsOf: url)
        let folder = url.deletingLastPathComponent()
        let earlier = (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        if let same = earlier.first(where: {
            $0.lastPathComponent.hasPrefix(url.lastPathComponent + ".corrupt-") && (try? Data(contentsOf: $0)) == original
        }) {
            return same
        }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyyMMdd-HHmmss"
        // A copy with the same name but other content (same second) is never reused: pick a free name.
        let stamp = "corrupt-\(format.string(from: date))"
        var copy = url.appendingPathExtension(stamp)
        var n = 2
        while fm.fileExists(atPath: copy.path) {
            copy = url.appendingPathExtension("\(stamp)-\(n)")
            n += 1
        }
        try fm.copyItem(at: url, to: copy)
        return copy
    }

    /// One entry of the list. Never fails, so a broken entry becomes nil instead of failing the whole list.
    private struct Entry: Decodable {
        let shortcut: Shortcut?
        init(from decoder: Decoder) throws { shortcut = try? Shortcut(from: decoder) }
    }
}
