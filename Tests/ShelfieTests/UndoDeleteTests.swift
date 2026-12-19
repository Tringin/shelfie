import XCTest
@testable import Shelfie

@MainActor
final class UndoDeleteTests: XCTestCase {
    private func makeStore() -> ShortcutStore {
        ShortcutStore(inMemory: [
            Shortcut(name: "one", kind: .command),
            Shortcut(name: "two", kind: .command),
            Shortcut(name: "three", kind: .command),
        ])
    }

    private func makeUndoManager() -> UndoManager {
        let undo = UndoManager()
        // Tests have no run loop to close groups, so open and close them by hand.
        undo.groupsByEvent = false
        return undo
    }

    func testUndoPutsShortcutBackAtSameIndexAndSelectsIt() {
        let store = makeStore()
        let undo = makeUndoManager()
        let middle = store.shortcuts[1]
        store.selection = middle.id
        store.section = .ideas

        undo.beginUndoGrouping()
        store.delete(middle.id, undoManager: undo)
        undo.endUndoGrouping()
        XCTAssertEqual(store.shortcuts.map(\.name), ["one", "three"])
        XCTAssertEqual(undo.undoActionName, "Delete Shortcut")

        store.selection = store.shortcuts[0].id
        undo.undo()
        XCTAssertEqual(store.shortcuts.map(\.name), ["one", "two", "three"])
        XCTAssertEqual(store.shortcuts[1], middle)
        XCTAssertEqual(store.selection, middle.id)
        XCTAssertEqual(store.section, .mine)
        XCTAssertTrue(undo.canRedo)

        undo.redo()
        XCTAssertEqual(store.shortcuts.map(\.name), ["one", "three"])
        XCTAssertFalse(store.shortcuts.contains { $0.id == middle.id })

        undo.undo()
        XCTAssertEqual(store.shortcuts.map(\.name), ["one", "two", "three"])
        XCTAssertEqual(store.shortcuts[1].id, middle.id)
    }

    func testUndoRestoresLastShortcut() {
        let store = makeStore()
        let undo = makeUndoManager()
        let last = store.shortcuts[2]

        undo.beginUndoGrouping()
        store.delete(last.id, undoManager: undo)
        undo.endUndoGrouping()
        undo.undo()
        XCTAssertEqual(store.shortcuts.last, last)
        XCTAssertEqual(store.shortcuts.count, 3)
    }

    func testDeleteWithoutUndoManagerStillDeletes() {
        let store = makeStore()
        store.delete(store.shortcuts[0].id)
        XCTAssertEqual(store.shortcuts.map(\.name), ["two", "three"])
    }
}
