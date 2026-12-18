// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TerminalShortcuts",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TerminalShortcuts",
            path: "Sources/TerminalShortcuts"
        )
    ]
)
