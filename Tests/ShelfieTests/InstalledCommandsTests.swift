import XCTest
@testable import Shelfie

final class InstalledCommandsTests: XCTestCase {
    func testParsesManualDescriptions() {
        let output = """
        grep(1), egrep(1), fgrep(1) - file pattern searcher
        GetFileInfo(1), /usr/bin/GetFileInfo(1) - get attributes of files and directories
        ls(1)                    - list directory contents
        broken line without a description
        """
        let map = InstalledCommands.parseApropos(output)
        XCTAssertEqual(map["grep"], "file pattern searcher")
        XCTAssertEqual(map["fgrep"], "file pattern searcher")
        XCTAssertEqual(map["GetFileInfo"], "get attributes of files and directories")
        XCTAssertEqual(map["ls"], "list directory contents")
        XCTAssertEqual(map.count, 5)
    }

    func testFindsRealCommandsOnThisMac() {
        let start = Date()
        let commands = InstalledCommands.scan()
        print("Found \(commands.count) commands in \(String(format: "%.2f", Date().timeIntervalSince(start)))s,",
              "\(commands.filter { $0.summary != nil }.count) with a description")
        let ls = commands.first { $0.name == "ls" }
        XCTAssertEqual(ls?.path, "/bin/ls")
        XCTAssertEqual(ls?.source, .macOS)
        XCTAssertEqual(ls?.summary, "list directory contents")
        XCTAssertEqual(Set(commands.map(\.name)).count, commands.count, "a command is listed twice")
    }

    func testExplainsRealCommands() {
        for name in ["jq", "caffeinate", "pbcopy", "tar", "curl", "rsync", "xattr", "networkQuality", "sips", "git"] {
            guard let m = InstalledCommands.manual(for: name) else { print("[\(name)] no manual"); continue }
            print("[\(name)] USAGE: \(m.usage.joined(separator: " | "))\n   ABOUT: \(m.about.prefix(200))\n")
        }
        let jq = InstalledCommands.manual(for: "ls")
        XCTAssertNotNil(jq)
        XCTAssertTrue(jq?.usage.first?.hasPrefix("ls") ?? false, "usage starts with the command")
        XCTAssertTrue(jq?.about.localizedCaseInsensitiveContains("directory") ?? false)
        XCTAssertFalse(jq?.about.contains("\u{8}") ?? true, "no formatting characters left")
    }

    func testNoise() {
        XCTAssertTrue(InstalledCommands.isNoise("cpuwalk.d"))
        XCTAssertTrue(InstalledCommands.isNoise("cpan5.34"))
        XCTAssertTrue(InstalledCommands.isNoise("python3.13"))
        XCTAssertFalse(InstalledCommands.isNoise("python3"))
        XCTAssertFalse(InstalledCommands.isNoise("jq"))
        XCTAssertFalse(InstalledCommands.isNoise("gcc-14"))
    }
}
