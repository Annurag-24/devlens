// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DevLens",
    platforms: [
        .iOS(.v15),
        .macOS(.v10_15),
    ],
    products: [
        .library(name: "DevLens", targets: ["DevLens"]),
    ],
    targets: [
        .target(
            name: "DevLens",
            path: "Sources/DevLens"
        ),
        .testTarget(
            name: "DevLensTests",
            dependencies: ["DevLens"],
            path: "Tests/DevLensTests"
        ),
    ]
)
