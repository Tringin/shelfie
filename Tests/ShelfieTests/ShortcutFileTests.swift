import Foundation
import XCTest
@testable import Shelfie

/// The saved file holds everything the user made, so a bad entry must never cost them the rest.
final class ShortcutFileTests: XCTestCase {

    func testReadsAGoodFile() throws {
        let json = #"[{"name": "one", "kind": "command", "command": "ls"}, {"name": "two"}]"#
        let result = try XCTUnwrap(ShortcutFile.decode(Data(json.utf8)))
        XCTAssertEqual(result.shortcuts.map(\.name), ["one", "two"])
        XCTAssertEqual(result.skipped, 0)
    }

    func testKeepsTheOthersWhenOneEntryIsBroken() throws {
        let json = #"[{"name": "one"}, {"kind": "command", "command": "ls"}, {"name": "three"}]"#
        let result = try XCTUnwrap(ShortcutFile.decode(Data(json.utf8)))
        XCTAssertEqual(result.shortcuts.map(\.name), ["one", "three"])
        XCTAssertEqual(result.skipped, 1)
    }

    func testRejectsAFileThatIsNotAList() {
        XCTAssertNil(ShortcutFile.decode(Data("not json".utf8)))
        XCTAssertNil(ShortcutFile.decode(Data(#"{"name": "one"}"#.utf8)))
        XCTAssertNil(ShortcutFile.decode(Data()))
    }

    func testBacksUpTheFileNextToIt() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("shortcuts.json")
        try Data("broken".utf8).write(to: file)

        let copy = try ShortcutFile.backUp(file, date: Date(timeIntervalSince1970: 0))

        XCTAssertEqual(copy.deletingLastPathComponent().standardizedFileURL, dir.standardizedFileURL)
        XCTAssertTrue(copy.lastPathComponent.hasPrefix("shortcuts.json.corrupt-"))
        XCTAssertEqual(try String(contentsOf: copy, encoding: .utf8), "broken")
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "broken", "the original stays where it was")
    }
}
