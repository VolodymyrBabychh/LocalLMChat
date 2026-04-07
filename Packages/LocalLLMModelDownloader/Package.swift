// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LocalLLMModelDownloader",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "LocalLLMModelDownloader",
            targets: ["LocalLLMModelDownloader"]
        ),
    ],
    targets: [
        .target(name: "LocalLLMModelDownloader"),
        .testTarget(
            name: "LocalLLMModelDownloaderTests",
            dependencies: ["LocalLLMModelDownloader"]
        ),
    ]
)
