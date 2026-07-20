// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Thoth",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "ThothCore", targets: ["ThothCore"]),
        .executable(name: "thoth", targets: ["ThothCLI"]),
        .executable(name: "ThothApp", targets: ["ThothApp"]),
    ],
    targets: [
        .target(name: "ThothCore"),
        .executableTarget(name: "ThothCLI", dependencies: ["ThothCore"]),
        .executableTarget(name: "ThothApp", dependencies: ["ThothCore"]),
        .testTarget(name: "ThothCoreTests", dependencies: ["ThothCore"]),
    ]
)
