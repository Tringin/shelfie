import AppIntents
import AppKit

// Actions for Apple's Shortcuts app, Spotlight and Siri.
// They let you run your terminal shortcuts without a terminal, hand their output to other
// actions (for example Apple Intelligence), and create new shortcuts from a workflow.

// MARK: - Your shortcuts as something the Shortcuts app can pick from a list

struct TerminalShortcutEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Terminal Shortcut"
    static let defaultQuery = TerminalShortcutQuery()

    let id: UUID
    @Property(title: "Name") var name: String
    @Property(title: "Note") var note: String
    @Property(title: "Group") var group: String
    let symbol: String

    init(_ s: Shortcut) {
        id = s.id
        symbol = s.kind.symbol
        name = s.name
        note = s.note.isEmpty ? s.subtitle : s.note
        group = s.group
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(note)", image: .init(systemName: symbol))
    }
}

struct TerminalShortcutQuery: EntityStringQuery {
    @MainActor
    private var all: [Shortcut] { ShortcutStore.shared.shortcuts.filter(\.isEnabled) }

    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [TerminalShortcutEntity] {
        all.filter { identifiers.contains($0.id) }.map(TerminalShortcutEntity.init)
    }

    @MainActor
    func entities(matching string: String) async throws -> [TerminalShortcutEntity] {
        all.filter {
            $0.name.localizedCaseInsensitiveContains(string) || $0.note.localizedCaseInsensitiveContains(string)
        }.map(TerminalShortcutEntity.init)
    }

    @MainActor
    func suggestedEntities() async throws -> [TerminalShortcutEntity] {
        all.map(TerminalShortcutEntity.init)
    }
}

struct ActionError: Error, CustomLocalizedStringResourceConvertible {
    let message: String
    var localizedStringResource: LocalizedStringResource { "\(message)" }
}

@MainActor
private func lookup(_ entity: TerminalShortcutEntity) throws -> Shortcut {
    guard let s = ShortcutStore.shared.shortcuts.first(where: { $0.id == entity.id }) else {
        throw ActionError(message: "The shortcut “\(entity.name)” doesn't exist anymore.")
    }
    return s
}

// MARK: - Run

struct RunTerminalShortcutIntent: AppIntent {
    static let title: LocalizedStringResource = "Run Terminal Shortcut"
    static let description = IntentDescription(
        "Runs one of your terminal shortcuts. Apps open, folders open in a terminal window or Finder, and commands run in a new terminal window.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut") var shortcut: TerminalShortcutEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Run \(\.$shortcut)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let s = try lookup(shortcut)
        let store = ShortcutStore.shared
        store.lastError = nil
        Runner.run(s, store: store)
        if let error = store.lastError { throw ActionError(message: error) }
        return .result()
    }
}

// MARK: - Get output

struct GetShortcutOutputIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Output of Terminal Shortcut"
    static let description = IntentDescription(
        "Runs a terminal shortcut quietly in the background and gives you what it printed, ready for the next action, like asking Apple Intelligence to explain it.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut") var shortcut: TerminalShortcutEntity
    @Parameter(title: "Arguments", description: "Words to type after the name, like 3000 for killport 3000.")
    var arguments: String?
    @Parameter(title: "In Folder", description: "The folder to run it in. Your home folder if empty.")
    var folder: IntentFile?

    static var parameterSummary: some ParameterSummary {
        Summary("Get output of \(\.$shortcut) \(\.$arguments)") {
            \.$folder
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let s = try lookup(shortcut)
        switch s.kind {
        case .openApp:
            Runner.run(s, store: ShortcutStore.shared)
            return .result(value: "Opened \(URL(fileURLWithPath: s.appPath).deletingPathExtension().lastPathComponent)")
        case .goToFolder:
            return .result(value: (s.folderPath as NSString).expandingTildeInPath)
        case .command:
            let dir = folder?.fileURL?.path ?? FileManager.default.homeDirectoryForCurrentUser.path
            let output = try await BackgroundShell.run(
                ShellGenerator.function(for: s) + "\n" + s.name + " " + (arguments ?? ""), in: dir)
            return .result(value: output)
        }
    }
}

/// Runs a script with zsh outside any terminal window and collects everything it prints.
enum BackgroundShell {
    static func run(_ script: String, in folder: String, timeout: TimeInterval = 120) async throws -> String {
        try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            // A login shell, so tools from Homebrew and friends are on the PATH like in your terminal.
            process.arguments = ["-l", "-c",
                                 #"export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH" TERM=dumb NO_COLOR=1"# + "\n" + script]
            process.currentDirectoryURL = URL(fileURLWithPath: folder)
            process.standardInput = FileHandle.nullDevice
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            try process.run()
            let timer = DispatchWorkItem { if process.isRunning { process.terminate() } }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timer)
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            timer.cancel()
            let text = String(decoding: data, as: UTF8.self)
                .replacingOccurrences(of: #"\u{1B}\[[0-9;]*[A-Za-z]"#, with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if process.terminationReason == .uncaughtSignal {
                throw ActionError(message: "Stopped after \(Int(timeout)) seconds.\n\(text)")
            }
            return text
        }.value
    }
}

// MARK: - Add

struct AddTerminalShortcutIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Terminal Shortcut"
    static let description = IntentDescription(
        "Creates a new Run Command shortcut. Combine it with an AI action that writes the command for you.")
    static let openAppWhenRun = false

    @Parameter(title: "Name", description: "The word you'll type in the terminal.") var name: String
    @Parameter(title: "Command", inputOptions: .init(multiline: true)) var command: String
    @Parameter(title: "Note") var note: String?
    @Parameter(title: "Group") var group: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$name) that runs \(\.$command)") {
            \.$note
            \.$group
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TerminalShortcutEntity> & ProvidesDialog {
        let store = ShortcutStore.shared
        let s = Shortcut(name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                         kind: .command,
                         command: command.trimmingCharacters(in: .whitespacesAndNewlines),
                         note: note ?? "",
                         group: group?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        if case .error(let message) = ShellGenerator.validate(s, among: store.shortcuts + [s]) {
            throw ActionError(message: message)
        }
        store.shortcuts.append(s)
        store.saveNow()
        return .result(value: TerminalShortcutEntity(s),
                       dialog: "Added “\(s.name)”. Open a new terminal tab to use it.")
    }
}

// MARK: - Ready made phrases for Spotlight and Siri

struct TerminalShortcutsPhrases: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RunTerminalShortcutIntent(),
            phrases: [
                "Run \(\.$shortcut) in \(.applicationName)",
                "Run a shortcut in \(.applicationName)",
            ],
            shortTitle: "Run Shortcut",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: GetShortcutOutputIntent(),
            phrases: [
                "Get the output of \(\.$shortcut) in \(.applicationName)",
                "Get shortcut output from \(.applicationName)",
            ],
            shortTitle: "Get Output",
            systemImageName: "text.alignleft"
        )
        AppShortcut(
            intent: AddTerminalShortcutIntent(),
            phrases: ["Add a shortcut to \(.applicationName)"],
            shortTitle: "Add Shortcut",
            systemImageName: "plus"
        )
    }
}
