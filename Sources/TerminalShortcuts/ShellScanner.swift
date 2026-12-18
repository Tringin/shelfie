import Foundation

/// An alias or function found in the user's existing shell config files.
struct FoundShortcut: Identifiable, Hashable {
    enum Kind: String { case alias, function }

    var id: String { "\(file):\(line):\(name)" }
    let name: String
    let kind: Kind
    let body: String
    let file: String
    let line: Int

    var displayFile: String { (file as NSString).abbreviatingWithTildeInPath }

    /// The code as it appears in the file, for showing to the user.
    var original: String {
        switch kind {
        case .alias: "alias \(name)='\(body)'"
        case .function: "\(name)() {\n\(body.split(separator: "\n", omittingEmptySubsequences: false).map { "  \($0)" }.joined(separator: "\n"))\n}"
        }
    }

    func asShortcut() -> Shortcut {
        // An alias also passes along everything typed after it, so keep that behaviour.
        let command = kind == .alias ? "\(body) \"$@\"" : body
        return Shortcut(name: name, kind: .command, command: command,
                        note: "Imported from \(displayFile)", group: "Imported")
    }
}

enum ShellScanner {
    static var candidateFiles: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let names = [".zshrc", ".zprofile", ".zshenv", ".zsh_aliases", ".bashrc", ".bash_profile",
                     ".bash_aliases", ".profile", ".aliases", ".config/fish/config.fish"]
        var urls = names.map { home.appendingPathComponent($0) }
        // Oh My Zsh custom files are a common home for personal aliases.
        let omz = home.appendingPathComponent(".oh-my-zsh/custom")
        if let files = try? FileManager.default.contentsOfDirectory(at: omz, includingPropertiesForKeys: nil) {
            urls += files.filter { $0.pathExtension == "zsh" }.sorted { $0.path < $1.path }
        }
        return urls.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    static func scan() -> [FoundShortcut] {
        candidateFiles.flatMap { url -> [FoundShortcut] in
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
            return parse(text, file: url.path)
        }
    }

    private static let aliasRegex = try! NSRegularExpression(
        pattern: #"^\s*alias\s+([A-Za-z_][A-Za-z0-9_.\-]*)(?:\s*=\s*|\s+)(.+?)\s*$"#)
    private static let functionRegex = try! NSRegularExpression(
        pattern: #"^\s*(?:function\s+([A-Za-z_][A-Za-z0-9_.\-]*)\s*(?:\(\s*\))?|([A-Za-z_][A-Za-z0-9_.\-]*)\s*\(\s*\))\s*\{(.*)$"#)

    static func parse(_ text: String, file: String) -> [FoundShortcut] {
        let lines = text.components(separatedBy: "\n")
        var results: [FoundShortcut] = []
        var i = 0
        while i < lines.count {
            let line = lines[i]
            let range = NSRange(line.startIndex..., in: line)

            if let m = aliasRegex.firstMatch(in: line, range: range),
               let name = Range(m.range(at: 1), in: line).map({ String(line[$0]) }),
               let raw = Range(m.range(at: 2), in: line).map({ String(line[$0]) }) {
                let value = unquote(raw)
                if !value.isEmpty, !line.contains("alias -") {
                    results.append(FoundShortcut(name: name, kind: .alias, body: value, file: file, line: i + 1))
                }
                i += 1
                continue
            }

            if let m = functionRegex.firstMatch(in: line, range: range) {
                let nameRange = m.range(at: 1).location != NSNotFound ? m.range(at: 1) : m.range(at: 2)
                guard let name = Range(nameRange, in: line).map({ String(line[$0]) }),
                      let rest = Range(m.range(at: 3), in: line).map({ String(line[$0]) }) else { i += 1; continue }
                let startLine = i
                var depth = 1 + braceDelta(rest)
                var bodyLines: [String] = []
                if depth <= 0 {
                    // One line function: name() { body; }
                    var inner = rest.trimmingCharacters(in: .whitespaces)
                    if inner.hasSuffix("}") { inner.removeLast() }
                    inner = inner.trimmingCharacters(in: .whitespaces)
                    if inner.hasSuffix(";") { inner.removeLast() }
                    bodyLines = [inner]
                } else {
                    if !rest.trimmingCharacters(in: .whitespaces).isEmpty { bodyLines.append(rest) }
                    i += 1
                    while i < lines.count {
                        depth += braceDelta(lines[i])
                        if depth <= 0 {
                            let last = lines[i].trimmingCharacters(in: .whitespaces)
                            if last != "}" { bodyLines.append(String(last.dropLast())) }
                            break
                        }
                        bodyLines.append(lines[i])
                        i += 1
                    }
                }
                let body = dedent(bodyLines).trimmingCharacters(in: .newlines)
                if !body.trimmingCharacters(in: .whitespaces).isEmpty, !name.hasPrefix("_") {
                    results.append(FoundShortcut(name: name, kind: .function, body: body, file: file, line: startLine + 1))
                }
            }
            i += 1
        }
        return results
    }

    private static func unquote(_ s: String) -> String {
        var v = s
        // Drop trailing comments outside of quotes, roughly.
        if let first = v.first, first == "'" || first == "\"" {
            if let end = v.dropFirst().firstIndex(of: first) {
                v = String(v[v.index(after: v.startIndex)..<end])
            } else {
                v = String(v.dropFirst())
            }
            return v
        }
        if let hash = v.range(of: " #") { v = String(v[..<hash.lowerBound]) }
        return v.trimmingCharacters(in: .whitespaces)
    }

    /// Counts braces, ignoring the ones inside quotes and after comments.
    private static func braceDelta(_ s: String) -> Int {
        var delta = 0
        var quote: Character?
        var escaped = false
        var previous: Character = " "
        for c in s {
            defer { previous = c }
            if escaped { escaped = false; continue }
            if c == "\\" { escaped = true; continue }
            if let q = quote { if c == q { quote = nil }; continue }
            switch c {
            case "'", "\"": quote = c
            case "#" where previous.isWhitespace || previous == ";": return delta
            case "{": delta += 1
            case "}": delta -= 1
            default: break
            }
        }
        return delta
    }

    private static func dedent(_ lines: [String]) -> String {
        let indents = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .map { $0.prefix(while: { $0 == " " || $0 == "\t" }).count }
        let cut = indents.min() ?? 0
        return lines.map { $0.count >= cut ? String($0.dropFirst(cut)) : $0 }.joined(separator: "\n")
    }
}
