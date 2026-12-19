import Foundation

/// The shells the app can connect to, and how each one loads the shortcuts.
enum ShellKind: String, CaseIterable, Identifiable {
    case zsh, bash, fish

    var id: String { rawValue }

    static let home = FileManager.default.homeDirectoryForCurrentUser
    /// One script for zsh and bash, they understand the same syntax.
    static let posixScriptURL = home.appendingPathComponent(".shelfie.sh")
    static let fishScriptURL = home.appendingPathComponent(".config/fish/conf.d/shelfie.fish")

    static let marker = "# Shelfie app"
    static let sourceLine = #"[ -f "$HOME/.shelfie.sh" ] && source "$HOME/.shelfie.sh""#

    var title: String { rawValue }

    /// The file we change to connect this shell.
    var configURL: URL {
        switch self {
        case .zsh: Self.home.appendingPathComponent(".zshrc")
        // Terminal opens bash as a login shell, which reads .bash_profile.
        case .bash: Self.home.appendingPathComponent(".bash_profile")
        case .fish: Self.fishScriptURL
        }
    }

    var displayConfigPath: String { (configURL.path as NSString).abbreviatingWithTildeInPath }

    var reloadCommand: String {
        switch self {
        case .zsh: "source ~/.zshrc"
        case .bash: "source ~/.bash_profile"
        case .fish: "source ~/.config/fish/conf.d/shelfie.fish"
        }
    }

    var executable: String? {
        let candidates: [String] = switch self {
        case .zsh: ["/bin/zsh"]
        case .bash: ["/bin/bash"]
        case .fish: ["/opt/homebrew/bin/fish", "/usr/local/bin/fish", "/usr/bin/fish"]
        }
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    var isAvailable: Bool { executable != nil }

    static var defaultShell: ShellKind? {
        guard let pw = getpwuid(getuid()), let shell = pw.pointee.pw_shell else { return nil }
        let name = URL(fileURLWithPath: String(cString: shell)).lastPathComponent
        return ShellKind(rawValue: name)
    }

    var isConnected: Bool {
        switch self {
        case .fish:
            return FileManager.default.fileExists(atPath: configURL.path)
        case .zsh, .bash:
            let content = (try? String(contentsOf: configURL, encoding: .utf8)) ?? ""
            return content.contains(".shelfie.sh")
        }
    }

    var backupURL: URL { Self.backupURL(for: configURL) }

    static func backupURL(for url: URL) -> URL {
        url.deletingLastPathComponent().appendingPathComponent(url.lastPathComponent + ".shelfie-backup")
    }

    /// Adds the loader line (zsh, bash) or creates the conf.d file (fish).
    func connect(fishScript: String) throws {
        switch self {
        case .fish:
            try FileManager.default.createDirectory(at: configURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try fishScript.write(to: configURL, atomically: true, encoding: .utf8)
        case .zsh, .bash:
            try Self.addSourceLine(to: configURL)
        }
    }

    /// Adds the loader line to a zsh or bash config file, unless it's already there.
    static func addSourceLine(to url: URL) throws {
        var content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        guard !content.contains(".shelfie.sh") else { return }
        try backUpOnce(url)
        if !content.isEmpty, !content.hasSuffix("\n") { content += "\n" }
        content += "\n\(marker)\n\(sourceLine)\n"
        try writeConfig(content, to: url)
    }

    /// Removes exactly what `connect` added.
    func disconnect() throws {
        switch self {
        case .fish:
            if FileManager.default.fileExists(atPath: configURL.path) {
                try FileManager.default.removeItem(at: configURL)
            }
        case .zsh, .bash:
            try Self.removeSourceLine(from: configURL)
        }
    }

    /// Removes the loader line and marker from a zsh or bash config file.
    static func removeSourceLine(from url: URL) throws {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return }
        try backUpOnce(url)
        var lines = content.components(separatedBy: "\n")
        // Also drop the blank line `connect` put in front of the marker, nothing else.
        if let i = lines.firstIndex(of: marker), i > 0, lines[i - 1].isEmpty {
            lines.remove(at: i - 1)
        }
        lines.removeAll { $0 == marker || $0 == sourceLine }
        try writeConfig(lines.joined(separator: "\n"), to: url)
    }

    /// Writes to the real file behind a symlink, so dotfile managers (stow, chezmoi, yadm)
    /// keep their link instead of finding a plain file in its place.
    static func writeConfig(_ content: String, to url: URL) throws {
        try content.write(to: url.resolvingSymlinksInPath(), atomically: true, encoding: .utf8)
    }

    /// Copies the file next to itself, but only once: later changes must not
    /// overwrite the backup of what the user had before Shelfie touched it.
    static func backUpOnce(_ url: URL) throws {
        let fm = FileManager.default
        let backup = backupURL(for: url)
        guard fm.fileExists(atPath: url.path), !fm.fileExists(atPath: backup.path) else { return }
        // Copy the content, not the symlink, or the backup would just point at the live file.
        try fm.copyItem(at: url.resolvingSymlinksInPath(), to: backup)
    }
}
