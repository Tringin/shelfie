import XCTest
@testable import Shelfie

/// Checks which problem a folder shortcut reports, without opening any apps.
final class RunnerTests: XCTestCase {

    private func folder(_ action: FolderAction) -> Shortcut {
        Shortcut(name: "proj", kind: .goToFolder, folderPath: "~/proj", folderAction: action)
    }

    func testMissingFolderIsReportedAsMissingFolder() {
        for action in FolderAction.allCases {
            XCTAssertEqual(Runner.folderProblem(folder(action), folderExists: false, terminal: .terminal, terminalFound: true),
                           "The folder for “proj” doesn't exist.")
        }
    }

    func testMissingTerminalIsReportedAsMissingTerminal() {
        XCTAssertEqual(Runner.folderProblem(folder(.terminal), folderExists: true, terminal: .terminal, terminalFound: false),
                       "Terminal can't be found.")
        XCTAssertEqual(Runner.folderProblem(folder(.both), folderExists: true, terminal: .iterm, terminalFound: false),
                       "iTerm can't be found.")
    }

    func testFinderOnlyDoesNotNeedTerminal() {
        XCTAssertNil(Runner.folderProblem(folder(.finder), folderExists: true, terminal: .terminal, terminalFound: false))
    }

    func testNoProblemWhenEverythingIsThere() {
        for action in FolderAction.allCases {
            XCTAssertNil(Runner.folderProblem(folder(action), folderExists: true, terminal: .terminal, terminalFound: true))
        }
    }
}
