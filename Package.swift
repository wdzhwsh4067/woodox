// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "YoDive",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "YoDiveCore"),
        .executableTarget(name: "yodive", dependencies: ["YoDiveCore"]),
        .executableTarget(name: "YoDiveApp", dependencies: ["YoDiveCore"]),
        .testTarget(name: "YoDiveTests", dependencies: ["YoDiveCore", "YoDiveApp"]),
    ]
)
