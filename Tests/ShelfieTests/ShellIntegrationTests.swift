import Foundation
import XCTest
@testable import Shelfie

/// Connecting changes people's own config files, so these tests check it leaves them intact.
/// Everything happens in a temp folder, never in the real home folder.
final class ShellIntegrationTests: XCTestCase {
    private let fm = FileManager.default
    private var dir: URL!

    override func setUpWithError() throws {
        dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? fm.removeItem(at: dir)
    }

    private func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

    private func isSymlink(_ url: URL) -> Bool {
        (try? fm.destinationOfSymbolicLink(atPath: url.path)) != nil
    }

    /// Like stow, chezmoi or yadm: ~/.zshrc is a link into a dotfiles repo.
    func testSymlinkedConfigStaysASymlink() throws {
        let target = dir.appendingPathComponent("dotfiles/zshrc")
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "export EDITOR=vim\n".write(to: target, atomically: true, encoding: .utf8)
        let config = dir.appendingPathComponent(".zshrc")
        try fm.createSymbolicLink(at: config, withDestinationURL: target)

        try ShellKind.addSourceLine(to: config)
        XCTAssertTrue(isSymlink(config))
        XCTAssertTrue(try read(target).contains(ShellKind.sourceLine))

        try ShellKind.removeSourceLine(from: config)
        XCTAssertTrue(isSymlink(config))
        XCTAssertFalse(try read(target).contains(ShellKind.sourceLine))
        XCTAssertEqual(try read(target), "export EDITOR=vim\n")

        // The backup holds the content, it's not a link to the live file.
        let backup = ShellKind.backupURL(for: config)
        XCTAssertFalse(isSymlink(backup))
        XCTAssertEqual(try read(backup), "export EDITOR=vim\n")
    }

    func testFirstBackupSurvivesReconnecting() throws {
        let config = dir.appendingPathComponent(".zshrc")
        try "alias ll='ls -l'\n".write(to: config, atomically: true, encoding: .utf8)

        try ShellKind.addSourceLine(to: config)
        try ShellKind.removeSourceLine(from: config)
        try "alias ll='ls -la'\n".write(to: config, atomically: true, encoding: .utf8)
        try ShellKind.addSourceLine(to: config)

        XCTAssertEqual(try read(ShellKind.backupURL(for: config)), "alias ll='ls -l'\n")
        XCTAssertTrue(try read(config).contains(ShellKind.sourceLine))
    }

    func testConnectingTwiceAddsTheLineOnce() throws {
        let config = dir.appendingPathComponent(".bash_profile")
        try ShellKind.addSourceLine(to: config)
        try ShellKind.addSourceLine(to: config)
        XCTAssertEqual(try read(config).components(separatedBy: ShellKind.sourceLine).count, 2)
    }
}
