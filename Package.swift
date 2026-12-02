// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "CleaningTool",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "CleaningTool")
    ]
)
