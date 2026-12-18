// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Shelfie",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Shelfie",
            path: "Sources/Shelfie"
        )
    ]
)
