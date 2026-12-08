// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IOSDemo",
    platforms: [.iOS(.v15), .macOS(.v12)],
    dependencies: [
        .package(path: "../../sdks/ios"),
    ],
    targets: [
        .executableTarget(
            name: "IOSDemo",
            dependencies: [.product(name: "DevLens", package: "ios")],
            path: "Sources/IOSDemo"
        ),
    ]
)
