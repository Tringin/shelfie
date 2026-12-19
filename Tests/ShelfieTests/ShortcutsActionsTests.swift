import Foundation
import XCTest
@testable import Shelfie

/// Arguments for "Get Output" can come from the clipboard, the web or an AI, so they must never run as code.
final class ShortcutsActionsTests: XCTestCase {

    func testSplitsWordsLikeAShell() {
        XCTAssertEqual(ShellWords.split("3000"), ["3000"])
        XCTAssertEqual(ShellWords.split("  a   b  "), ["a", "b"])
        XCTAssertEqual(ShellWords.split(#"a "b c" 'd e' f\ g"#), ["a", "b c", "d e", "f g"])
        XCTAssertEqual(ShellWords.split(#""say \"hi\"""#), [#"say "hi""#])
        XCTAssertEqual(ShellWords.split(#"'' """#), ["", ""])
        XCTAssertEqual(ShellWords.split(""), [])
    }

    func testKeepsShellCharactersAsText() {
        XCTAssertEqual(ShellWords.split("x; rm -rf ~"), ["x;", "rm", "-rf", "~"])
        XCTAssertEqual(ShellWords.split("$HOME *.txt $(whoami) `id`"), ["$HOME", "*.txt", "$(whoami)", "`id`"])
    }

    func testArgumentsReachTheShortcutAsTextNotCode() async throws {
        let s = Shortcut(name: "show", kind: .command, command: #"printf '%s\n' "$@""#)
        let output = try await BackgroundShell.run(
            ShellGenerator.function(for: s) + "\n" + s.name + #" "$@""#,
            arguments: ShellWords.split(#""x; echo injected" $HOME $(whoami)"#),
            in: FileManager.default.temporaryDirectory.path)
        XCTAssertEqual(output, "x; echo injected\n$HOME\n$(whoami)")
    }
}
