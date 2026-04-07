// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LocalLMChatUI",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "LocalLMChatUI",
            targets: ["LocalLMChatUI"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.6"),
    ],
    targets: [
        .target(name: "LocalLMChatUI"),
        .testTarget(
            name: "LocalLMChatUITests",
            dependencies: [
                "LocalLMChatUI",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ],
            exclude: ["__Snapshots__"]
        ),
    ]
)
