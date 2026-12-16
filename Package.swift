// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Woodox",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "WoodoxCore"),
        .executableTarget(name: "woodox", dependencies: ["WoodoxCore"]),
        .executableTarget(name: "WoodoxApp", dependencies: ["WoodoxCore"]),
        .testTarget(name: "WoodoxTests", dependencies: ["WoodoxCore", "WoodoxApp"]),
    ]
)
