import Foundation

/// The shells the app can connect to, and how each one loads the shortcuts.
enum ShellKind: String, CaseIterable, Identifiable {
    case zsh, bash, fish

    var id: String { rawValue }

    static let home = FileManager.default.homeDirectoryForCurrentUser
    /// One script for zsh and bash, they understand the same syntax.
    static let posixScriptURL = home.appendingPathComponent(".terminal-shortcuts.sh")
    static let fishScriptURL = home.appendingPathComponent(".config/fish/conf.d/terminal-shortcuts.fish")

    static let marker = "# Terminal Shortcuts app"
    static let sourceLine = #"[ -f "$HOME/.terminal-shortcuts.sh" ] && source "$HOME/.terminal-shortcuts.sh""#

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
        case .fish: "source ~/.config/fish/conf.d/terminal-shortcuts.fish"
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
            return content.contains(".terminal-shortcuts.sh")
        }
    }

    var backupURL: URL {
        configURL.deletingLastPathComponent()
            .appendingPathComponent(configURL.lastPathComponent + ".terminal-shortcuts-backup")
    }

    /// Adds the loader line (zsh, bash) or creates the conf.d file (fish).
    func connect(fishScript: String) throws {
        switch self {
        case .fish:
            try FileManager.default.createDirectory(at: configURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try fishScript.write(to: configURL, atomically: true, encoding: .utf8)
        case .zsh, .bash:
            guard !isConnected else { return }
            var content = (try? String(contentsOf: configURL, encoding: .utf8)) ?? ""
            try backup()
            if !content.isEmpty, !content.hasSuffix("\n") { content += "\n" }
            content += "\n\(Self.marker)\n\(Self.sourceLine)\n"
            try content.write(to: configURL, atomically: true, encoding: .utf8)
        }
    }

    /// Removes exactly what `connect` added.
    func disconnect() throws {
        switch self {
        case .fish:
            if FileManager.default.fileExists(atPath: configURL.path) {
                try FileManager.default.removeItem(at: configURL)
            }
        case .zsh, .bash:
            guard let content = try? String(contentsOf: configURL, encoding: .utf8) else { return }
            try backup()
            var lines = content.components(separatedBy: "\n")
            // Also drop the blank line `connect` put in front of the marker, nothing else.
            if let i = lines.firstIndex(of: Self.marker), i > 0, lines[i - 1].isEmpty {
                lines.remove(at: i - 1)
            }
            lines.removeAll { $0 == Self.marker || $0 == Self.sourceLine }
            try lines.joined(separator: "\n").write(to: configURL, atomically: true, encoding: .utf8)
        }
    }

    private func backup() throws {
        guard FileManager.default.fileExists(atPath: configURL.path) else { return }
        try? FileManager.default.removeItem(at: backupURL)
        try FileManager.default.copyItem(at: configURL, to: backupURL)
    }
}
