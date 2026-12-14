// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "autotouch-swift",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
    ],
    products: [
        .library(
            name: "Autotouch",
            targets: ["Autotouch"]
        ),
    ],
    targets: [
        .target(
            name: "Autotouch"
        ),
        .testTarget(
            name: "AutotouchTests",
            dependencies: ["Autotouch"]
        ),
    ]
)
