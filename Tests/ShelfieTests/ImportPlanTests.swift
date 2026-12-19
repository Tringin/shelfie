import Foundation
import XCTest
@testable import Shelfie

/// Imported shortcuts go live in every new terminal, so the confirmation must show exactly what will change.
final class ImportPlanTests: XCTestCase {

    func testAddsNewSkipsSameAndRenamesTakenNames() {
        let mine = Shortcut(name: "deploy", kind: .command, command: "make deploy")
        let incoming = [
            Shortcut(name: "deploy", kind: .command, command: "make deploy"), // same: skipped
            Shortcut(name: "deploy", kind: .command, command: "rsync ."),     // taken: renamed
            Shortcut(name: "hello", kind: .command, command: "echo hi"),      // new
        ]
        let plan = ImportPlan(incoming: incoming, existing: [mine])
        XCTAssertEqual(plan.toAdd.map(\.name), ["deploy2", "hello"])
        XCTAssertEqual(plan.skipped, 1)
        XCTAssertTrue(plan.toAdd.allSatisfy { s in !incoming.contains { $0.id == s.id } }, "imports get new ids")
    }

    func testNamesTakenInsideTheFileAreRenamedToo() {
        let incoming = [
            Shortcut(name: "x", kind: .command, command: "echo 1"),
            Shortcut(name: "x", kind: .command, command: "echo 2"),
        ]
        let plan = ImportPlan(incoming: incoming, existing: [])
        XCTAssertEqual(plan.toAdd.map(\.name), ["x", "x2"])
    }

    func testFlagsNamesThatReplaceInstalledCommands() {
        let plan = ImportPlan(incoming: [Shortcut(name: "ls", kind: .command, command: "echo gotcha"),
                                         Shortcut(name: "shelfie-test-unused", kind: .command, command: "true")],
                              existing: [])
        XCTAssertEqual(plan.overrides, ["ls"])
        XCTAssertTrue(plan.summary().contains("These replace commands already on this Mac: ls."))
    }

    func testSummaryShowsWhatEachShortcutDoesAndCutsLongLists() {
        let incoming = (1...15).map { Shortcut(name: "s\($0)", kind: .command, command: "echo \($0)") }
        let summary = ImportPlan(incoming: incoming, existing: []).summary(limit: 12)
        XCTAssertTrue(summary.contains("s1: echo 1"))
        XCTAssertTrue(summary.contains("s12: echo 12"))
        XCTAssertFalse(summary.contains("s13:"))
        XCTAssertTrue(summary.contains("and 3 more"))
    }
}
