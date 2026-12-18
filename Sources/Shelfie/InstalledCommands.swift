import Foundation

/// Every command installed on this Mac, read live: the folders in your shell's PATH say what exists,
/// and the manual pages (through apropos) give each one a short description.
enum InstalledCommands {
    struct Command: Hashable, Sendable {
        let name: String
        let path: String
        let summary: String?
        let source: Source
    }

    enum Source: String, CaseIterable, Sendable {
        case macOS = "Installed with macOS"
        case homebrew = "Installed with Homebrew"
        case other = "Other installed commands"
    }

    /// Reads everything. Takes about a second, so call it off the main thread.
    static func scan() -> [Command] {
        let descriptions = manualDescriptions()
        var seen = Set<String>()
        var result: [Command] = []
        let fm = FileManager.default
        for dir in pathDirectories() {
            guard let names = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for name in names.sorted() where isCommandName(name) && !isNoise(name) && !seen.contains(name) {
                let path = (dir as NSString).appendingPathComponent(name)
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: path, isDirectory: &isDir), !isDir.boolValue,
                      fm.isExecutableFile(atPath: path) else { continue }
                seen.insert(name)
                result.append(Command(name: name, path: path, summary: descriptions[name], source: source(of: dir)))
            }
        }
        return result.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - PATH

    /// The PATH your login shell uses, so Homebrew and other tools are included.
    /// Apps started from the Dock only get a short default PATH.
    static func pathDirectories() -> [String] {
        var dirs = loginPath.split(separator: ":").map(String.init)
        dirs += ["/opt/homebrew/bin", "/opt/homebrew/sbin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        var seen = Set<String>()
        return dirs.filter { $0.hasPrefix("/") && !$0.contains("/var/run/") && seen.insert($0).inserted }
    }

    /// Asked once: the PATH of your login shell.
    static let loginPath: String = {
        let shell = ProcessInfo.processInfo.environment["SHELL"].flatMap { $0.hasSuffix("zsh") || $0.hasSuffix("bash") ? $0 : nil } ?? "/bin/zsh"
        // A marker, in case the shell's startup files print something of their own.
        let output = run(shell, ["-lc", "printf '\\n__SHELFIE_PATH__%s' \"$PATH\""], timeout: 3, path: nil) ?? ""
        let path = (output.components(separatedBy: "__SHELFIE_PATH__").last ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return path.isEmpty ? "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" : path
    }()

    private static func source(of dir: String) -> Source {
        if dir.hasPrefix("/opt/homebrew") || dir.hasPrefix("/usr/local") { return .homebrew }
        if ["/usr/bin", "/bin", "/usr/sbin", "/sbin", "/usr/libexec"].contains(dir) || dir.hasPrefix("/System/")
            || dir.hasPrefix("/Library/Apple/") { return .macOS }
        return .other
    }

    /// DTrace scripts (cpuwalk.d), script files (binhex5.34.pl) and versioned copies (cpan5.34, python3.13-config).
    static func isNoise(_ name: String) -> Bool {
        [".d", ".pl", ".sh", ".py", ".rb"].contains { name.hasSuffix($0) }
            || name.range(of: #"[A-Za-z]\d+\.\d+(-[a-z]+)?$"#, options: .regularExpression) != nil
    }

    private static func isCommandName(_ name: String) -> Bool {
        name.range(of: #"^[A-Za-z0-9_][A-Za-z0-9_.+-]*$"#, options: .regularExpression) != nil
    }

    // MARK: - Descriptions

    /// Name to one line description, from the manual pages of sections 1 and 8.
    static func manualDescriptions() -> [String: String] {
        guard let output = run("/usr/bin/apropos", ["-s", "1:8", "."], timeout: 10) else { return [:] }
        return parseApropos(output)
    }

    /// Parses lines like "grep(1), egrep(1) - file pattern searcher". The first description for a name wins.
    static func parseApropos(_ output: String) -> [String: String] {
        var result: [String: String] = [:]
        for line in output.split(separator: "\n") {
            guard let dash = line.range(of: " - ") else { continue }
            let summary = line[dash.upperBound...].trimmingCharacters(in: .whitespaces)
            guard !summary.isEmpty else { continue }
            for entry in line[..<dash.lowerBound].split(separator: ",") {
                var name = entry.trimmingCharacters(in: .whitespaces)
                if let paren = name.firstIndex(of: "(") { name = String(name[..<paren]) }
                name = (name as NSString).lastPathComponent
                if !name.isEmpty, result[name] == nil { result[name] = summary }
            }
        }
        return result
    }

    // MARK: - Manual pages

    struct Manual: Equatable, Sendable {
        /// The SYNOPSIS: how you type it.
        let usage: [String]
        /// The first paragraphs of the DESCRIPTION, in plain text.
        let about: String
    }

    /// Reads the manual page of a command as plain text. Returns nil when there is none.
    static func manual(for name: String) -> Manual? {
        guard isCommandName(name), let raw = run("/usr/bin/man", ["-P", "cat", name], timeout: 5), !raw.isEmpty else { return nil }
        return parseManual(raw)
    }

    static func parseManual(_ raw: String) -> Manual? {
        // Remove the overstrike formatting (bold is "x\bx", underline is "_\bx").
        var text = ""
        for ch in raw {
            if ch == "\u{8}" { if !text.isEmpty { text.removeLast() } } else { text.append(ch) }
        }
        // Split into sections: a heading is a line that starts without spaces.
        var sections: [(title: String, lines: [String])] = []
        for line in text.components(separatedBy: "\n") {
            if let first = line.first, !first.isWhitespace {
                sections.append((line.trimmingCharacters(in: .whitespaces).uppercased(), []))
            } else if !sections.isEmpty {
                sections[sections.count - 1].lines.append(line.trimmingCharacters(in: .whitespaces))
            }
        }
        func blocks(_ lines: [String]) -> [[String]] {
            lines.split(separator: "", omittingEmptySubsequences: true).map(Array.init)
        }
        func joined(_ block: [String]) -> String {
            block.joined(separator: " ").replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        }
        var usage: [String] = []
        var aboutSource: [String] = []
        if let synopsis = sections.first(where: { $0.title.hasPrefix("SYNOPSIS") }) {
            for block in blocks(synopsis.lines) {
                let text = joined(block)
                // A usage block has brackets or options, or is short. Long plain sentences are a description (like jq's page).
                let isUsage = text.contains("[") || text.contains(" -") || text.split(separator: " ").count < 14
                if isUsage && aboutSource.isEmpty {
                    // A new usage line starts where a line begins with the same word as the first one (tar, tar, tar).
                    let command = block.first?.split(separator: " ").first.map(String.init) ?? ""
                    for line in block {
                        if line.split(separator: " ").first.map(String.init) == command || usage.isEmpty {
                            usage.append(line)
                        } else {
                            usage[usage.count - 1] += " " + line
                        }
                    }
                } else {
                    aboutSource.append(text)
                }
            }
            usage = usage.prefix(4).map { line in
                let clean = line.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                return clean.count > 220 ? String(clean.prefix(220)) + " …" : clean
            }
        }
        if let description = sections.first(where: { $0.title.hasPrefix("DESCRIPTION") }) {
            aboutSource = blocks(description.lines).map(joined)
        }
        var parts: [String] = []
        var length = 0
        var index = 0
        while index < aboutSource.count, length < 350 {
            parts.append(aboutSource[index]); length += aboutSource[index].count; index += 1
            if parts.last?.hasSuffix(":") == true { break }
        }
        // A text that ends with "as follows:" or "including:" gets the short list that follows it.
        if let last = parts.last, last.hasSuffix(":") {
            // Option lists (-4, --ipv4 …) are too technical here: only plain items become bullets.
            let items = aboutSource.dropFirst(index).prefix {
                $0.count < 280 && !$0.hasSuffix(":") && !$0.hasPrefix("-") && !$0.hasPrefix("NOTE") && !$0.hasPrefix("For more")
            }.prefix(3)
            if items.isEmpty {
                // No list to show: drop the sentence that announces one.
                var trimmed = last
                if let cut = trimmed.dropLast().lastIndex(where: { ".!?".contains($0) }) {
                    trimmed = String(trimmed[...cut])
                    parts[parts.count - 1] = trimmed
                } else if parts.count > 1 {
                    parts.removeLast()
                }
            } else {
                parts.append(items.map { "• " + $0 }.joined(separator: "\n"))
            }
        }
        let about = parts.joined(separator: "\n\n")
        if usage.isEmpty && about.isEmpty { return nil }
        return Manual(usage: usage, about: about)
    }

    // MARK: - Helper

    private static func run(_ executable: String, _ arguments: [String], timeout: TimeInterval,
                            path: String? = loginPath) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        if let path {
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = path
            env["MANPAGER"] = "cat"
            env["MANWIDTH"] = "100"
            process.environment = env
        }
        let out = Pipe()
        process.standardOutput = out
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        // Read while it runs, so a big output can't fill the pipe and block.
        var data = Data()
        let reader = DispatchQueue(label: "shelfie.read")
        let done = DispatchSemaphore(value: 0)
        reader.async {
            data = out.fileHandleForReading.readDataToEndOfFile()
            done.signal()
        }
        if done.wait(timeout: .now() + timeout) == .timedOut {
            process.terminate()
            return nil
        }
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
