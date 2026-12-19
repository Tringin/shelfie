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

    func testTellsAMissingFileFromOneThatCantBeOpened() throws {
        let dir = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("shortcuts.json")
        XCTAssertEqual(ShortcutFile.read(file), .missing)

        try Data(#"[{"name": "one"}]"#.utf8).write(to: file)
        XCTAssertEqual(ShortcutFile.read(file).names, ["one"])

        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path) }
        XCTAssertEqual(ShortcutFile.read(file), .unreadable, "a file that can't be opened must not look like a first launch")
    }

    func testAFileInAFolderThatCantBeSearchedIsUnreadableNotMissing() throws {
        let dir = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let locked = dir.appendingPathComponent("locked")
        try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
        let file = locked.appendingPathComponent("shortcuts.json")
        try Data(#"[{"name": "one"}]"#.utf8).write(to: file)

        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: locked.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path) }
        XCTAssertEqual(ShortcutFile.read(file), .unreadable, "a locked folder must not look like a first launch")
    }

    func testABackupWithTheSameNameButOtherContentIsNotReused() throws {
        let dir = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("shortcuts.json")
        let sameSecond = Date(timeIntervalSince1970: 0)

        try Data("broken".utf8).write(to: file)
        let first = try ShortcutFile.backUp(file, date: sameSecond)
        try Data("broken differently".utf8).write(to: file)
        let second = try ShortcutFile.backUp(file, date: sameSecond)

        XCTAssertNotEqual(first, second)
        XCTAssertEqual(try String(contentsOf: first, encoding: .utf8), "broken")
        XCTAssertEqual(try String(contentsOf: second, encoding: .utf8), "broken differently")
    }

    func testAFileThatIsNotAListIsUnreadable() throws {
        let dir = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("shortcuts.json")
        try Data("broken".utf8).write(to: file)
        XCTAssertEqual(ShortcutFile.read(file), .unreadable)
    }

    func testReusesABackupWithTheSameContent() throws {
        let dir = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("shortcuts.json")
        try Data("broken".utf8).write(to: file)

        let first = try ShortcutFile.backUp(file, date: Date(timeIntervalSince1970: 0))
        let again = try ShortcutFile.backUp(file, date: Date(timeIntervalSince1970: 3600))
        XCTAssertEqual(first.lastPathComponent, again.lastPathComponent, "the first copy is reused")

        try Data("broken differently".utf8).write(to: file)
        let other = try ShortcutFile.backUp(file, date: Date(timeIntervalSince1970: 7200))
        XCTAssertNotEqual(first.lastPathComponent, other.lastPathComponent)
        let copies = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.contains(".corrupt-") }
        XCTAssertEqual(copies.count, 2)
    }

    func testAfterAFailedReadOnlyAUserChangeMaySave() {
        // A normal launch saves freely.
        XCTAssertTrue(ShortcutFile.maySave(readFailed: false, backedUp: true, userChanged: false))
        // After a failed read: no save on launch, quit, connect or run until the user changes something.
        XCTAssertFalse(ShortcutFile.maySave(readFailed: true, backedUp: true, userChanged: false))
        XCTAssertTrue(ShortcutFile.maySave(readFailed: true, backedUp: true, userChanged: true))
        // Without a backup the file is never replaced.
        XCTAssertFalse(ShortcutFile.maySave(readFailed: true, backedUp: false, userChanged: true))
    }

    private func temporaryFolder() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
}

private extension ShortcutFile.Contents {
    var names: [String]? {
        if case .shortcuts(let list, _) = self { return list.map(\.name) }
        return nil
    }
}
